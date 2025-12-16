# Multi-Service MVP

Arquitectura multi-servicio con Evolution API y Chatwoot compartiendo infraestructura (PostgreSQL + Redis).

## 🏠 Desarrollo Local

Para desarrollo en tu máquina local:

```bash
./start.sh
```

El script automáticamente:
- ✅ Inicia infraestructura (PostgreSQL + Redis)
- ✅ Crea bases de datos si no existen
- ✅ Inicia Evolution API
- ✅ Inicia Chatwoot con inicialización automática

**Acceso:**
- **Evolution API**: http://localhost:8080
- **Evolution Manager**: http://localhost:8080/manager  
- **Chatwoot**: http://localhost:3000

📖 **Detalles**: Ver [STARTUP_GUIDE.md](./STARTUP_GUIDE.md)

---

## 🌐 Deployment en Producción

### Deployment Rápido (Sin Dominio)

Para deployar en un servidor cloud (VPS):

```bash
./deploy.sh
```

**Acceso por IP del servidor:**
- **Evolution API**: `http://IP_SERVIDOR:8080`
- **Chatwoot**: `http://IP_SERVIDOR:3000`
- **Traefik Dashboard**: `http://IP_SERVIDOR:8081/dashboard/`

### Con Dominio Personalizado (Opcional)

Cuando tengas un dominio configurado:

```bash
./enable-domain.sh
```

**Acceso con SSL automático:**
- **Evolution API**: `https://evo.tudominio.com`
- **Chatwoot**: `https://chatwoot.tudominio.com`

📖 **Guía completa**: Ver [DEPLOYMENT.md](./DEPLOYMENT.md)

---

## 📁 Estructura

```
mvp/
├── infrastructure/     # PostgreSQL + Redis compartidos
├── traefik/           # Reverse proxy (solo producción)
├── evolution/         # Evolution API
├── chatwoot/          # Chatwoot
├── start.sh           # 🏠 Desarrollo local
├── deploy.sh          # 🌐 Deployment producción
└── enable-domain.sh   # 🔒 Habilitar dominio + SSL
```

---

## 🚀 Chatwoot Enterprise

Para actualizar Chatwoot a la edición Enterprise después de la instalación:

```bash
./chatwoot-enterprise.sh
```

Esto configurará:
- Pricing Plan: Enterprise
- Plan Quantity: 10000
- Installation Identifier personalizado

> **Nota:** Ejecutar solo DESPUÉS de que Chatwoot esté completamente inicializado.

---

## 🛠️ Comandos Útiles

```bash
# Ver estado de todos los servicios
docker ps

# Ver logs (en cada directorio)
docker compose logs -f

# Detener todo
cd chatwoot && docker compose down
cd evolution && docker compose down
cd infrastructure && docker compose down
# En producción también:
cd traefik && docker compose down
```

---

## 📚 Documentación

- **[STARTUP_GUIDE.md](./STARTUP_GUIDE.md)** - Inicio manual paso a paso (desarrollo)
- **[DEPLOYMENT.md](./DEPLOYMENT.md)** - Guía completa de deployment en producción
