# Campus Marketplace - Monitoring and Health Checks

## Health Check Endpoints

### Backend Health Checks

```bash
# API Status
curl https://your-domain.com/api/docs

# Database Connection
curl https://your-domain.com/api/health

# WebSocket Status
wscat -c wss://your-domain.com/ws/health-check
```

### Frontend Health Check

```bash
# Frontend Availability
curl https://your-domain.com/
```

## Docker Health Checks

The Dockerfiles include built-in health checks:

### Backend Health Check
- **Interval**: 30 seconds
- **Timeout**: 10 seconds
- **Start Period**: 5 seconds
- **Retries**: 3
- **Check Command**: `curl -f http://localhost:8000/docs || exit 1`

### Frontend Health Check
- **Interval**: 30 seconds
- **Timeout**: 10 seconds
- **Start Period**: 5 seconds
- **Retries**: 3
- **Check Command**: `wget --quiet --tries=1 --spider http://localhost:3000 || exit 1`

## Monitoring Commands

### Real-time Monitoring

```bash
# Watch all containers
watch docker ps

# Monitor resource usage
docker stats

# Monitor specific container
docker stats campus-marketplace-backend

# Live logs
docker compose logs -f

# Logs with grep filter
docker compose logs backend | grep ERROR
```

### Health Status Check

```bash
#!/bin/bash
# health_check.sh - Monitor application health

echo "=== Health Status Check ==="
echo "Time: $(date)"
echo ""

# Check containers
echo "Container Status:"
docker compose ps

echo ""
echo "Backend Health:"
docker exec campus-marketplace-backend curl -s http://localhost:8000/docs > /dev/null && echo "✓ Backend is responding" || echo "✗ Backend is not responding"

echo ""
echo "Frontend Health:"
docker exec campus-marketplace-frontend wget -q http://localhost:3000 -O /dev/null && echo "✓ Frontend is responding" || echo "✗ Frontend is not responding"

echo ""
echo "Resource Usage:"
docker stats --no-stream
```

## Automated Monitoring Script

### Setup Continuous Monitoring

```bash
#!/bin/bash
# monitor.sh - Continuous monitoring with alerts

LOG_FILE="/var/log/marketplace-monitor.log"
ALERT_EMAIL="admin@your-domain.com"
RESTART_THRESHOLD=3
RESTART_COUNT=0

while true; do
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    # Check backend
    if ! docker exec campus-marketplace-backend curl -f http://localhost:8000/docs > /dev/null 2>&1; then
        echo "[$timestamp] Backend health check failed" >> $LOG_FILE
        RESTART_COUNT=$((RESTART_COUNT + 1))
        
        if [ $RESTART_COUNT -ge $RESTART_THRESHOLD ]; then
            echo "[$timestamp] Restarting backend..." >> $LOG_FILE
            docker compose restart backend
            RESTART_COUNT=0
        fi
    else
        RESTART_COUNT=0
    fi
    
    # Check disk space
    disk_usage=$(df /app | awk 'NR==2 {print $5}' | sed 's/%//')
    if [ "$disk_usage" -gt 80 ]; then
        echo "[$timestamp] WARNING: Disk usage at ${disk_usage}%" >> $LOG_FILE
    fi
    
    # Check memory
    memory_usage=$(free | awk 'NR==2{print int($3/$2 * 100)}')
    if [ "$memory_usage" -gt 80 ]; then
        echo "[$timestamp] WARNING: Memory usage at ${memory_usage}%" >> $LOG_FILE
    fi
    
    sleep 300  # Check every 5 minutes
done
```

### Setup as Systemd Service

```bash
# Create service file
sudo cat > /etc/systemd/system/marketplace-monitor.service << EOF
[Unit]
Description=Campus Marketplace Monitor
After=docker.service
Requires=docker.service

[Service]
Type=simple
ExecStart=/usr/local/bin/monitor.sh
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# Enable and start
sudo chmod +x /usr/local/bin/monitor.sh
sudo systemctl daemon-reload
sudo systemctl enable marketplace-monitor
sudo systemctl start marketplace-monitor

# Check status
sudo systemctl status marketplace-monitor
```

## Log Management

### Configure Log Rotation

```bash
# Create logrotate config
sudo cat > /etc/logrotate.d/marketplace << EOF
/var/log/marketplace*.log {
    daily
    rotate 7
    compress
    delaycompress
    notifempty
    create 0640 root root
    postrotate
        docker compose restart > /dev/null 2>&1 || true
    endscript
}
EOF
```

### View Logs

```bash
# All logs
docker compose logs

# Specific service
docker compose logs backend
docker compose logs frontend

# Last N lines
docker compose logs --tail=50 backend

# Follow logs (tail -f)
docker compose logs -f backend

# Logs since specific time
docker compose logs --since 2024-01-01T00:00:00 backend

# With timestamps
docker compose logs -t backend

# Export logs to file
docker compose logs backend > /tmp/backend.log 2>&1
```

## Performance Monitoring

### CPU and Memory

```bash
#!/bin/bash
# resource_monitor.sh

echo "Resource Usage Monitor"
echo "======================"

while true; do
    clear
    echo "$(date '+%Y-%m-%d %H:%M:%S')"
    echo ""
    
    # CPU and Memory
    docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}"
    
    # Disk usage
    echo ""
    echo "Disk Usage:"
    df -h /app | tail -1
    
    # Database size
    echo ""
    echo "Database Size:"
    docker exec campus-marketplace-backend ls -lh /app/db.sqlite3 | awk '{print $5, $9}'
    
    # Media files size
    echo ""
    echo "Media Files Size:"
    docker exec campus-marketplace-backend du -sh /app/media | awk '{print $1}'
    
    echo ""
    sleep 5
done
```

