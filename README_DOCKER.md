# Campus Marketplace - Docker Deployment for DigitalOcean

This directory contains everything needed to deploy the Campus Marketplace application on DigitalOcean.

## 📁 Files Included

| File | Purpose |
|------|---------|
| `Dockerfile.backend` | Multi-stage Docker image for FastAPI backend |
| `Dockerfile.frontend` | Multi-stage Docker image for Next.js frontend |
| `docker-compose.yml` | Orchestration configuration for both services |
| `.dockerignore` | Excludes unnecessary files from Docker builds |
| `nginx.conf` | Production-grade reverse proxy configuration |
| `.env.template` | Environment variables template |
| `deploy.sh` | Automated deployment script |
| `DEPLOYMENT_GUIDE.md` | Detailed step-by-step deployment instructions |

## 🚀 Quick Start (5 minutes)

### Prerequisites
- A DigitalOcean Droplet (Ubuntu 24.04 LTS, 2GB+ RAM)
- SSH access to your Droplet
- A domain name (optional for SSL)

### Fast Deployment

1. **SSH into your Droplet:**
```bash
ssh root@your_droplet_ip
```

2. **Clone the repository:**
```bash
git clone https://github.com/your-username/campus-marketplace.git
cd campus-marketplace
```

3. **Run the automated deployment script:**
```bash
sudo bash deploy.sh your-domain.com admin@your-domain.com production
```

**That's it!** The script will:
- ✓ Install Docker and Docker Compose
- ✓ Set up SSL with Let's Encrypt
- ✓ Configure Nginx
- ✓ Build and start containers
- ✓ Setup automatic backups
- ✓ Configure firewall

Access your application at `https://your-domain.com`

## 🛠️ Manual Deployment

### Step 1: Prepare Your Droplet

```bash
# Update system
apt update && apt upgrade -y

# Install Docker
curl -fsSL https://get.docker.com | sh

# Install Docker Compose
apt install -y docker-compose-plugin

# Verify installation
docker --version
docker compose version
```

### Step 2: Clone and Configure

```bash
# Clone repository
git clone https://github.com/your-username/campus-marketplace.git
cd campus-marketplace

# Copy environment template
cp .env.template .env

# Edit .env with your settings
nano .env
```

**Important Environment Variables:**
```env
DATABASE_URL=sqlite:///./db.sqlite3
SECRET_KEY=generate-a-random-secure-key
NEXT_PUBLIC_API_URL=https://your-domain.com/api
ENVIRONMENT=production
```

### Step 3: Build and Start

```bash
# Build Docker images
docker compose build

# Start services
docker compose up -d

# Check status
docker compose ps

# View logs
docker compose logs -f
```

### Step 4: Configure Nginx (Optional)

```bash
# Copy Nginx config
sudo cp nginx.conf /etc/nginx/nginx.conf

# Replace your domain
sudo sed -i 's/your-domain.com/your-actual-domain.com/g' /etc/nginx/nginx.conf

# Test config
sudo nginx -t

# Restart Nginx
sudo systemctl restart nginx
```

### Step 5: Setup SSL (Let's Encrypt)

```bash
# Install Certbot
sudo apt install -y certbot python3-certbot-nginx

# Generate certificate
sudo certbot certonly --standalone -d your-domain.com

# Copy to Nginx
sudo mkdir -p /etc/nginx/ssl
sudo cp /etc/letsencrypt/live/your-domain.com/fullchain.pem /etc/nginx/ssl/cert.pem
sudo cp /etc/letsencrypt/live/your-domain.com/privkey.pem /etc/nginx/ssl/key.pem

# Restart Nginx
sudo systemctl restart nginx
```

## 📊 Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    User's Browser                        │
└────────────────────────┬────────────────────────────────┘
                         │ HTTPS
                         ▼
┌─────────────────────────────────────────────────────────┐
│                   Nginx (Reverse Proxy)                  │
│         (SSL Termination, Load Balancing)                │
└───────┬─────────────────────────────────────┬───────────┘
        │ HTTP                                 │ HTTP
        ▼                                       ▼
