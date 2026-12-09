# Sistema de Control del Consumo de Agua
API REST con Flask + MySQL + JWT y frontend en HTML/Bootstrap/JavaScript.

## Instalación

python -m venv env
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
pip install pymysql
pip install flask-jwt-extended

# Base de datos (MySQL/MariaDB)
# Crea la base de datos del 1 al 3 de la carpeta database

Configure usuario/clave de MySQL y la clave JWT con variables de entorno
(`DB_USER`, `DB_PASSWORD`, `JWT_SECRET_KEY`) o editando `config.py`.

## Ejecutar
```bash
python app.py        # http://127.0.0.1:5000
```
Usuarios de prueba: `admin / admin123` (rol admin) y `operador / operador123` (rol operador).

## Estructura
- `app.py` API REST · `config.py` configuración · `templates/` y `static/` frontend
- `database/` scripts SQL (tablas, datos de prueba con el medidor musk-01, consultas, backup)
- `docs/` diagrama ER y capturas
