from datetime import date, datetime
from decimal import Decimal
from functools import wraps
import pymysql
from flask import Flask, jsonify, render_template, request
from flask.json.provider import DefaultJSONProvider
from flask_jwt_extended import (JWTManager, create_access_token, get_jwt,
                                get_jwt_identity, jwt_required,
                                verify_jwt_in_request)
from werkzeug.security import check_password_hash, generate_password_hash

import config


class Proveedor(DefaultJSONProvider):
    @staticmethod
    def default(o):
        if isinstance(o, Decimal):
            return float(o)
        if isinstance(o, (date, datetime)):
            return o.isoformat()
        return DefaultJSONProvider.default(o)


app = Flask(__name__)
app.json = Proveedor(app)
app.config["JWT_SECRET_KEY"] = config.JWT_SECRET_KEY
app.config["JWT_ACCESS_TOKEN_EXPIRES"] = config.JWT_ACCESS_TOKEN_EXPIRES
jwt = JWTManager(app)


# ---------------------------------------------------------------- base de datos
def conectar():
    return pymysql.connect(host=config.DB_HOST, user=config.DB_USER,
                           password=config.DB_PASSWORD, database=config.DB_NAME,
                           charset="utf8mb4", autocommit=True,
                           cursorclass=pymysql.cursors.DictCursor)


def consultar(sql, params=(), uno=False):
    con = conectar()
    try:
        with con.cursor() as cur:
            cur.execute(sql, params)
            filas = cur.fetchall()
        return (filas[0] if filas else None) if uno else filas
    finally:
        con.close()


def ejecutar(sql, params=()):
    con = conectar()
    try:
        with con.cursor() as cur:
            cur.execute(sql, params)
            return cur.lastrowid, cur.rowcount
    finally:
        con.close()


# ---------------------------------------------------------------- utilidades
def error(msg, codigo=400):
    return jsonify(error=msg), codigo


def faltantes(datos, campos):
    return [c for c in campos if datos.get(c) in (None, "")]


def solo_admin(fn):
    @wraps(fn)
    def envoltura(*a, **k):
        verify_jwt_in_request()
        if get_jwt().get("rol") != "admin":
            return error("Esta acción requiere rol admin", 403)
        return fn(*a, **k)
    return envoltura


@app.errorhandler(pymysql.err.IntegrityError)
def integridad(e):
    codigo = e.args[0]
    if codigo == 1062:
        return error("Registro duplicado (nombre/código único o ya existe una lectura ese día)", 409)
    if codigo in (1451, 1452):
        return error("Operación bloqueada por relaciones: el registro tiene datos asociados o la referencia no existe", 409)
    return error("Error de integridad de datos", 409)


@jwt.unauthorized_loader
def sin_token(msg):
    return error("Falta el token JWT (Authorization: Bearer <token>)", 401)


@jwt.expired_token_loader
def token_vencido(h, p):
    return error("El token expiró, inicie sesión de nuevo", 401)


@jwt.invalid_token_loader
def token_invalido(msg):
    return error("Token inválido", 422)


# ---------------------------------------------------------------- frontend
@app.route("/")
def inicio():
    return render_template("index.html")


# ---------------------------------------------------------------- autenticación
@app.post("/api/auth/login")
def login():
    d = request.get_json(silent=True) or {}
    u = consultar("SELECT * FROM usuarios WHERE nombre=%s", (d.get("nombre"),), uno=True)
    if not u or not check_password_hash(u["clave"], d.get("clave") or ""):
        return error("Usuario o contraseña incorrectos", 401)
    token = create_access_token(identity=str(u["id"]),
                                additional_claims={"rol": u["rol"], "nombre": u["nombre"]})
    return jsonify(token=token, usuario={"id": u["id"], "nombre": u["nombre"], "rol": u["rol"]})


@app.post("/api/auth/register")
@solo_admin
def registrar_usuario():
    d = request.get_json(silent=True) or {}
    f = faltantes(d, ["nombre", "clave"])
    if f:
        return error(f"Faltan campos: {', '.join(f)}")
    rol = d.get("rol", "operador")
    if rol not in ("admin", "operador"):
        return error("rol debe ser 'admin' u 'operador'")
    nuevo, _ = ejecutar("INSERT INTO usuarios (nombre, clave, rol) VALUES (%s,%s,%s)",
                        (d["nombre"], generate_password_hash(d["clave"]), rol))
    return jsonify(id=nuevo, nombre=d["nombre"], rol=rol), 201


@app.get("/api/usuarios")
@solo_admin
def listar_usuarios():
    return jsonify(consultar("SELECT id, nombre, rol FROM usuarios ORDER BY id"))


