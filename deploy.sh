#!/bin/bash

##############################################################
# Campus Marketplace - DigitalOcean Deployment Script
# This script automates the deployment process
##############################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
DOMAIN="${1:-localhost}"
EMAIL="${2:-admin@example.com}"
ENVIRONMENT="${3:-production}"

echo -e "${GREEN}"
echo "╔════════════════════════════════════════════════════════╗"
echo "║   Campus Marketplace - DigitalOcean Deployment Script   ║"
echo "╚════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Check if running as root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        echo -e "${RED}This script must be run as root${NC}"
        exit 1
    fi
}

# Install Docker and Docker Compose
install_docker() {
    echo -e "${YELLOW}Installing Docker and Docker Compose...${NC}"
    
    if command -v docker &> /dev/null; then
        echo -e "${GREEN}Docker already installed${NC}"
    else
        curl -fsSL https://get.docker.com -o get-docker.sh
        sh get-docker.sh
        rm get-docker.sh
        echo -e "${GREEN}Docker installed successfully${NC}"
    fi
    
    if command -v docker-compose &> /dev/null || docker compose version &> /dev/null; then
        echo -e "${GREEN}Docker Compose already installed${NC}"
    else
        apt-get install -y docker-compose-plugin
        echo -e "${GREEN}Docker Compose installed successfully${NC}"
    fi
}

# Setup SSL certificates with Let's Encrypt
setup_ssl() {
    echo -e "${YELLOW}Setting up SSL certificate with Let's Encrypt...${NC}"
    
    # Install Certbot
    apt-get update
    apt-get install -y certbot python3-certbot-nginx
    
    # Create SSL directory
    mkdir -p /etc/nginx/ssl
    
    # Generate certificate
    certbot certonly --standalone \
        --non-interactive \
        --agree-tos \
        --email "$EMAIL" \
        -d "$DOMAIN"
    
    # Copy certificates
    cp /etc/letsencrypt/live/"$DOMAIN"/fullchain.pem /etc/nginx/ssl/cert.pem
    cp /etc/letsencrypt/live/"$DOMAIN"/privkey.pem /etc/nginx/ssl/key.pem
    
    echo -e "${GREEN}SSL certificate configured${NC}"
}

# Create environment file
create_env_file() {
    echo -e "${YELLOW}Creating environment configuration...${NC}"
    
    if [ -f .env ]; then
        echo -e "${YELLOW}.env file already exists, skipping...${NC}"
    else
        cat > .env << EOF
# Backend Configuration
DATABASE_URL=sqlite:///./db.sqlite3
SECRET_KEY=$(openssl rand -hex 32)
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=30

# Frontend Configuration
NEXT_PUBLIC_API_URL=https://$DOMAIN/api
NODE_ENV=$ENVIRONMENT

# Deployment
ENVIRONMENT=$ENVIRONMENT
DEBUG=False
DOMAIN=$DOMAIN
EMAIL=$EMAIL
ALLOWED_HOSTS=localhost,127.0.0.1,$DOMAIN

# CORS
CORS_ORIGINS=https://$DOMAIN
EOF
        echo -e "${GREEN}.env file created${NC}"
    fi
}

# Build and start containers
build_containers() {
    echo -e "${YELLOW}Building Docker images...${NC}"
    docker compose build --no-cache
    echo -e "${GREEN}Build completed${NC}"
}

# Start containers
start_containers() {
    echo -e "${YELLOW}Starting containers...${NC}"
    docker compose up -d
    
    # Wait for services to start
    sleep 10
    
    echo -e "${GREEN}Containers started${NC}"
}

# Check service health
check_health() {
    echo -e "${YELLOW}Checking service health...${NC}"
    
    # Check backend
    if curl -f http://localhost:8000/docs > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Backend API is running${NC}"
    else
        echo -e "${RED}✗ Backend API is not responding${NC}"
    fi
    
    # Check frontend
    if curl -f http://localhost:3000 > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Frontend is running${NC}"
    else
        echo -e "${RED}✗ Frontend is not responding${NC}"
    fi
}

