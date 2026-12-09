const API ='/api';
let token =localStorage.getItem('token');
let usuario =JSON.parse(localStorage.getItem('usuario') || 'null');
let vistaActual ='edificios';
const cache= {};
const $ = (s) =>document.querySelector(s);
const esc = (v) => String(v ??'').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const fmt = (v) =>(v === null||v === undefined)?'<span class="text-muted">—</span>' : Number(v).toFixed(2);

function alerta(msg,tipo='success') {
  $('#alerta').innerHTML =`<div class="alert alert-${tipo} alert-dismissible fade show">${esc(msg)}
    <button class="btn-close" data-bs-dismiss="alert"></button></div>`;
}

async function api(ruta, metodo = 'GET', cuerpo = null) {
  const h = {'Content-Type': 'application/json'};
  if (token) h['Authorization'] = 'Bearer ' + token;
  const r = await fetch(API + ruta, {method: metodo, headers: h, body: cuerpo ? JSON.stringify(cuerpo) : null});
  const datos = await r.json().catch(() => ({}));
  if (r.status === 401 || r.status === 422) { if (token) cerrarSesion(false); }
  if (!r.ok) throw new Error(datos.error || datos.msg || 'Error ' + r.status);
  return datos;
}
const esAdmin = ()=>usuario && usuario.rol === 'admin';

function pintarSesion(){
  $('#zonaSesion').innerHTML= usuario
    ? `<span class="badge bg-light text-primary"><i class="bi bi-person"></i> ${esc(usuario.nombre)} (${esc(usuario.rol)})</span>
    <button class="btn btn-sm btn-outline-light" onclick="cerrarSesion()">Salir</button>`
    : `<button class="btn btn-sm btn-light" onclick="mostrarLogin()">Iniciar sesión</button>`;
}
function mostrarLogin(){$('#vistaLogin').classList.remove('d-none'); $('#vistaApp').classList.add('d-none'); }
function ocultarLogin(){$('#vistaLogin').classList.add('d-none'); $('#vistaApp').classList.remove('d-none'); }
function cerrarSesion(aviso =true){
  token = null; usuario = null; localStorage.clear(); pintarSesion(); ocultarLogin(); cargarVista(vistaActual);
  if (aviso)alerta('Sesión cerrada', 'info');
}
$('#btnLogin').onclick=async ()=>{
  try{
    const r=await api('/auth/login', 'POST', {nombre: $('#loginUsuario').value, clave: $('#loginClave').value});
    token= r.token; usuario = r.usuario;
    localStorage.setItem('token', token); localStorage.setItem('usuario', JSON.stringify(usuario));
    $('#errLogin').classList.add('d-none'); $('#loginClave').value = '';
    pintarSesion();ocultarLogin();cargarVista(vistaActual);
    alerta('Bienvenido, ' + usuario.nombre);
  } catch (e) { $('#errLogin').textContent = e.message; $('#errLogin').classList.remove('d-none'); }
};

const ENT ={
  edificios: {
    titulo:'Edificios', singular: 'edificio',
    cols:[['id','ID'],['nombre','Nombre'],['direccion','Dirección'],['zona','Zona']],
    campos:[{n:'nombre',l:'Nombre'},{n:'direccion',l:'Dirección'},{n:'zona',l:'Zona'}],
  },
  medidores: {
    titulo:'Medidores',singular: 'medidor',
    cols:[['id','ID'],['codigo','Código'],['edificio','Edificio'],['marca','Marca'],['ubicacion','Ubicación'],
    ['fecha_instalacion','Instalación'],['limite_m3','Límite m³','num']],
    campos: [{n:'edificio_id',l:'Edificio',t:'select',src:'edificios',et:'nombre'},
    {n:'codigo',l:'Código (ej. mir-01)'},{n:'marca',l:'Marca'},{n:'ubicacion',l:'Ubicación'},
    {n:'fecha_instalacion',l:'Fecha de instalación',t:'date'},
    {n:'limite_m3',l:'Límite por intervalo (m³)',t:'number'}],
  },
  lecturas:{
    titulo: 'Lecturas', singular: 'lectura', nuevo: 'Nueva',
    cols: [['id','ID'],['fecha','Fecha'],['codigo','Medidor'],['edificio','Edificio'],
           ['acumulado_m3','Acumulado m³','num'],['limite_m3','Límite m³','num'],['usuario','Registró']],
    campos: [{n:'medidor_id',l:'Medidor',t:'select',src:'medidores',et:'codigo',soloNuevo:true},
             {n:'fecha',l:'Fecha',t:'date'},
             {n:'acumulado_m3',l:'Lectura acumulada (m³)',t:'number'}],
    filtro:true,
  },
};