## Alerting

### Email Alerts on Failure

```bash
#!/bin/bash
# alert.sh - Send email alerts

ALERT_EMAIL="admin@your-domain.com"
CONTAINER=$1
STATUS=$2

send_alert() {
    message="Subject: Campus Marketplace Alert - $CONTAINER $STATUS\n\n"
    message+="Timestamp: $(date)\n"
    message+="Container: $CONTAINER\n"
    message+="Status: $STATUS\n"
    message+="Server: $(hostname)\n\n"
    
    message+="Container Logs:\n"
    message+="$(docker compose logs --tail=20 $CONTAINER)\n\n"
    
    message+="Resource Usage:\n"
    message+="$(docker stats --no-stream $CONTAINER)\n"
    
    echo -e "$message" | mail -s "Campus Marketplace Alert" $ALERT_EMAIL
}

# Usage in monitoring script
send_alert "backend" "FAILED"
```

## Metrics Collection

### Export Metrics

```bash
#!/bin/bash
# metrics.sh - Collect metrics for analysis

METRICS_DIR="/var/log/marketplace/metrics"
mkdir -p $METRICS_DIR

timestamp=$(date '+%Y-%m-%d_%H:%M:%S')

# Container stats
docker stats --no-stream > $METRICS_DIR/stats_$timestamp.txt

# Disk usage
df -h > $METRICS_DIR/disk_$timestamp.txt

# Memory info
free -h > $METRICS_DIR/memory_$timestamp.txt

# Database stats
docker exec campus-marketplace-backend sqlite3 /app/db.sqlite3 \
    "SELECT name, COUNT(*) as count FROM sqlite_master WHERE type='table' GROUP BY name;" \
    > $METRICS_DIR/db_stats_$timestamp.txt

echo "Metrics collected at $timestamp"
```

### Schedule Metrics Collection

```bash
# Add to crontab
crontab -e

# Add line:
0 * * * * /usr/local/bin/metrics.sh
```

## Debugging

### Common Issues and Diagnostics

```bash
# Check connectivity between services
docker exec campus-marketplace-frontend ping backend

# Test API endpoint
docker exec campus-marketplace-frontend curl http://backend:8000/docs

# Check environment variables
docker exec campus-marketplace-backend env | grep DATABASE

# Check file permissions
docker exec campus-marketplace-backend ls -la /app

# Check database integrity
docker exec campus-marketplace-backend sqlite3 /app/db.sqlite3 ".tables"

# Database stats
docker exec campus-marketplace-backend sqlite3 /app/db.sqlite3 ".schema"
```

### Network Diagnostics

```bash
# Check network connectivity
docker network ls

# Inspect network
docker network inspect campus-network

# Check container network settings
docker inspect campus-marketplace-backend | grep -A 10 NetworkSettings

# Test DNS resolution
docker exec campus-marketplace-frontend nslookup backend
```

## Backup Verification

### Verify Backup Integrity

```bash
#!/bin/bash
# verify_backups.sh

BACKUP_DIR="/backups"

echo "Backup Verification Report"
echo "=========================="
echo "Date: $(date)"
echo ""

# List backups
echo "Recent Backups:"
ls -lh $BACKUP_DIR | tail -10

echo ""
echo "Database Backups Size:"
du -sh $BACKUP_DIR/db_*.sqlite3 2>/dev/null | tail -5

echo ""
echo "Media Backups Size:"
du -sh $BACKUP_DIR/media_*.tar.gz 2>/dev/null | tail -5

# Check oldest backup
oldest=$(find $BACKUP_DIR -type f -printf '%T@ %p\n' | sort -n | head -1 | cut -d' ' -f2-)
echo ""
echo "Oldest Backup: $oldest"
echo "Age: $(( ($(date +%s) - $(date -r "$oldest" +%s)) / 86400 )) days"
```

## Dashboard Setup (Optional)

### Using Portainer for Visual Monitoring

```bash
# Deploy Portainer
docker run -d \
  --name portainer \
  --restart always \
  -p 8080:8000 \
  -p 9443:9443 \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v portainer_data:/data \
  portainer/portainer-ce:latest

# Access at https://your-droplet-ip:9443
```

## Performance Tuning

### Optimize for Production

```bash
# Update docker-compose.yml resource limits:

services:
  backend:
    deploy:
      resources:
        limits:
          cpus: '1'
          memory: 512M
        reservations:
          cpus: '0.5'
          memory: 256M

  frontend:
    deploy:
      resources:
        limits:
          cpus: '0.5'
          memory: 256M
        reservations:
          cpus: '0.25'
          memory: 128M
```

## Monitoring Best Practices

1. **Regular Checks**: Monitor at least every 5 minutes
2. **Log Retention**: Keep logs for at least 30 days
3. **Backup Verification**: Test restores weekly
4. **Performance Baselines**: Know normal resource usage
5. **Alert Thresholds**: Set appropriate thresholds (80% CPU, 85% RAM)
6. **Incident Response**: Document and automate responses
7. **Documentation**: Keep logs of all incidents
8. **Capacity Planning**: Monitor trends for future needs

---

For more information, see `DEPLOYMENT_GUIDE.md` and `README_DOCKER.md`
