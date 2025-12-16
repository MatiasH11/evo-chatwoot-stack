-- Script de inicialización para crear las bases de datos
-- Se ejecuta automáticamente la primera vez que arranca Postgres

-- Crear base de datos para Evolution API
CREATE DATABASE evolution;

-- Crear base de datos para Chatwoot
CREATE DATABASE chatwoot;

-- Otorgar permisos (el usuario ya existe desde POSTGRES_USER)
GRANT ALL PRIVILEGES ON DATABASE evolution TO postgres_admin;
GRANT ALL PRIVILEGES ON DATABASE chatwoot TO postgres_admin;

-- Habilitar extensión pgvector para Chatwoot
\c chatwoot
CREATE EXTENSION IF NOT EXISTS vector;