async function vistaCrud(clave) {
  const E=ENT[clave];
  const filtro =E.filtro ?`<div class="input-group input-group-sm w-auto">
      <input id="filtroCodigo" class="form-control" placeholder="Filtrar por código (ej. mir-01)">
      <button class="btn btn-outline-primary" onclick="vistaCrud('${clave}')"><i class="bi bi-search"></i></button></div>` : '';
  const codigo =E.filtro && $('#filtroCodigo') ? $('#filtroCodigo').value : '';
  const datos =await api('/' + clave + (codigo ? '?codigo=' + encodeURIComponent(codigo) : ''));
  cache[clave]= datos;
  const head= E.cols.map(c => `<th class="${c[2]||''}">${c[1]}</th>`).join('') + (usuario ? '<th></th>' : '');
  const filas =datos.map(f =>`<tr>${E.cols.map(c => `<td class="${c[2]||''}">${c[2]==='num' ? fmt(f[c[0]]) : esc(f[c[0]])}</td>`).join('')}
    ${usuario? `<td class="text-end text-nowrap">
      <button class="btn btn-sm btn-outline-primary" onclick="abrirForm('${clave}',${f.id})"><i class="bi bi-pencil"></i></button>
      ${esAdmin() ?`<button class="btn btn-sm btn-outline-danger" onclick="eliminar('${clave}',${f.id})"><i class="bi bi-trash"></i></button>` : ''}
    </td>` : ''}</tr>`).join('');
  $('#contenido').innerHTML = `
    <div class="d-flex justify-content-between align-items-center mb-3 flex-wrap gap-2">
      <h5 class="mb-0">${E.titulo}</h5>${filtro}
      ${usuario ? `<button class="btn btn-primary btn-sm" onclick="abrirForm('${clave}')"><i class="bi bi-plus-lg"></i> ${E.nuevo || 'Nuevo'} ${E.singular}</button>` : '<small class="text-muted">Inicie sesión para modificar datos</small>'}
    </div>
    <div class="table-responsive"><table class="table table-hover align-middle"><thead><tr>${head}</tr></thead>
    <tbody>${filas || '<tr><td colspan="9" class="text-muted text-center">Sin registros</td></tr>'}</tbody></table></div>`;
  if (codigo && $('#filtroCodigo')) $('#filtroCodigo').value = codigo;
}