┌──────────────────┐              ┌──────────────────┐
│  Frontend (3000) │              │  Backend (8000)  │
│   Next.js React  │              │  FastAPI Python  │
├──────────────────┤              ├──────────────────┤
│  - Web UI        │◄─────API─────►│  - API Routes    │
│  - Client-side   │   /api/*      │  - WebSocket     │
│    logic         │   /ws/*       │  - Database ORM  │
│  - Routing       │               │  - Auth/JWT      │
└──────────────────┘               └────────┬─────────┘
                                            │
                                            ▼
                                    ┌──────────────────┐
                                    │  SQLite Database │
                                    │  db.sqlite3      │
                                    └──────────────────┘
                                    
                                    ┌──────────────────┐
                                    │  Media Files     │
                                    │  /backend/media  │
                                    └──────────────────┘
```

## 🔍 Monitoring and Maintenance

### Check Service Status

```bash
# View running containers
docker compose ps

# View real-time resource usage
docker stats

# View container logs
docker compose logs backend
docker compose logs frontend
```

### Common Commands

```bash
# Restart services
docker compose restart

# Restart specific service
docker compose restart backend

# Stop all services
docker compose down

# Rebuild images (after code changes)
docker compose up -d --build

# Execute command in container
docker exec -it campus-marketplace-backend bash

# View live logs with filtering
docker compose logs backend | grep ERROR
```

## 🔐 Security Best Practices

1. **Change Secret Key**: Generate a strong random key in `.env`
   ```bash
   python3 -c "import secrets; print(secrets.token_urlsafe(32))"
   ```

2. **Enable Firewall**:
   ```bash
   ufw allow 22/tcp
   ufw allow 80/tcp
   ufw allow 443/tcp
   ufw enable
   ```

3. **Regular Backups**:
   ```bash
   # Backup database
   docker exec campus-marketplace-backend cp /app/db.sqlite3 /backups/db.backup

   # Backup media
   tar -czf /backups/media.tar.gz backend/media/
   ```

4. **Keep Updated**:
   ```bash
   # Update Docker images
   docker compose pull
   docker compose up -d

   # Update system packages
   apt update && apt upgrade -y
   ```

5. **Monitor Logs**:
   ```bash
   # View error logs
   docker compose logs | grep ERROR

   # Check Nginx access logs
   docker logs campus-marketplace-nginx | grep "HTTP/1"
   ```

## 📈 Scaling Guide

### Single Droplet (Current Setup)
- **Cost**: $6-12/month
- **Best for**: Development, small teams
- **Users**: Up to 100 concurrent

### Upgrade Droplet
```bash
# Scale vertical: Resize droplet to 4GB RAM
# - Better performance for existing app
# - $18-24/month
```

### Multi-Droplet Setup (Future)
- Use DigitalOcean Load Balancer ($10/month)
- Multiple backend/frontend Droplets
- PostgreSQL Managed Database ($30/month)
- Redis Cache ($6/month)

## 🐛 Troubleshooting

### Backend won't start

```bash
# Check logs
docker compose logs backend

# Rebuild
docker compose build --no-cache backend

# Restart with clean state
docker compose down
docker compose up -d backend
```

### Frontend shows blank page

```bash
# Check logs
docker compose logs frontend

# Check API connectivity
docker exec -it campus-marketplace-frontend \
  curl http://backend:8000/docs

# Verify NEXT_PUBLIC_API_URL in .env
```

### Port already in use

```bash
# Find process using port
lsof -i :8000
lsof -i :3000

# Kill process if needed
kill -9 <PID>

# Or change ports in docker-compose.yml
```

### High CPU/Memory usage

```bash
# Check container resource usage
docker stats

# Reduce worker count in backend (Dockerfile.backend)
# Check for memory leaks in frontend

# Restart container
docker compose restart backend
```

### SSL certificate error

```bash
# Check certificate
sudo certbot certificates

# Renew certificate
sudo certbot renew --dry-run
sudo certbot renew

# Restart Nginx
sudo systemctl restart nginx
```

## 📚 Additional Resources

- **FastAPI Docs**: https://fastapi.tiangolo.com/
- **Next.js Docs**: https://nextjs.org/docs
- **Docker Docs**: https://docs.docker.com/
- **DigitalOcean Docs**: https://docs.digitalocean.com/
- **Nginx Docs**: https://nginx.org/en/docs/
- **SQLAlchemy Docs**: https://docs.sqlalchemy.org/

## 📧 Support

For issues specific to:
- **Application Logic**: Check the project repository
- **DigitalOcean Infrastructure**: Contact DigitalOcean Support
- **Docker/Containerization**: Check Docker documentation
- **Deployment Script**: Review `DEPLOYMENT_GUIDE.md`

## 📋 Deployment Checklist

Before going to production:

- [ ] Generate new SECRET_KEY
- [ ] Update NEXT_PUBLIC_API_URL
- [ ] Enable HTTPS/SSL
- [ ] Configure firewall
- [ ] Setup automated backups
- [ ] Review CORS settings
- [ ] Configure rate limiting
- [ ] Setup monitoring/alerts
- [ ] Document admin credentials
- [ ] Test all major features
- [ ] Setup log rotation
- [ ] Configure automatic updates

## 🎯 Next Steps

1. **First Deployment**:
   - Run `deploy.sh` for automated setup
   - Access the application
   - Create admin account
   - Test all features

2. **Post-Deployment**:
   - Monitor logs regularly
   - Setup backups
   - Configure monitoring
   - Document your setup

3. **Ongoing Maintenance**:
   - Keep systems updated
   - Monitor resource usage
   - Review security logs
   - Backup regularly

---

**Version**: 1.0  
**Last Updated**: 2024  
**Maintained By**: Campus Marketplace Team
