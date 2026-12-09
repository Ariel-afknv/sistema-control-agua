USE sistema_control_agua;

-- 1. Inventario de edificios y medidores 
SELECT e.nombre AS edificio, m.codigo, m.marca, m.ubicacion, m.fecha_instalacion, m.limite_m3
FROM edificios e
JOIN medidores m ON m.edificio_id = e.id
ORDER BY e.nombre, m.codigo;

-- 2. Historial de lecturas de un medidor (filtro por código) 
SELECT m.codigo, l.fecha, l.acumulado_m3, l.limite_m3, u.nombre AS registrado_por
FROM lecturas l
JOIN medidores m ON m.id = l.medidor_id
JOIN usuarios  u ON u.id = l.usuario_id
WHERE m.codigo = 'mir-01'
ORDER BY l.fecha;

-- 3. Consumo entre lecturas consecutivas 
SELECT e.nombre AS edificio, m.codigo, l.fecha,
       ant.acumulado_m3 AS anterior_m3, l.acumulado_m3,
       (l.acumulado_m3 - ant.acumulado_m3) AS consumo_m3
FROM lecturas l
JOIN medidores m ON m.id = l.medidor_id
JOIN edificios e ON e.id = m.edificio_id
LEFT JOIN lecturas ant
       ON ant.medidor_id = l.medidor_id
      AND ant.fecha = (SELECT MAX(l2.fecha) FROM lecturas l2
                       WHERE l2.medidor_id = l.medidor_id AND l2.fecha < l.fecha)
ORDER BY m.codigo, l.fecha;

-- 4. Periodos con consumo sobre el límite
SELECT e.nombre AS edificio, m.codigo, l.fecha,
       (l.acumulado_m3 - ant.acumulado_m3) AS consumo_m3,
       l.limite_m3,
       (l.acumulado_m3 - ant.acumulado_m3) - l.limite_m3 AS exceso_m3
FROM lecturas l
JOIN medidores m ON m.id = l.medidor_id
JOIN edificios e ON e.id = m.edificio_id
JOIN lecturas ant
       ON ant.medidor_id = l.medidor_id
      AND ant.fecha = (SELECT MAX(l2.fecha) FROM lecturas l2
                       WHERE l2.medidor_id = l.medidor_id AND l2.fecha < l.fecha)
WHERE (l.acumulado_m3 - ant.acumulado_m3) > l.limite_m3
ORDER BY exceso_m3 DESC;

-- 5A. Reporte por edificio y mes 
SELECT e.nombre AS edificio, DATE_FORMAT(l.fecha, '%Y-%m') AS mes,
       COUNT(*) AS intervalos, SUM(l.acumulado_m3 - ant.acumulado_m3) AS consumo_total_m3
FROM lecturas l
JOIN medidores m ON m.id = l.medidor_id
JOIN edificios e ON e.id = m.edificio_id
JOIN lecturas ant
       ON ant.medidor_id = l.medidor_id
      AND ant.fecha = (SELECT MAX(l2.fecha) FROM lecturas l2
                       WHERE l2.medidor_id = l.medidor_id AND l2.fecha < l.fecha)
GROUP BY e.id, e.nombre, DATE_FORMAT(l.fecha, '%Y-%m')
ORDER BY mes, edificio;

-- 5B. Reporte por edificio y periodo (ej.: Mirador, noviembre)
SELECT e.nombre AS edificio, COUNT(*) AS intervalos,
       SUM(l.acumulado_m3 - ant.acumulado_m3) AS consumo_total_m3
FROM lecturas l
JOIN medidores m ON m.id = l.medidor_id
JOIN edificios e ON e.id = m.edificio_id
JOIN lecturas ant
       ON ant.medidor_id = l.medidor_id
      AND ant.fecha = (SELECT MAX(l2.fecha) FROM lecturas l2
                       WHERE l2.medidor_id = l.medidor_id AND l2.fecha < l.fecha)
WHERE e.id = 1 AND l.fecha BETWEEN '2026-11-01' AND '2026-11-30'
GROUP BY e.id, e.nombre;