@app.delete("/api/usuarios/<int:uid>")
@solo_admin
def borrar_usuario(uid):
    _, n = ejecutar("DELETE FROM usuarios WHERE id=%s", (uid,))
    return (jsonify(mensaje="Usuario eliminado"), 200) if n else error("No existe", 404)


# ---------------------------------------------------------------- edificios (CRUD)
@app.get("/api/edificios")
def listar_edificios():
    return jsonify(consultar("SELECT * FROM edificios ORDER BY nombre"))


@app.get("/api/edificios/<int:eid>")
def ver_edificio(eid):
    e = consultar("SELECT * FROM edificios WHERE id=%s", (eid,), uno=True)
    return jsonify(e) if e else error("Edificio no encontrado", 404)


@app.post("/api/edificios")
@jwt_required()
def crear_edificio():
    d = request.get_json(silent=True) or {}
    f = faltantes(d, ["nombre", "direccion", "zona"])
    if f:
        return error(f"Faltan campos: {', '.join(f)}")
    nuevo, _ = ejecutar("INSERT INTO edificios (nombre, direccion, zona) VALUES (%s,%s,%s)",
                        (d["nombre"], d["direccion"], d["zona"]))
    return jsonify(id=nuevo, **{k: d[k] for k in ("nombre", "direccion", "zona")}), 201


@app.put("/api/edificios/<int:eid>")
@jwt_required()
def editar_edificio(eid):
    d = request.get_json(silent=True) or {}
    f = faltantes(d, ["nombre", "direccion", "zona"])
    if f:
        return error(f"Faltan campos: {', '.join(f)}")
    if not consultar("SELECT id FROM edificios WHERE id=%s", (eid,), uno=True):
        return error("Edificio no encontrado", 404)
    ejecutar("UPDATE edificios SET nombre=%s, direccion=%s, zona=%s WHERE id=%s",
             (d["nombre"], d["direccion"], d["zona"], eid))
    return jsonify(mensaje="Edificio actualizado")


@app.delete("/api/edificios/<int:eid>")
@solo_admin
def borrar_edificio(eid):
    _, n = ejecutar("DELETE FROM edificios WHERE id=%s", (eid,))
    return jsonify(mensaje="Edificio eliminado") if n else error("Edificio no encontrado", 404)


# ---------------------------------------------------------------- medidores (CRUD)
SQL_MEDIDORES = """SELECT m.*, e.nombre AS edificio FROM medidores m
                   JOIN edificios e ON e.id = m.edificio_id"""
CAMPOS_MED = ["edificio_id", "codigo", "marca", "ubicacion", "fecha_instalacion", "limite_m3"]


@app.get("/api/medidores")
def listar_medidores():
    eid = request.args.get("edificio_id")
    if eid:
        return jsonify(consultar(SQL_MEDIDORES + " WHERE m.edificio_id=%s ORDER BY m.codigo", (eid,)))
    return jsonify(consultar(SQL_MEDIDORES + " ORDER BY e.nombre, m.codigo"))


@app.get("/api/medidores/<int:mid>")
def ver_medidor(mid):
    m = consultar(SQL_MEDIDORES + " WHERE m.id=%s", (mid,), uno=True)
    return jsonify(m) if m else error("Medidor no encontrado", 404)


@app.post("/api/medidores")
@jwt_required()
def crear_medidor():
    d = request.get_json(silent=True) or {}
    f = faltantes(d, CAMPOS_MED)
    if f:
        return error(f"Faltan campos: {', '.join(f)}")
    if float(d["limite_m3"]) <= 0:
        return error("limite_m3 debe ser mayor que 0")
    nuevo, _ = ejecutar("""INSERT INTO medidores (edificio_id, codigo, marca, ubicacion,
                           fecha_instalacion, limite_m3) VALUES (%s,%s,%s,%s,%s,%s)""",
                        tuple(d[c] for c in CAMPOS_MED))
    return jsonify(id=nuevo, **{c: d[c] for c in CAMPOS_MED}), 201


@app.put("/api/medidores/<int:mid>")
@jwt_required()
def editar_medidor(mid):
    d = request.get_json(silent=True) or {}
    f = faltantes(d, CAMPOS_MED)
    if f:
        return error(f"Faltan campos: {', '.join(f)}")
    if not consultar("SELECT id FROM medidores WHERE id=%s", (mid,), uno=True):
        return error("Medidor no encontrado", 404)
    ejecutar("""UPDATE medidores SET edificio_id=%s, codigo=%s, marca=%s, ubicacion=%s,
                fecha_instalacion=%s, limite_m3=%s WHERE id=%s""",
             tuple(d[c] for c in CAMPOS_MED) + (mid,))
    return jsonify(mensaje="Medidor actualizado")