let modal, editando =null;
async function abrirForm(clave, id = null) {
  const E =ENT[clave]; editando = {clave, id};
  const reg =id ?cache[clave].find(x => x.id === id) : {};
  let html= '';
  for (const c of E.campos) {
    if (c.soloNuevo && id){ html += `<div class="mb-2"><label class="form-label">${c.l}</label><input class="form-control" disabled value="${esc(reg.codigo)}"></div>`; continue; }
    if (c.t === 'select'){
      const lista = await api('/' + c.src);
      html += `<div class="mb-2"><label class="form-label">${c.l}</label><select class="form-select" id="f_${c.n}">
        ${lista.map(o => `<option value="${o.id}" ${reg[c.n]==o.id?'selected':''}>${esc(o[c.et])}</option>`).join('')}</select></div>`;
    } else {
      html +=`<div class="mb-2"><label class="form-label">${c.l}</label>
        <input class="form-control" id="f_${c.n}" type="${c.t||'text'}" ${c.t==='number'?'step="0.01" min="0"':''} value="${esc(reg[c.n] ?? '')}"></div>`;
    }
  }
  $('#modalTitulo').textContent = (id ? 'Editar ' : 'Nuevo ') + E.singular;
  $('#modalCuerpo').innerHTML = html + '<div id="errForm" class="alert alert-danger d-none py-2 mt-2"></div>';
  modal = modal || new bootstrap.Modal($('#modalForm')); modal.show();
}
$('#modalGuardar').onclick = async () => {
  const {clave, id} = editando, E = ENT[clave], cuerpo = {};
  E.campos.forEach(c => { const el = $('#f_' + c.n); if (el) cuerpo[c.n] = el.value; });
  try {
    await api('/' + clave + (id ? '/' + id : ''), id ? 'PUT' : 'POST', cuerpo);
    modal.hide(); alerta(id ? 'Registro actualizado' : 'Registro creado'); vistaCrud(clave);
  } catch (e) { $('#errForm').textContent = e.message; $('#errForm').classList.remove('d-none'); }
};
async function eliminar(clave, id) {
  if (!confirm('¿Eliminar este registro?')) return;
  try { await api('/' + clave + '/' + id, 'DELETE'); alerta('Registro eliminado'); vistaCrud(clave); }
  catch (e) { alerta(e.message, 'danger'); }
}

async function vistaConsumos(){
  $('#contenido').innerHTML =`<div class="d-flex justify-content-between mb-3 flex-wrap gap-2"><h5 class="mb-0">Consumo entre lecturas consecutivas</h5>
    <div class="input-group input-group-sm w-auto"><input id="fCons" class="form-control" placeholder="Código de medidor">
    <button class="btn btn-outline-primary" onclick="cargarConsumos()">Filtrar</button></div></div><div id="tabla"></div>`;
  cargarConsumos();
}
async function cargarConsumos() {
  const c = $('#fCons').value;
  const d = await api('/consumos' + (c ? '?codigo=' + encodeURIComponent(c) : ''));
  $('#tabla').innerHTML = `<div class="table-responsive"><table class="table align-middle"><thead><tr><th>Edificio</th><th>Medidor</th><th>Fecha</th>
    <th class="num">Anterior</th><th class="num">Actual</th><th class="num">Consumo m³</th><th class="num">Límite</th><th></th></tr></thead><tbody>
    ${d.map(f => `<tr class="${f.excede?'fila-exceso':''}"><td>${esc(f.edificio)}</td><td>${esc(f.codigo)}</td><td>${f.fecha}</td>
    <td class="num">${fmt(f.anterior_m3)}</td><td class="num">${fmt(f.acumulado_m3)}</td><td class="num fw-bold">${fmt(f.consumo_m3)}</td>
    <td class="num">${fmt(f.limite_m3)}</td><td>${f.excede?'<span class="badge bg-danger">Excede</span>':''}</td></tr>`).join('')}
    </tbody></table></div><small class="text-muted">La primera lectura de cada medidor no tiene consumo (no hay lectura previa).</small>`;
}

async function vistaExcesos(){
  const d = await api('/excesos');
  $('#contenido').innerHTML =`<h5 class="mb-3">Periodos con consumo sobre el límite</h5>` + (d.length ?
    `<div class="table-responsive"><table class="table align-middle"><thead><tr><th>Edificio</th><th>Medidor</th><th>Fecha</th>
    <th class="num">Consumo m³</th><th class="num">Límite m³</th><th class="num">Exceso m³</th></tr></thead><tbody>
    ${d.map(f => `<tr class="fila-exceso"><td>${esc(f.edificio)}</td><td>${esc(f.codigo)}</td><td>${f.fecha}</td>
    <td class="num">${fmt(f.consumo_m3)}</td><td class="num">${fmt(f.limite_m3)}</td><td class="num fw-bold text-danger">+${fmt(f.exceso_m3)}</td></tr>`).join('')}
    </tbody></table></div>`: '<div class="alert alert-success">No hay excesos registrados.</div>');
}

