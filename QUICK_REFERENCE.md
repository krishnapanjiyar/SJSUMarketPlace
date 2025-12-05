# Campus Marketplace - Quick Reference Guide

## 📦 What's Included

```
deployment-files/
├── Dockerfile.backend          # Backend container image (FastAPI)
├── Dockerfile.frontend         # Frontend container image (Next.js)
├── docker-compose.yml          # Orchestration & networking
├── nginx.conf                  # Reverse proxy configuration
├── .dockerignore               # Docker build optimization
├── .env.template               # Environment variables template
├── deploy.sh                   # Automated deployment script
├── README_DOCKER.md            # Docker deployment guide
├── DEPLOYMENT_GUIDE.md         # Detailed setup instructions
├── MONITORING.md               # Monitoring & health checks
└── QUICK_REFERENCE.md          # This file
```

## 🚀 Deployment in 30 Seconds

```bash
# 1. SSH to Droplet
ssh root@your_droplet_ip

# 2. Clone repo
git clone https://github.com/your-username/campus-marketplace.git
cd campus-marketplace

# 3. Run automated deployment
sudo bash deploy.sh your-domain.com admin@your-domain.com production

# Done! ✓ Access at https://your-domain.com
```

## 📋 Key Concepts

### Multi-Stage Builds
- **Builder Stage**: Installs dependencies, compiles
- **Runtime Stage**: Only includes what's needed
- **Benefits**: Smaller images, faster deployments, better security

### Docker Compose
- **backend**: FastAPI Python server (port 8000)
- **frontend**: Next.js React app (port 3000)  
- **nginx**: Reverse proxy with SSL (ports 80, 443)

### Network Architecture
```
Internet → Nginx (HTTPS) → Backend (8000) or Frontend (3000)
           ↓
        Database (SQLite)
```

## 🔧 Common Commands

### Start/Stop Services

```bash
# Start all services
docker compose up -d

# Stop all services
docker compose down

# Restart services
docker compose restart

# Rebuild and restart
docker compose up -d --build
```

### View Logs

```bash
# All logs
docker compose logs -f

# Backend only
docker compose logs -f backend

# Last 50 lines
docker compose logs --tail=50 backend

# Filter errors
docker compose logs backend | grep ERROR
```

### Execute Commands

```bash
# Enter backend container
docker exec -it campus-marketplace-backend bash

# Run Python command
docker exec campus-marketplace-backend python -c "print('hello')"

# Check environment
docker exec campus-marketplace-backend env
```

### Monitor Status

```bash
# List running containers
docker compose ps

# Check resource usage
docker stats

# Specific container stats
docker stats campus-marketplace-backend

# Container details
docker inspect campus-marketplace-backend
```

## 🔐 Security Checklist

- [ ] Change `SECRET_KEY` in `.env`
- [ ] Use strong database password
- [ ] Enable HTTPS/SSL
- [ ] Configure firewall (UFW)
- [ ] Setup SSH key authentication
- [ ] Restrict SSH access
- [ ] Setup automated backups
- [ ] Enable Docker registry scanning
- [ ] Regular security updates
- [ ] Monitor error logs

## 📊 System Requirements

| Component | Minimum | Recommended |
|-----------|---------|-------------|
| **Droplet Size** | 2GB RAM | 4GB RAM |
| **CPU** | 1 core | 2 cores |
| **Storage** | 30GB | 50GB |
| **Bandwidth** | 1TB/month | 3TB/month |

## 🌐 Environment Variables

### Critical Variables
```env
DATABASE_URL=sqlite:///./db.sqlite3
SECRET_KEY=your-secret-key-here
NEXT_PUBLIC_API_URL=https://your-domain.com/api
ENVIRONMENT=production
```

### Find all vars in
→ `.env.template`

## 🚨 Troubleshooting Quick Fixes

| Problem | Solution |
|---------|----------|
| **Container won't start** | `docker compose logs backend` |
| **Port already in use** | Change ports in `docker-compose.yml` |
| **SSL certificate error** | Run `sudo certbot renew` |
| **High memory usage** | Reduce workers in `Dockerfile.backend` |
| **Database locked** | Restart backend: `docker compose restart backend` |
| **Frontend blank page** | Check `NEXT_PUBLIC_API_URL` |
| **API connection refused** | Verify backend is running: `docker compose ps` |

## 📈 Performance Tuning

### For Larger Traffic

1. **Increase Workers**: Edit `Dockerfile.backend`
   ```dockerfile
   CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--workers", "8"]
   ```

