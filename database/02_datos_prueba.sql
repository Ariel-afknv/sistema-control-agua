SET NAMES utf8mb4;
USE sistema_control_agua;

-- Contraseñas de prueba: admin / admin123  y  operador / operador123



INSERT INTO usuarios (nombre, clave, rol) VALUES
('admin',    'scrypt:32768:8:1$KznPVBXugGziBOID$7c269b4ab259a6404d6fba69df2918ff40a178f06e6b6a05e9e00690e5c611d0f38bb008342a82735c28e9543578902cae694ee2e00d588040def3de8ad2fec2', 'admin'),
('operador', 'scrypt:32768:8:1$HQjYnBYEl2o4JMTF$01a6464d988d02a93cba6cb38fdfbd343d9b4dea761a3137c9b0e9f310d2ec2b9eb18e77dfc5b059b1092ab1fea88a68bd9f6263abf782e9fcebf4fa8bb4de9f', 'operador');

INSERT INTO edificios (nombre, direccion, zona) VALUES
('Edificio Mirador',  'Av. Arce 2345',        'Sopocachi'),
('Edificio Kantuta',  'Calle Murillo 780',    'Centro'),
('Edificio Illimani', 'Av. Ballivián 1020',   'Calacoto');

INSERT INTO medidores (edificio_id, codigo, marca, ubicacion, fecha_instalacion, limite_m3) VALUES
(1, 'musk-01', 'musk',  'Sótano - tanque principal', '2025-03-10', 25.00),
(1, 'mir-02',  'Elster','Planta baja - jardín',      '2025-03-10', 15.00),
(2, 'kan-01',  'Itron', 'Cuarto de máquinas',        '2025-06-01', 20.00),
(3, 'ill-01',  'Sensus','Azotea - tanque elevado',   '2025-08-15', 30.00);


INSERT INTO lecturas (medidor_id, usuario_id, fecha, acumulado_m3, limite_m3) VALUES
(1, 2, '2026-09-15',  85.00, 25.00),
(1, 2, '2026-10-15', 105.00, 25.00),
(1, 2, '2026-10-31', 125.00, 25.00),
(1, 2, '2026-11-15', 157.00, 25.00),

(2, 2, '2026-10-31',  60.00, 15.00),
(2, 2, '2026-11-15',  67.00, 15.00),
(2, 2, '2026-11-30',  74.00, 15.00),

(3, 1, '2026-10-31', 200.00, 20.00),
(3, 1, '2026-11-20', 226.00, 20.00),

(4, 2, '2026-10-15', 300.00, 30.00),
(4, 2, '2026-11-15', 318.00, 30.00);

SET NAMES utf8mb4;
USE sistema_control_agua;

-- Contraseñas de prueba: admin / admin123  y  operador / operador123



INSERT INTO usuarios (nombre, clave, rol) VALUES
('admin',    'scrypt:32768:8:1$KznPVBXugGziBOID$7c269b4ab259a6404d6fba69df2918ff40a178f06e6b6a05e9e00690e5c611d0f38bb008342a82735c28e9543578902cae694ee2e00d588040def3de8ad2fec2', 'admin'),
('operador', 'scrypt:32768:8:1$HQjYnBYEl2o4JMTF$01a6464d988d02a93cba6cb38fdfbd343d9b4dea761a3137c9b0e9f310d2ec2b9eb18e77dfc5b059b1092ab1fea88a68bd9f6263abf782e9fcebf4fa8bb4de9f', 'operador');

INSERT INTO edificios (nombre, direccion, zona) VALUES
('Edificio Mirador',  'Av. Arce 2345',        'Sopocachi'),
('Edificio Kantuta',  'Calle Murillo 780',    'Centro'),
('Edificio Illimani', 'Av. Ballivián 1020',   'Calacoto');

INSERT INTO medidores (edificio_id, codigo, marca, ubicacion, fecha_instalacion, limite_m3) VALUES
(1, 'musk-01', 'musk',  'Sótano - tanque principal', '2025-03-10', 25.00),
(1, 'mir-02',  'Elster','Planta baja - jardín',      '2025-03-10', 15.00),
(2, 'kan-01',  'Itron', 'Cuarto de máquinas',        '2025-06-01', 20.00),
(3, 'ill-01',  'Sensus','Azotea - tanque elevado',   '2025-08-15', 30.00);


INSERT INTO lecturas (medidor_id, usuario_id, fecha, acumulado_m3, limite_m3) VALUES
(1, 2, '2026-09-15',  85.00, 25.00),
(1, 2, '2026-10-15', 105.00, 25.00),
(1, 2, '2026-10-31', 125.00, 25.00),
(1, 2, '2026-11-15', 157.00, 25.00),

(2, 2, '2026-10-31',  60.00, 15.00),
(2, 2, '2026-11-15',  67.00, 15.00),
(2, 2, '2026-11-30',  74.00, 15.00),

(3, 1, '2026-10-31', 200.00, 20.00),
(3, 1, '2026-11-20', 226.00, 20.00),

(4, 2, '2026-10-15', 300.00, 30.00),
(4, 2, '2026-11-15', 318.00, 30.00);

