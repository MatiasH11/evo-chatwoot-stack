# Production Deployment Guide

Esta guía explica cómo deployar Evolution API y Chatwoot en un servidor cloud (VPS) con un solo comando.

## 📋 Requisitos del Servidor

### Servidor Recomendado
- **VPS con Ubuntu 22.04 LTS** (o superior)
- **Mínimo**: 2 CPU cores, 4GB RAM, 40GB disco
- **Recomendado**: 4 CPU cores, 8GB RAM, 80GB disco

### Proveedores Sugeridos
- [DigitalOcean](https://www.digitalocean.com/) - Droplet $24/mes
- [Hetzner](https://www.hetzner.com/) - CX31 €8.46/mes
- [AWS Lightsail](https://aws.amazon.com/lightsail/) - $20/mes
- [Vultr](https://www.vultr.com/) - $18/mes

## 🚀 Deployment Rápido (Sin Dominio)

### 1. Instalar Docker

Conectate a tu servidor por SSH y ejecuta:

```bash
# Actualizar sistema
sudo apt update && sudo apt upgrade -y

# Instalar Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Agregar usuario al grupo docker
sudo usermod -aG docker $USER

# Reiniciar sesión para aplicar cambios
exit
```

Vuelve a conectarte por SSH.

### 2. Clonar el Repositorio

```bash
cd ~
git clone <TU_REPOSITORIO_URL> mvp
cd mvp
```

### 3. Ejecutar Deployment

```bash
chmod +x deploy.sh
./deploy.sh
```

El script automáticamente:
- ✅ Detecta la IP pública del servidor
- ✅ Inicia todos los servicios en orden correcto
- ✅ Muestra las URLs de acceso

### 4. Acceder a los Servicios

Después del deployment, accede a:

- **Evolution API**: `http://TU_IP:8080`
- **Evolution Manager**: `http://TU_IP:8080/manager`
- **Chatwoot**: `http://TU_IP:3000`
- **Traefik Dashboard**: `http://TU_IP:8081/dashboard/`

## 🌐 Migración a Dominio (Opcional)

Cuando tengas un dominio disponible:

### 1. Configurar DNS

Crea los siguientes registros DNS:

| Tipo | Nombre | Valor |
|------|--------|-------|
| A | `evo.tudominio.com` | IP_DEL_SERVIDOR |
| A | `chatwoot.tudominio.com` | IP_DEL_SERVIDOR |

### 2. Ejecutar Script de Migración

```bash
chmod +x enable-domain.sh
./enable-domain.sh
```

El script te pedirá:
- Tu dominio (ej: `example.com`)
- Tu email para Let's Encrypt

### 3. Acceso con SSL

Después de la migración:
- **Evolution API**: `https://evo.tudominio.com`
- **Chatwoot**: `https://chatwoot.tudominio.com`

Los certificados SSL se renuevan automáticamente.

## 🔒 Seguridad Post-Deployment

### 1. Cambiar Password de Traefik

Edita `traefik/.env`:

```bash
cd ~/mvp/traefik
nano .env
```

Genera un nuevo hash de password:

```bash
# Instalar htpasswd
sudo apt install apache2-utils

# Generar hash (reemplaza 'tu_password' con tu password)
echo $(htpasswd -nb admin tu_password) | sed -e s/\\$/\\$\\$/g
```

Copia el hash generado y reemplaza `TRAEFIK_DASHBOARD_PASSWORD_HASH` en `.env`.

Reinicia Traefik:

```bash
docker compose restart
```

### 2. Configurar Firewall

```bash
# Instalar UFW
sudo apt install ufw

# Configurar reglas
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh
sudo ufw allow 80/tcp    # HTTP
sudo ufw allow 443/tcp   # HTTPS
sudo ufw allow 3000/tcp  # Chatwoot
sudo ufw allow 8080/tcp  # Evolution API
sudo ufw allow 8081/tcp  # Traefik Dashboard

# Activar firewall
sudo ufw enable
```

### 3. Cambiar Credenciales de Base de Datos

Edita `infrastructure/.env` y cambia las passwords de PostgreSQL y Redis.

## 📊 Comandos Útiles

### Ver Estado de Servicios

```bash
docker ps
```

### Ver Logs

```bash
# Todos los logs
docker compose logs -f

# Logs específicos (en cada directorio)
cd ~/mvp/infrastructure && docker compose logs -f postgres
cd ~/mvp/traefik && docker compose logs -f
cd ~/mvp/evolution && docker compose logs -f
cd ~/mvp/chatwoot && docker compose logs -f
```

### Reiniciar Servicios

```bash
# Reiniciar todo
cd ~/mvp
./deploy.sh

# Reiniciar servicio específico
cd ~/mvp/evolution
docker compose restart
```

### Actualizar Imágenes

```bash
cd ~/mvp/evolution
docker compose pull
docker compose up -d

cd ~/mvp/chatwoot
docker compose pull
docker compose up -d
```

### Detener Todo

```bash
cd ~/mvp/chatwoot && docker compose down
cd ~/mvp/evolution && docker compose down
cd ~/mvp/traefik && docker compose down
cd ~/mvp/infrastructure && docker compose down
```

## 🐛 Troubleshooting

### Error: "Cannot connect to Docker daemon"

```bash
sudo systemctl start docker
sudo systemctl enable docker
```

### Error: "Port already in use"

Verifica qué está usando el puerto:

```bash
sudo lsof -i :8080  # Reemplaza con el puerto problemático
```

### Chatwoot no inicia

Verifica los logs de inicialización:

```bash
docker logs chatwoot_init
```

### Evolution API no responde

Verifica que PostgreSQL esté funcionando:

```bash
docker exec shared_postgres pg_isready -U postgres_admin
```

### Certificados SSL no se generan

Verifica los logs de Traefik:

```bash
docker logs traefik
```

Asegúrate de que:
- DNS apunta correctamente al servidor
- Puertos 80 y 443 están abiertos en el firewall
- El dominio está propagado (puede tardar hasta 48h)

## 🔄 Backup y Restore

### Crear Backup

```bash
# Backup de PostgreSQL
docker exec shared_postgres pg_dumpall -U postgres_admin > backup_$(date +%Y%m%d).sql

# Backup de volúmenes
docker run --rm -v postgres_data:/data -v $(pwd):/backup ubuntu tar czf /backup/postgres_data.tar.gz /data
docker run --rm -v redis_data:/data -v $(pwd):/backup ubuntu tar czf /backup/redis_data.tar.gz /data
docker run --rm -v evolution_instances:/data -v $(pwd):/backup ubuntu tar czf /backup/evolution_instances.tar.gz /data
```

### Restaurar Backup

```bash
# Restaurar PostgreSQL
cat backup_20241216.sql | docker exec -i shared_postgres psql -U postgres_admin

# Restaurar volúmenes
docker run --rm -v postgres_data:/data -v $(pwd):/backup ubuntu tar xzf /backup/postgres_data.tar.gz -C /
```

## 📞 Soporte

Si encontrás problemas:
1. Revisa los logs con `docker compose logs -f`
2. Verifica el estado con `docker ps`
3. Consulta la documentación oficial:
   - [Evolution API](https://doc.evolution-api.com/)
   - [Chatwoot](https://www.chatwoot.com/docs)
   - [Traefik](https://doc.traefik.io/traefik/)
