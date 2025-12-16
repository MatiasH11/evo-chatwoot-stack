# Guía de Inicio - Desarrollo Local

Esta guía explica cómo iniciar los servicios en tu **máquina local** para desarrollo.

> **Para deployment en producción**, ver [DEPLOYMENT.md](./DEPLOYMENT.md)

---

## 🚀 Inicio Rápido (Recomendado)

**La forma más fácil de iniciar todo:**

```bash
./start.sh
```

El script automáticamente:
- ✅ Inicia la infraestructura (PostgreSQL + Redis) si no está corriendo
- ✅ Crea las bases de datos si no existen
- ✅ **Preserva datos existentes** (no limpia nada)
- ✅ Inicia Evolution API
- ✅ Inicia Chatwoot con inicialización automática

---

## 📋 Inicio Manual (Paso a Paso)

Si preferís iniciar manualmente o troubleshootear:

### 1️⃣ Infrastructure (PRIMERO)

```bash
cd infrastructure
docker compose up -d
```

Esto inicia:
- PostgreSQL con las databases `evolution` y `chatwoot` 
- Redis compartido

### 2️⃣ Evolution API

```bash
cd evolution
docker compose up -d
```

Evolution conectará automáticamente y ejecutará sus migraciones.

### 3️⃣ Chatwoot

```bash
cd chatwoot
docker compose up -d
```

**¡Eso es todo!** El servicio `init` ejecutará automáticamente `db:chatwoot_prepare` antes de iniciar la aplicación.

> **Nota:** La primera vez puede tardar unos minutos mientras prepara la base de datos. Seguí el progreso con:
> ```bash
> docker logs -f chatwoot_init
> ```

---

## ✅ Verificación

```bash
# Verificar que todo está corriendo
docker ps

# Deberías ver:
# - shared_postgres
# - shared_redis
# - evolution_api  
# - chatwoot_app
# - chatwoot_sidekiq
```

**Acceso:**
- Evolution API: http://localhost:8080
- Evolution Manager: http://localhost:8080/manager
- Chatwoot: http://localhost:3000

---

## 🔄 Actualizaciones

Cuando actualices las imágenes a nuevas versiones:

```bash
# Evolution API
cd evolution
docker compose pull
docker compose up -d

# Chatwoot
cd chatwoot
docker compose pull
docker compose run --rm chatwoot bundle exec rails db:chatwoot_prepare
docker compose up -d
```

---

## 🛑 Detener Servicios

```bash
# Detener todo (preserva datos)
cd chatwoot && docker compose down
cd evolution && docker compose down
cd infrastructure && docker compose down
```

---

## 🐛 Troubleshooting

### Chatwoot no inicia

```bash
# Ver logs de inicialización
docker logs -f chatwoot_init

# Ver logs de la app
docker logs -f chatwoot_app
```

### Evolution API no responde

```bash
# Verificar PostgreSQL
docker exec shared_postgres pg_isready -U postgres_admin

# Ver logs
docker logs -f evolution_api
```

### Puerto ya en uso

```bash
# Ver qué está usando el puerto
sudo lsof -i :8080  # o el puerto que sea
```