# Configure Nginx
configure_nginx() {
    echo -e "${YELLOW}Configuring Nginx...${NC}"
    
    # Copy nginx config (assuming it's in the project)
    if [ -f nginx.conf ]; then
        cp nginx.conf /etc/nginx/nginx.conf
        
        # Replace domain placeholders
        sed -i "s/server_name _;/server_name $DOMAIN;/g" /etc/nginx/nginx.conf
        
        # Test configuration
        if nginx -t; then
            systemctl restart nginx
            echo -e "${GREEN}Nginx configured and restarted${NC}"
        else
            echo -e "${RED}Nginx configuration test failed${NC}"
            exit 1
        fi
    else
        echo -e "${YELLOW}nginx.conf not found, skipping...${NC}"
    fi
}

# Setup firewall
setup_firewall() {
    echo -e "${YELLOW}Configuring firewall...${NC}"
    
    if command -v ufw &> /dev/null; then
        ufw allow 22/tcp
        ufw allow 80/tcp
        ufw allow 443/tcp
        ufw --force enable
        echo -e "${GREEN}Firewall configured${NC}"
    else
        echo -e "${YELLOW}UFW not available, skipping...${NC}"
    fi
}

# Setup cron jobs for backups
setup_backups() {
    echo -e "${YELLOW}Setting up automatic backups...${NC}"
    
    mkdir -p /backups
    
    # Create backup script
    cat > /usr/local/bin/backup-marketplace.sh << 'EOF'
#!/bin/bash
BACKUP_DIR=/backups
DATE=$(date +%Y%m%d_%H%M%S)

# Backup database
docker exec campus-marketplace-backend cp /app/db.sqlite3 $BACKUP_DIR/db_$DATE.sqlite3

# Backup media
tar -czf $BACKUP_DIR/media_$DATE.tar.gz backend/media/ 2>/dev/null || true

# Cleanup old backups (keep only last 7 days)
find $BACKUP_DIR -type f -mtime +7 -delete

echo "Backup completed: $DATE"
EOF
    
    chmod +x /usr/local/bin/backup-marketplace.sh
    
    # Add to crontab (daily at 2 AM)
    (crontab -l 2>/dev/null | grep -v backup-marketplace.sh || true; echo "0 2 * * * /usr/local/bin/backup-marketplace.sh") | crontab -
    
    echo -e "${GREEN}Backup system configured${NC}"
}

# Setup log rotation
setup_logrotate() {
    echo -e "${YELLOW}Setting up log rotation...${NC}"
    
    cat > /etc/logrotate.d/marketplace << EOF
/var/log/marketplace/*.log {
    daily
    rotate 7
    compress
    delaycompress
    notifempty
    create 0640 root root
    sharedscripts
}
EOF
    
    echo -e "${GREEN}Log rotation configured${NC}"
}

# Display summary
display_summary() {
    echo ""
    echo -e "${GREEN}"
    echo "╔════════════════════════════════════════════════════════╗"
    echo "║            Deployment Completed Successfully!           ║"
    echo "╚════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    echo -e "${GREEN}✓ Services:${NC}"
    echo "  - Backend API: https://$DOMAIN/api"
    echo "  - Frontend: https://$DOMAIN"
    echo "  - Docs: https://$DOMAIN/api/docs"
    
    echo -e "${GREEN}✓ Useful Commands:${NC}"
    echo "  - View logs: docker compose logs -f"
    echo "  - View backend logs: docker compose logs -f backend"
    echo "  - View frontend logs: docker compose logs -f frontend"
    echo "  - Restart services: docker compose restart"
    echo "  - Stop services: docker compose down"
    
    echo -e "${GREEN}✓ Configuration:${NC}"
    echo "  - Environment: $ENVIRONMENT"
    echo "  - Domain: $DOMAIN"
    echo "  - Backups: /backups"
    echo "  - Config file: .env"
    
    echo -e "${YELLOW}Note:${NC} Please ensure your domain DNS is pointing to this server's IP address"
}

# Main execution
main() {
    check_root
    
    echo -e "${YELLOW}Configuration:${NC}"
    echo "  Domain: $DOMAIN"
    echo "  Email: $EMAIL"
    echo "  Environment: $ENVIRONMENT"
    echo ""
    
    # Update system
    apt-get update
    apt-get upgrade -y
    
    # Install dependencies
    install_docker
    setup_ssl
    create_env_file
    configure_nginx
    setup_firewall
    build_containers
    start_containers
    setup_backups
    setup_logrotate
    
    # Wait a bit more for services to fully start
    sleep 5
    
    check_health
    display_summary
}

# Run main function
main
