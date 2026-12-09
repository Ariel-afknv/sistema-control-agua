import os
from datetime import timedelta

DB_HOST = os.environ.get("DB_HOST", "localhost")
DB_USER = os.environ.get("DB_USER", "root")
DB_PASSWORD = os.environ.get("DB_PASSWORD", "")
DB_NAME = os.environ.get("DB_NAME", "sistema_control_agua")

# Configuración JWT
JWT_SECRET_KEY = os.environ.get("JWT_SECRET_KEY", "cambia-esta-clave-secreta-en-produccion-32b")
JWT_ACCESS_TOKEN_EXPIRES = timedelta(hours=2)