@app.delete("/api/medidores/<int:mid>")
@solo_admin
def borrar_medidor(mid):
    _, n = ejecutar("DELETE FROM medidores WHERE id=%s", (mid,))
    return jsonify(mensaje="Medidor eliminado") if n else error("Medidor no encontrado", 404)


# ---------------------------------------------------------------- lecturas (CRUD)
SQL_LECTURAS = """SELECT l.*, m.codigo, e.nombre AS edificio, u.nombre AS usuario
                  FROM lecturas l
                  JOIN medidores m ON m.id = l.medidor_id
                  JOIN edificios e ON e.id = m.edificio_id
                  JOIN usuarios  u ON u.id = l.usuario_id"""


@app.get("/api/lecturas")
def listar_lecturas():
    """Historial; filtros opcionales ?codigo= o ?medidor_id="""
    cond, par = [], []
    if request.args.get("codigo"):
        cond.append("m.codigo = %s"); par.append(request.args["codigo"])
    if request.args.get("medidor_id"):
        cond.append("l.medidor_id = %s"); par.append(request.args["medidor_id"])
    where = (" WHERE " + " AND ".join(cond)) if cond else ""
    return jsonify(consultar(SQL_LECTURAS + where + " ORDER BY m.codigo, l.fecha", tuple(par)))


@app.get("/api/lecturas/<int:lid>")
def ver_lectura(lid):
    l = consultar(SQL_LECTURAS + " WHERE l.id=%s", (lid,), uno=True)
    return jsonify(l) if l else error("Lectura no encontrada", 404)


def validar_acumulado(medidor_id, fecha, acumulado, excluir_id=0):
    """El acumulado no puede bajar respecto a la lectura anterior ni superar a la siguiente."""
    ant = consultar("""SELECT acumulado_m3 FROM lecturas WHERE medidor_id=%s AND fecha<%s AND id<>%s
                       ORDER BY fecha DESC LIMIT 1""", (medidor_id, fecha, excluir_id), uno=True)
    if ant and acumulado < ant["acumulado_m3"]:
        return f"El acumulado ({acumulado}) no puede ser menor a la lectura anterior ({ant['acumulado_m3']})"
    sig = consultar("""SELECT acumulado_m3 FROM lecturas WHERE medidor_id=%s AND fecha>%s AND id<>%s
                       ORDER BY fecha LIMIT 1""", (medidor_id, fecha, excluir_id), uno=True)
    if sig and acumulado > sig["acumulado_m3"]:
        return f"El acumulado ({acumulado}) supera la lectura posterior ({sig['acumulado_m3']})"
    return None


@app.post("/api/lecturas")
@jwt_required()
def crear_lectura():
    d = request.get_json(silent=True) or {}
    f = faltantes(d, ["medidor_id", "fecha", "acumulado_m3"])
    if f:
        return error(f"Faltan campos: {', '.join(f)}")
    med = consultar("SELECT limite_m3 FROM medidores WHERE id=%s", (d["medidor_id"],), uno=True)
    if not med:
        return error("El medidor no existe", 404)
    acumulado = Decimal(str(d["acumulado_m3"]))
    if acumulado < 0:
        return error("acumulado_m3 no puede ser negativo")
    msg = validar_acumulado(d["medidor_id"], d["fecha"], acumulado)
    if msg:
        return error(msg)
    # el límite vigente del medidor se guarda junto a la lectura
    limite = d.get("limite_m3") or med["limite_m3"]
    nuevo, _ = ejecutar("""INSERT INTO lecturas (medidor_id, usuario_id, fecha, acumulado_m3, limite_m3)
                           VALUES (%s,%s,%s,%s,%s)""",
                        (d["medidor_id"], int(get_jwt_identity()), d["fecha"], acumulado, limite))
    return jsonify(id=nuevo, mensaje="Lectura registrada"), 201


@app.put("/api/lecturas/<int:lid>")
@jwt_required()
def editar_lectura(lid):
    d = request.get_json(silent=True) or {}
    f = faltantes(d, ["fecha", "acumulado_m3"])
    if f:
        return error(f"Faltan campos: {', '.join(f)}")
    act = consultar("SELECT * FROM lecturas WHERE id=%s", (lid,), uno=True)
    if not act:
        return error("Lectura no encontrada", 404)
    acumulado = Decimal(str(d["acumulado_m3"]))
    msg = validar_acumulado(act["medidor_id"], d["fecha"], acumulado, lid)
    if msg:
        return error(msg)
    ejecutar("UPDATE lecturas SET fecha=%s, acumulado_m3=%s, limite_m3=%s WHERE id=%s",
             (d["fecha"], acumulado, d.get("limite_m3") or act["limite_m3"], lid))
    return jsonify(mensaje="Lectura actualizada")