async function vistaReportes(){
  const eds = await api('/edificios');
  const op = eds.map(e => `<option value="${e.id}">${esc(e.nombre)}</option>`).join('');
  $('#contenido').innerHTML = `
    <h5>Reporte por edificio y mes</h5>
    <div class="row g-2 mb-3"><div class="col-md-5"><select id="rMesEd" class="form-select"><option value="">Todos los edificios</option>${op}</select></div>
    <div class="col-auto"><button class="btn btn-primary" onclick="repMensual()">Generar</button></div></div>
    <div id="resMes" class="mb-4"></div><hr>
    <h5>Reporte por edificio y periodo</h5>
    <div class="row g-2 mb-3"><div class="col-md-4"><select id="rPerEd" class="form-select">${op}</select></div>
    <div class="col-md-3"><input id="rDesde" type="date" class="form-control" value="2026-11-01"></div>
    <div class="col-md-3"><input id="rHasta" type="date" class="form-control" value="2026-11-30"></div>
    <div class="col-auto"><button class="btn btn-primary" onclick="repPeriodo()">Generar</button></div></div><div id="resPer"></div>`;
}
async function repMensual(){
  const e = $('#rMesEd').value;
  const d = await api('/reportes/mensual' + (e ? '?edificio_id=' + e : ''));
  $('#resMes').innerHTML= `<table class="table table-sm"><thead><tr><th>Edificio</th><th>Mes</th><th class="num">Intervalos</th><th class="num">Consumo total m³</th></tr></thead><tbody>
    ${d.map(f =>`<tr><td>${esc(f.edificio)}</td><td>${f.mes}</td><td class="num">${f.intervalos}</td><td class="num fw-bold">${fmt(f.consumo_total_m3)}</td></tr>`).join('')}</tbody></table>`;
}
async function repPeriodo() {
  try {
    const q =`?edificio_id=${$('#rPerEd').value}&desde=${$('#rDesde').value}&hasta=${$('#rHasta').value}`;
    const d =await api('/reportes/periodo' + q);
    $('#resPer').innerHTML = d.resumen
      ? `<div class="alert alert-info">${esc(d.resumen.edificio)}: <b>${fmt(d.resumen.consumo_total_m3)} m³</b> en ${d.resumen.intervalos} intervalo(s)</div>
         <table class="table table-sm"><thead><tr><th>Medidor</th><th>Fecha</th><th class="num">Consumo m³</th></tr></thead><tbody>
         ${d.detalle.map(f => `<tr><td>${esc(f.codigo)}</td><td>${f.fecha}</td><td class="num">${fmt(f.consumo_m3)}</td></tr>`).join('')}</tbody></table>`
      : '<div class="alert alert-warning">Sin consumos en ese periodo.</div>';
  } catch (e) { $('#resPer').innerHTML = `<div class="alert alert-danger">${esc(e.message)}</div>`; }
}

async function cargarVista(v) {
  vistaActual = v;
  document.querySelectorAll('#pestanas .nav-link').forEach(b => b.classList.toggle('active', b.dataset.vista === v));
  try {
    if (ENT[v]) await vistaCrud(v);
    else if (v === 'consumos') await vistaConsumos();
    else if (v === 'excesos') await vistaExcesos();
    else if (v === 'reportes') await vistaReportes();
  } catch (e) { alerta(e.message, 'danger'); }
}
document.querySelectorAll('#pestanas .nav-link').forEach(b => b.onclick = () => cargarVista(b.dataset.vista));
pintarSesion(); cargarVista('edificios');
