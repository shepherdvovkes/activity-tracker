# Quick Start Guide

Get your Activity Tracker system up and running in minutes!

## Prerequisites

Before you begin, ensure you have:

- **macOS** (M1 or Intel)
- **Docker Desktop** installed and running
- **Python 3.8+** installed
- **Git** for cloning the repository

## Step 1: Clone and Setup

```bash
# Clone the repository
git clone <your-repo-url>
cd activity-tracker

# Run the automated setup
./scripts/setup.sh
```

The setup script will:
- ✅ Check system prerequisites
- ✅ Create environment configuration
- ✅ Set up encrypted volume
- ✅ Install Python dependencies
- ✅ Test system components

## Step 2: Start the System

```bash
# Start everything with one command
./scripts/start_system.sh
```

This will:
- 🔐 Mount the encrypted volume
- 🗄️ Start PostgreSQL database
- 📊 Launch the activity tracking agent
- ✅ Run health checks

## Step 3: Verify Everything is Working

```bash
# Check system status
./scripts/health_check.py

# View real-time logs
tail -f logs/agent.log

# Check database connectivity
docker exec -it activity_tracker_local_db psql -U activity_user -d activity_tracker
```

## Step 4: Monitor Your Activity

The system is now tracking:
- 📱 **Application usage** - Which apps you use and for how long
- ⌨️ **Keystrokes** - Typing activity (buffered and secure)
- 📋 **Clipboard** - Content you copy/paste (deduplicated)

## Step 5: Stop the System

```bash
# Gracefully stop everything
./scripts/stop_system.sh
```

This will:
- 🛑 Stop the tracking agent
- 🗄️ Stop the database
- 🔒 Unmount the encrypted volume

## Common Commands

### System Management
```bash
# Start system
./scripts/start_system.sh

# Stop system
./scripts/stop_system.sh

# Check status
./scripts/health_check.py

# View volume status
./scripts/volume_status.sh
```

### Database Access
```bash
# Connect to database
docker exec -it activity_tracker_local_db psql -U activity_user -d activity_tracker

# View recent activity
SELECT * FROM application_activity ORDER BY start_time DESC LIMIT 10;

# View keystroke summary
SELECT * FROM keystroke_summary ORDER BY activity_date DESC LIMIT 5;
```

### Logs and Debugging
```bash
# View agent logs
tail -f logs/agent.log

# View database logs
docker logs activity_tracker_local_db

# Check system resources
./scripts/health_check.py
```

## Security Features

🔐 **Encryption-at-rest**: All data is stored in an AES-256 encrypted volume
🔒 **Secure credentials**: Passwords stored in `.env` file (never committed)
🛡️ **Local-only**: Data stays on your machine unless you configure replication
📊 **Deduplication**: Clipboard content is hashed to avoid duplicates

## Troubleshooting

### System Won't Start
```bash
# Check prerequisites
./scripts/setup.sh

# Check logs
tail -f logs/agent.log

# Run health check
./scripts/health_check.py
```

### Database Issues
```bash
# Restart database
docker-compose restart local-db

# Check database logs
docker logs activity_tracker_local_db

# Reset database (⚠️ loses data)
docker-compose down
docker volume rm activity-tracker_postgres_data
./scripts/start_system.sh
```

### Volume Issues
```bash
# Check volume status
./scripts/volume_status.sh

# Remount volume
./scripts/mount_volume.sh

# Recreate volume (⚠️ loses data)
./scripts/create_encrypted_volume.sh
```

## Next Steps

Once you're comfortable with the basic setup:

1. **Configure VPN** for central server replication
2. **Set up central server** on Hetzner
3. **Configure logical replication** between workstations
4. **Add data visualization** tools
5. **Set up automated backups**

## Support

- 📖 **Full Documentation**: See `README.md`
- 🐛 **Issues**: Check logs in `logs/` directory
- 🔧 **Scripts**: All management scripts in `scripts/`
- 📊 **Health Monitoring**: Run `./scripts/health_check.py`

---

**Remember**: Keep your `.env` file secure and never commit it to version control!
