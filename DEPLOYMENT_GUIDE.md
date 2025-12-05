# Campus Marketplace - DigitalOcean Deployment Guide

## Prerequisites

- DigitalOcean account
- Docker and Docker Compose installed (or use DigitalOcean App Platform)
- Domain name (optional but recommended)
- SSL certificate (or use Let's Encrypt)

## Deployment Options

### Option 1: DigitalOcean Droplet with Docker

#### 1. Create a Droplet

1. Go to [DigitalOcean](https://www.digitalocean.com)
2. Create a new Droplet with:
   - **OS**: Ubuntu 24.04 LTS
   - **Size**: $6-12/month (2GB RAM minimum recommended)
   - **Region**: Choose closest to your users
   - **Authentication**: SSH Key (recommended)

#### 2. SSH into your Droplet

```bash
ssh root@your_droplet_ip
```

#### 3. Install Docker and Docker Compose

```bash
# Update package manager
apt update && apt upgrade -y

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# Install Docker Compose
apt install -y docker-compose-plugin

# Add current user to docker group
usermod -aG docker $USER
newgrp docker

# Verify installation
docker --version
docker compose version
```

#### 4. Clone and Deploy the Project

```bash
# Clone your repository
git clone https://github.com/your-username/campus-marketplace.git
cd campus-marketplace

# Create environment file
cat > .env << EOF
# Backend
DATABASE_URL=sqlite:///./db.sqlite3
SECRET_KEY=your-secret-key-here
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=30

# Frontend
NEXT_PUBLIC_API_URL=https://your-domain.com/api
NODE_ENV=production

# Deployment
ENVIRONMENT=production
EOF

# Build and start containers
docker compose up -d

# Check logs
docker compose logs -f backend
docker compose logs -f frontend
```

#### 5. Configure Nginx and SSL

```bash
# Copy nginx configuration
sudo cp nginx.conf /etc/nginx/nginx.conf

# Create SSL directory
sudo mkdir -p /etc/nginx/ssl

# Use Let's Encrypt for free SSL (install Certbot)
sudo apt install -y certbot python3-certbot-nginx

# Generate SSL certificate
sudo certbot certonly --standalone -d your-domain.com

# Copy certificates to nginx directory
sudo cp /etc/letsencrypt/live/your-domain.com/fullchain.pem /etc/nginx/ssl/cert.pem
sudo cp /etc/letsencrypt/live/your-domain.com/privkey.pem /etc/nginx/ssl/key.pem

# Update nginx.conf with your domain
sudo sed -i 's/server_name _;/server_name your-domain.com;/g' /etc/nginx/nginx.conf

# Test nginx configuration
sudo nginx -t

# Restart nginx
sudo systemctl restart nginx
```

### Option 2: DigitalOcean App Platform (Recommended for Beginners)

#### 1. Prepare Your Repository

Ensure your repository has:
- `Dockerfile.backend` in root
- `Dockerfile.frontend` in root
- `docker-compose.yml` in root
- `.dockerignore` in root

#### 2. Connect GitHub to DigitalOcean

1. Go to App Platform in DigitalOcean
2. Click "Create App"
3. Connect your GitHub repository
4. Authorize DigitalOcean to access your repository

#### 3. Configure Your App

1. **Backend Service**:
   - Source: Repository
   - Dockerfile Path: `Dockerfile.backend`
   - Port: 8000
   - HTTP Routes: `/api`, `/ws`
   - Environment Variables:
     ```
     DATABASE_URL=sqlite:///./db.sqlite3
     PYTHONUNBUFFERED=1
     ENVIRONMENT=production
     ```

2. **Frontend Service**:
   - Source: Repository
   - Dockerfile Path: `Dockerfile.frontend`
   - Port: 3000
   - HTTP Routes: `/`
   - Environment Variables:
     ```
     NEXT_PUBLIC_API_URL=https://your-app.ondigitalocean.app/api
     NODE_ENV=production
     ```

3. **Add Domain**:
   - Point your domain to the App Platform
   - Enable automatic SSL with Let's Encrypt

#### 4. Deploy

1. Review configuration
2. Click "Create App"
3. Monitor deployment progress in the console

## Post-Deployment Configuration

### 1. Database Initialization

Connect to your backend container and initialize the database:

```bash
# For Droplet deployment
docker exec -it campus-marketplace-backend python -m app.db.session

# Or run seed data
docker exec -it campus-marketplace-backend python -m app.db.seed_data
```

### 2. Health Checks

Verify your services are running:

```bash
# Check backend API
curl https://your-domain.com/api/docs

# Check frontend
curl https://your-domain.com/

# Check WebSocket endpoint
wscat -c wss://your-domain.com/ws/test-room
```

### 3. Backup Strategy

#### For SQLite:

```bash
# Create backup directory
mkdir -p /backups

# Backup database (manually or via cron)
docker exec campus-marketplace-backend cp /app/db.sqlite3 /backups/db.sqlite3.$(date +%Y%m%d)

# Add to crontab (run daily)
0 2 * * * docker exec campus-marketplace-backend cp /app/db.sqlite3 /backups/db.sqlite3.$(date +\%Y\%m\%d)
```

#### For Media Files:

```bash
# Backup media directory
tar -czf /backups/media.$(date +%Y%m%d).tar.gz backend/media/

# Add to crontab (run daily)
0 2 * * * tar -czf /backups/media.$(date +\%Y\%m\%d).tar.gz backend/media/
```

### 4. Monitoring and Logs

```bash
# View logs
docker compose logs -f

# View specific service logs
docker compose logs -f backend
docker compose logs -f frontend

# Monitor resource usage
docker stats
```

## Environment Variables

Create a `.env` file with:

```bash
# Backend Configuration
DATABASE_URL=sqlite:///./db.sqlite3
SECRET_KEY=your-super-secret-key-change-this
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=30

# Frontend Configuration
NEXT_PUBLIC_API_URL=https://your-domain.com/api

# Deployment
ENVIRONMENT=production
DEBUG=False
```

## Scaling Considerations

### Upgrade Requirements

| Metric | Minimum | Recommended | High Traffic |
|--------|---------|-------------|--------------|
| RAM | 2GB | 4GB | 8GB+ |
| CPU | 1 core | 2 cores | 4+ cores |
| Storage | 30GB | 50GB | 100GB+ |
| Bandwidth | 1TB/mo | 3TB/mo | Unlimited |

### Database Migration

To migrate from SQLite to PostgreSQL:

1. Install PostgreSQL on DigitalOcean
2. Update `DATABASE_URL` in `.env`
3. Run migrations with SQLAlchemy
4. Export SQLite data and import to PostgreSQL

### Load Balancing

For multiple instances, use DigitalOcean's Load Balancer:

1. Create multiple Droplets with the same configuration
2. Add them to a Load Balancer
3. Configure health checks pointing to `/api/docs`

## Troubleshooting

### Container won't start

```bash
# Check logs
docker compose logs backend

# Rebuild images
docker compose up -d --build

# Check network connectivity
docker exec -it campus-marketplace-backend ping frontend
```

### Port conflicts

```bash
# List port bindings
docker ps --format "table {{.Names}}\t{{.Ports}}"

# Change ports in docker-compose.yml if needed
```

### Database errors

```bash
# Reset database
docker exec campus-marketplace-backend rm /app/db.sqlite3
docker compose restart backend

# Check database permissions
docker exec campus-marketplace-backend ls -la /app/
```

### SSL certificate issues

```bash
# Renew Let's Encrypt certificate
sudo certbot renew --dry-run

# Update certificate in docker-compose
docker compose restart nginx
```

## Security Best Practices

1. **Change SECRET_KEY**: Use a strong, random value
2. **Enable HTTPS**: Always use SSL certificates
3. **Firewall Rules**: Restrict SSH to known IPs
4. **Regular Updates**: Update packages and dependencies
5. **Backups**: Implement automated backup strategy
6. **Monitor Logs**: Regularly check application and system logs
7. **Rate Limiting**: Configure in nginx.conf
8. **CORS**: Update CORS settings in FastAPI based on your domain

## Maintenance

### Weekly Tasks

- Monitor disk space: `df -h`
- Check error logs: `docker compose logs --tail 100`
- Verify backups are created

### Monthly Tasks

- Update Docker images: `docker compose pull && docker compose up -d`
- Review and update dependencies
- Check SSL certificate expiration: `sudo certbot certificates`
- Analyze application metrics

## Support and Resources

- [DigitalOcean Documentation](https://docs.digitalocean.com)
- [Docker Documentation](https://docs.docker.com)
- [FastAPI Documentation](https://fastapi.tiangolo.com)
- [Next.js Documentation](https://nextjs.org/docs)
- [Nginx Documentation](https://nginx.org/en/docs)

## Getting Help

If you encounter issues:

1. Check logs: `docker compose logs`
2. Verify connectivity: `docker exec -it service-name bash`
3. Review DigitalOcean status page
4. Check community forums and documentation
5. Contact DigitalOcean support for infrastructure issues
