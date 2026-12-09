/*M!999999\- enable the sandbox mode */ 
-- MariaDB dump 10.19  Distrib 10.11.14-MariaDB, for debian-linux-gnu (x86_64)
--
-- Host: localhost    Database: sistema_control_agua
-- ------------------------------------------------------
-- Server version	10.11.14-MariaDB-0ubuntu0.24.04.1

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Current Database: `sistema_control_agua`
--

/*!40000 DROP DATABASE IF EXISTS `sistema_control_agua`*/;

CREATE DATABASE /*!32312 IF NOT EXISTS*/ `sistema_control_agua` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci */;

USE `sistema_control_agua`;

--
-- Table structure for table `edificios`
--

DROP TABLE IF EXISTS `edificios`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `edificios` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `nombre` varchar(100) NOT NULL,
  `direccion` varchar(200) NOT NULL,
  `zona` varchar(80) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `nombre` (`nombre`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `edificios`
--

LOCK TABLES `edificios` WRITE;
/*!40000 ALTER TABLE `edificios` DISABLE KEYS */;
INSERT INTO `edificios` VALUES
(1,'Edificio Mirador','Av. Arce 2345','Sopocachi'),
(2,'Edificio Kantuta','Calle Murillo 780','Centro'),
(3,'Edificio Illimani','Av. Ballivián 1020','Calacoto');
/*!40000 ALTER TABLE `edificios` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `lecturas`
--

DROP TABLE IF EXISTS `lecturas`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `lecturas` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `medidor_id` int(11) NOT NULL,
  `usuario_id` int(11) NOT NULL,
  `fecha` date NOT NULL,
  `acumulado_m3` decimal(12,2) NOT NULL,
  `limite_m3` decimal(12,2) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_medidor_fecha` (`medidor_id`,`fecha`),
  KEY `fk_lectura_usuario` (`usuario_id`),
  KEY `idx_lecturas_fecha` (`fecha`),
  CONSTRAINT `fk_lectura_medidor` FOREIGN KEY (`medidor_id`) REFERENCES `medidores` (`id`) ON UPDATE CASCADE,
  CONSTRAINT `fk_lectura_usuario` FOREIGN KEY (`usuario_id`) REFERENCES `usuarios` (`id`) ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `lecturas`
--

LOCK TABLES `lecturas` WRITE;
/*!40000 ALTER TABLE `lecturas` DISABLE KEYS */;
INSERT INTO `lecturas` VALUES
(1,1,2,'2026-09-15',85.00,25.00),
(2,1,2,'2026-10-15',105.00,25.00),
(3,1,2,'2026-10-31',125.00,25.00),
(4,1,2,'2026-11-15',157.00,25.00),
(5,2,2,'2026-10-31',60.00,15.00),
(6,2,2,'2026-11-15',67.00,15.00),
(7,2,2,'2026-11-30',74.00,15.00),
(8,3,1,'2026-10-31',200.00,20.00),
(9,3,1,'2026-11-20',226.00,20.00),
(10,4,2,'2026-10-15',300.00,30.00),
(11,4,2,'2026-11-15',318.00,30.00);
/*!40000 ALTER TABLE `lecturas` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `medidores`
--

DROP TABLE IF EXISTS `medidores`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `medidores` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `edificio_id` int(11) NOT NULL,
  `codigo` varchar(20) NOT NULL,
  `marca` varchar(50) NOT NULL,
  `ubicacion` varchar(100) NOT NULL,
  `fecha_instalacion` date NOT NULL,
  `limite_m3` decimal(12,2) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `codigo` (`codigo`),
  KEY `fk_medidor_edificio` (`edificio_id`),
  CONSTRAINT `fk_medidor_edificio` FOREIGN KEY (`edificio_id`) REFERENCES `edificios` (`id`) ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `medidores`
--

LOCK TABLES `medidores` WRITE;
/*!40000 ALTER TABLE `medidores` DISABLE KEYS */;
INSERT INTO `medidores` VALUES
(1,1,'mir-01','Zenner','Sótano - tanque principal','2025-03-10',25.00),
(2,1,'mir-02','Elster','Planta baja - jardín','2025-03-10',15.00),
(3,2,'kan-01','Itron','Cuarto de máquinas','2025-06-01',20.00),
(4,3,'ill-01','Sensus','Azotea - tanque elevado','2025-08-15',30.00);
/*!40000 ALTER TABLE `medidores` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `usuarios`
--

DROP TABLE IF EXISTS `usuarios`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `usuarios` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `nombre` varchar(50) NOT NULL,
  `clave` varchar(255) NOT NULL,
  `rol` enum('admin','operador') NOT NULL DEFAULT 'operador',
  PRIMARY KEY (`id`),
  UNIQUE KEY `nombre` (`nombre`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `usuarios`
--

LOCK TABLES `usuarios` WRITE;
/*!40000 ALTER TABLE `usuarios` DISABLE KEYS */;
INSERT INTO `usuarios` VALUES
(1,'admin','scrypt:32768:8:1$KznPVBXugGziBOID$7c269b4ab259a6404d6fba69df2918ff40a178f06e6b6a05e9e00690e5c611d0f38bb008342a82735c28e9543578902cae694ee2e00d588040def3de8ad2fec2','admin'),
(2,'operador','scrypt:32768:8:1$HQjYnBYEl2o4JMTF$01a6464d988d02a93cba6cb38fdfbd343d9b4dea761a3137c9b0e9f310d2ec2b9eb18e77dfc5b059b1092ab1fea88a68bd9f6263abf782e9fcebf4fa8bb4de9f','operador');
/*!40000 ALTER TABLE `usuarios` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Dumping routines for database 'sistema_control_agua'
--
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-09 19:09:50