2. **Upgrade Droplet**: $6/mo → $12/mo → $24/mo

3. **Add Caching**: Use Redis container

4. **Database Migration**: SQLite → PostgreSQL

## 🔄 Update Procedure

```bash
# 1. Pull latest code
git pull origin main

# 2. Rebuild images
docker compose build --no-cache

# 3. Restart services
docker compose up -d

# 4. Verify health
curl https://your-domain.com/api/docs
```

## 💾 Backup Commands

```bash
# Backup database
docker exec campus-marketplace-backend \
  cp /app/db.sqlite3 /backups/db.backup

# Backup media
tar -czf /backups/media.tar.gz backend/media/

# List backups
ls -lh /backups/

# Restore database
docker exec campus-marketplace-backend \
  cp /backups/db.backup /app/db.sqlite3
```

## 🆘 Emergency Contacts

- **DigitalOcean Support**: support@digitalocean.com
- **Application Issues**: Check GitHub Issues
- **Docker Issues**: Docker Community Forums
- **Documentation**: See `DEPLOYMENT_GUIDE.md`

## 📚 Documentation Map

| Document | Purpose |
|----------|---------|
| `README_DOCKER.md` | Docker setup & architecture |
| `DEPLOYMENT_GUIDE.md` | Step-by-step deployment |
| `MONITORING.md` | Health checks & alerts |
| `QUICK_REFERENCE.md` | This cheat sheet |

## 🎯 Post-Deployment Tasks

1. **Day 1**:
   - [ ] Verify all services running
   - [ ] Test login/registration
   - [ ] Test file uploads
   - [ ] Test chat functionality

2. **Week 1**:
   - [ ] Verify daily backups
   - [ ] Check logs for errors
   - [ ] Monitor resource usage
   - [ ] Document admin processes

3. **Monthly**:
   - [ ] Review security logs
   - [ ] Update dependencies
   - [ ] Test backup restore
   - [ ] Analyze performance

## 🔗 Useful URLs

- **API Docs**: `https://your-domain.com/api/docs`
- **API Redoc**: `https://your-domain.com/api/redoc`
- **Health Check**: `https://your-domain.com/api/health`
- **Frontend**: `https://your-domain.com`

## 📝 File Locations

```
/app/                          # Container app directory
  ├── db.sqlite3              # Database file
  ├── media/                  # Uploaded media files
  └── app/                    # Source code

/backups/                       # Backup directory
/var/log/                       # System logs
/etc/nginx/                     # Nginx configuration
/etc/letsencrypt/              # SSL certificates
```

## 🆔 Default Credentials

**Admin Account Creation** (run after deployment):
```bash
docker exec -it campus-marketplace-backend bash

# Create superuser or admin via API
python -m app.db.seed_data
```

## ✅ Pre-Launch Checklist

- [ ] Domain pointing to DigitalOcean IP
- [ ] SSL certificate installed
- [ ] Firewall configured
- [ ] Automatic backups enabled
- [ ] Admin account created
- [ ] Email configuration working
- [ ] Database initialized
- [ ] All API endpoints tested
- [ ] Frontend loads correctly
- [ ] Chat functionality works
- [ ] File uploads working
- [ ] Search working
- [ ] Admin panel accessible

## 🎓 Learning Resources

- Docker: https://www.docker.com/101-tutorial
- FastAPI: https://fastapi.tiangolo.com/tutorial/
- Next.js: https://nextjs.org/learn
- DigitalOcean: https://www.digitalocean.com/docs
- Nginx: https://nginx.org/en/docs/beginner_guide.html

## 💡 Pro Tips

1. **Keep secrets safe**: Never commit `.env` files
2. **Use named volumes**: Better for data persistence
3. **Monitor regularly**: Check logs daily in production
4. **Test updates**: Test in staging first
5. **Document changes**: Log all configuration changes
6. **Automate backups**: Never rely on manual backups
7. **Use tags**: Tag Docker images with versions
8. **Separate concerns**: Keep frontend & backend isolated

## 🚀 Next Steps

1. **Read**: `README_DOCKER.md` for overview
2. **Deploy**: Run `deploy.sh` or follow `DEPLOYMENT_GUIDE.md`
3. **Monitor**: Setup with `MONITORING.md`
4. **Maintain**: Follow this quick reference

---

**Last Updated**: 2024  
**Version**: 1.0  
**Questions?** See `DEPLOYMENT_GUIDE.md` or check documentation links above