@app.delete("/api/lecturas/<int:lid>")
@solo_admin
def borrar_lectura(lid):
    _, n = ejecutar("DELETE FROM lecturas WHERE id=%s", (lid,))
    return jsonify(mensaje="Lectura eliminada") if n else error("Lectura no encontrada", 404)


# ---------------------------------------------------------------- consultas (problemas 3, 4 y 5)
# Lectura anterior = la de mayor fecha del mismo medidor con fecha menor a la actual.
DESDE_CONSUMO = """
FROM lecturas l
JOIN medidores m ON m.id = l.medidor_id
JOIN edificios e ON e.id = m.edificio_id
{union} lecturas ant
       ON ant.medidor_id = l.medidor_id
      AND ant.fecha = (SELECT MAX(l2.fecha) FROM lecturas l2
                       WHERE l2.medidor_id = l.medidor_id AND l2.fecha < l.fecha)
"""
CON_NULOS = DESDE_CONSUMO.format(union="LEFT JOIN")   # conserva la primera lectura (consumo NULL)
SOLO_PARES = DESDE_CONSUMO.format(union="JOIN")       # solo intervalos con lectura previa


@app.get("/api/consumos")
def consumos():
    """Problema 3: consumo entre lecturas consecutivas (?codigo= opcional)."""
    where, par = "", ()
    if request.args.get("codigo"):
        where, par = " WHERE m.codigo = %s", (request.args["codigo"],)
    sql = ("""SELECT e.nombre AS edificio, m.codigo, l.fecha,
                     ant.acumulado_m3 AS anterior_m3, l.acumulado_m3,
                     (l.acumulado_m3 - ant.acumulado_m3) AS consumo_m3, l.limite_m3,
                     ((l.acumulado_m3 - ant.acumulado_m3) > l.limite_m3) AS excede """
           + CON_NULOS + where + " ORDER BY m.codigo, l.fecha")
    filas = consultar(sql, par)
    for f in filas:
        f["excede"] = bool(f["excede"])
    return jsonify(filas)


@app.get("/api/excesos")
def excesos():
    """Problema 4: intervalos cuyo consumo supera el límite vigente."""
    sql = ("""SELECT e.nombre AS edificio, m.codigo, l.fecha,
                     (l.acumulado_m3 - ant.acumulado_m3) AS consumo_m3, l.limite_m3,
                     (l.acumulado_m3 - ant.acumulado_m3) - l.limite_m3 AS exceso_m3 """
           + SOLO_PARES + """ WHERE (l.acumulado_m3 - ant.acumulado_m3) > l.limite_m3
                              ORDER BY exceso_m3 DESC""")
    return jsonify(consultar(sql))


@app.get("/api/reportes/mensual")
def reporte_mensual():
    """Problema 5A: consumo por edificio y mes (?edificio_id= opcional)."""
    extra, par = "", ()
    if request.args.get("edificio_id"):
        extra, par = " WHERE e.id = %s", (request.args["edificio_id"],)
    sql = ("""SELECT e.nombre AS edificio, DATE_FORMAT(l.fecha, '%%Y-%%m') AS mes,
                     COUNT(*) AS intervalos,
                     SUM(l.acumulado_m3 - ant.acumulado_m3) AS consumo_total_m3 """
           + SOLO_PARES + extra
           + " GROUP BY e.id, e.nombre, DATE_FORMAT(l.fecha, '%%Y-%%m') ORDER BY mes, edificio")
    return jsonify(consultar(sql, par))


@app.get("/api/reportes/periodo")
def reporte_periodo():
    """Problema 5B: consumo de un edificio entre dos fechas (inclusive)."""
    eid, desde, hasta = (request.args.get(k) for k in ("edificio_id", "desde", "hasta"))
    if not (eid and desde and hasta):
        return error("Parámetros requeridos: edificio_id, desde, hasta (YYYY-MM-DD)")
    if desde > hasta:
        return error("'desde' no puede ser posterior a 'hasta'")
    resumen = consultar("""SELECT e.nombre AS edificio, COUNT(*) AS intervalos,
                                  SUM(l.acumulado_m3 - ant.acumulado_m3) AS consumo_total_m3 """
                        + SOLO_PARES + """ WHERE e.id = %s AND l.fecha BETWEEN %s AND %s
                                           GROUP BY e.id, e.nombre""", (eid, desde, hasta), uno=True)
    detalle = consultar("""SELECT m.codigo, l.fecha,
                                  (l.acumulado_m3 - ant.acumulado_m3) AS consumo_m3 """
                        + SOLO_PARES + """ WHERE e.id = %s AND l.fecha BETWEEN %s AND %s
                                           ORDER BY l.fecha, m.codigo""", (eid, desde, hasta))
    return jsonify(resumen=resumen, detalle=detalle)


if __name__ == "__main__":
    app.run(debug=True)
