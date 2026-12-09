SET NAMES utf8mb4;

DROP DATABASE IF EXISTS sistema_control_agua;
CREATE DATABASE sistema_control_agua CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE sistema_control_agua;

CREATE TABLE usuarios (
  id     INT AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(50)  NOT NULL UNIQUE,
  clave  VARCHAR(255) NOT NULL,
  rol    ENUM('admin','operador') NOT NULL DEFAULT 'operador'
) ENGINE=InnoDB;

CREATE TABLE edificios (
  id        INT AUTO_INCREMENT PRIMARY KEY,
  nombre    VARCHAR(100) NOT NULL UNIQUE,
  direccion VARCHAR(200) NOT NULL,
  zona      VARCHAR(80)  NOT NULL
) ENGINE=InnoDB;

CREATE TABLE medidores (
  id               INT AUTO_INCREMENT PRIMARY KEY,
  edificio_id      INT NOT NULL,
  codigo           VARCHAR(20) NOT NULL UNIQUE,
  marca            VARCHAR(50) NOT NULL,
  ubicacion        VARCHAR(100) NOT NULL,
  fecha_instalacion DATE NOT NULL,
  limite_m3        DECIMAL(12,2) NOT NULL,
  CONSTRAINT fk_medidor_edificio FOREIGN KEY (edificio_id)
    REFERENCES edificios(id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE lecturas (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  medidor_id    INT NOT NULL,
  usuario_id    INT NOT NULL,
  fecha         DATE NOT NULL,
  acumulado_m3  DECIMAL(12,2) NOT NULL,
  limite_m3     DECIMAL(12,2) NOT NULL,
  CONSTRAINT fk_lectura_medidor FOREIGN KEY (medidor_id)
    REFERENCES medidores(id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_lectura_usuario FOREIGN KEY (usuario_id)
    REFERENCES usuarios(id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT uq_medidor_fecha UNIQUE (medidor_id, fecha)
) ENGINE=InnoDB;

CREATE INDEX idx_lecturas_fecha ON lecturas(fecha);
