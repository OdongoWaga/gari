# Fly.io Deployment Guide for Gari Vapor App

This guide will walk you through deploying your Vapor auction application to Fly.io.

## Prerequisites

- A Fly.io account (sign up at https://fly.io)
- flyctl CLI installed
- Your app already has a Dockerfile ✅

## Step 1: Install Fly CLI

### macOS
```bash
brew install flyctl
```

### Linux
```bash
curl -L https://fly.io/install.sh | sh
```

### Windows
```powershell
pwsh -Command "iwr https://fly.io/install.ps1 -useb | iex"
```

## Step 2: Authenticate with Fly.io

```bash
flyctl auth login
```

This will open your browser for authentication.

## Step 3: Create PostgreSQL Database

Your app needs a PostgreSQL database. Create one on Fly.io:

```bash
# Create a Postgres cluster
flyctl postgres create --name gari-db --region iad --initial-cluster-size 1 --vm-size shared-cpu-1x --volume-size 10

# Note the connection details that are displayed!
# You'll see something like:
# Username: postgres
# Password: <random-password>
# Hostname: gari-db.internal
# Proxy port: 5432
# Postgres port: 5433
# Connection string: postgres://postgres:<password>@gari-db.internal:5432
```

**Important**: Save the password shown - you'll need it!

## Step 4: Initialize Your App

From the `/Users/appleuser/Desktop/gari/gari` directory:

```bash
cd /Users/appleuser/Desktop/gari/gari

# Launch the app setup (use existing fly.toml)
flyctl launch --no-deploy

# When prompted:
# - Choose app name: gari (or your preferred name)
# - Choose region: iad (or your preferred region)
# - Would you like to set up a Postgresql database? NO (we already created one)
# - Would you like to set up an Upstash Redis database? NO
# - Create .dockerignore? YES (if not already created)
```

## Step 5: Attach Database to Your App

```bash
# Attach the database to your app
flyctl postgres attach gari-db --app gari
```

This will automatically set the `DATABASE_URL` secret for your app.

## Step 6: Set Environment Variables

Your app needs these environment variables:

```bash
# JWT Secret (generate a random secure string)
flyctl secrets set JWT_SECRET=$(openssl rand -base64 32) --app gari

# Enable auto-migration
flyctl secrets set AUTO_MIGRATE=true --app gari

# Optional: Seed dummy data for testing
flyctl secrets set SEED_DUMMY_DATA=false --app gari

# Optional: Bid configuration
flyctl secrets set MIN_BID_INCREMENT=100 --app gari
flyctl secrets set BID_RATE_LIMIT_MS=500 --app gari
```

## Step 7: Deploy Your App

```bash
flyctl deploy
```

This will:
1. Build your Docker image
2. Push it to Fly.io
3. Deploy it
4. Run migrations automatically (because AUTO_MIGRATE=true)

## Step 8: Check Deployment Status

```bash
# Check app status
flyctl status

# View logs
flyctl logs

# Open your app in browser
flyctl open

# Check health
flyctl checks list
```

## Step 9: Run Migrations (if needed)

If you need to run migrations manually:

```bash
# Run migrations
flyctl ssh console --app gari -C "./gari migrate --yes"

# Revert migrations (if needed)
flyctl ssh console --app gari -C "./gari migrate --revert --yes"

# Seed data
flyctl ssh console --app gari -C "SEED_DUMMY_DATA=true ./gari migrate --yes"
```

## Step 10: Access Your Database (Optional)

To access your database directly:

```bash
# Connect to Postgres
flyctl postgres connect --app gari-db

# Or create a proxy to connect from your local machine
flyctl proxy 5432:5432 --app gari-db
# Then connect using: postgresql://postgres:<password>@localhost:5432
```

## Your App URLs

After deployment, your app will be available at:

- **Main App**: `https://gari.fly.dev` (or your custom domain)
- **Health Check**: `https://gari.fly.dev/health`
- **OpenAPI**: `https://gari.fly.dev/openapi`
- **WebSocket Bids**: `wss://gari.fly.dev/ws/auctions/{auctionId}?token={jwt}`

## Scaling Your App

### Scale to Multiple Regions (High Availability)

```bash
# Add machines in other regions
flyctl scale count 2 --region iad --region sjc
```

### Scale VM Resources

```bash
# Increase memory
flyctl scale memory 2048

# Increase CPU
flyctl scale vm shared-cpu-2x
```

### Auto-scaling Configuration

Edit `fly.toml`:

```toml
[[http_service]]
  min_machines_running = 1  # Always keep 1 running
  auto_stop_machines = false  # Don't auto-stop
```

## Monitoring and Debugging

### View Logs

```bash
# Real-time logs
flyctl logs

# Filter by region
flyctl logs --region iad

# Search logs
flyctl logs | grep ERROR
```

### SSH into Machine

```bash
# List machines
flyctl machine list

# SSH into a machine
flyctl ssh console

# Run commands
flyctl ssh console -C "ls -la /app"
```

### Monitoring Dashboard

```bash
# Open monitoring dashboard
flyctl dashboard
```

## Custom Domain Setup

1. Add your domain in Fly.io dashboard or via CLI:

```bash
flyctl certs create yourdomain.com
flyctl certs create www.yourdomain.com
```

2. Add the DNS records shown in the output to your domain provider

3. Verify:

```bash
flyctl certs check yourdomain.com
```

## Environment-Specific Configuration

### Production Environment Variables

```bash
# Set production-specific vars
flyctl secrets set LOG_LEVEL=info --app gari
flyctl secrets set ENVIRONMENT=production --app gari
```

### Staging Environment

Create a separate app for staging:

```bash
# Create staging app
flyctl apps create gari-staging

# Deploy to staging
flyctl deploy --app gari-staging

# Set staging database
flyctl postgres attach gari-db-staging --app gari-staging
```

## Troubleshooting

### App Won't Start

```bash
# Check logs
flyctl logs

# Check app status
flyctl status

# Restart app
flyctl apps restart gari
```

### Database Connection Issues

```bash
# Verify DATABASE_URL is set
flyctl secrets list

# Check database status
flyctl status --app gari-db

# Test database connection
flyctl ssh console -C "psql \$DATABASE_URL -c 'SELECT 1'"
```

### Build Failures

```bash
# Build locally first to test
docker build -t gari .

# Deploy with verbose logging
flyctl deploy --verbose
```

### WebSocket Issues

Ensure your client connects to `wss://` (not `ws://`):
```javascript
const ws = new WebSocket('wss://gari.fly.dev/ws/auctions/...');
```

## Cost Optimization

Fly.io free tier includes:
- Up to 3 shared-cpu-1x VMs with 256MB RAM
- 3GB persistent volume storage
- 160GB outbound data transfer

For this app configuration:
- **App VM**: 1GB RAM, 1 CPU (~$10/month if always running)
- **PostgreSQL**: 1 instance, 10GB storage (~$5/month)
- **Auto-stop**: Saves money by stopping when idle (configured in fly.toml)

## GitHub Actions CI/CD (Optional)

Create `.github/workflows/fly-deploy.yml`:

```yaml
name: Deploy to Fly.io

on:
  push:
    branches: [main]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: superfly/flyctl-actions/setup-flyctl@master
      - run: flyctl deploy --remote-only
        env:
          FLY_API_TOKEN: ${{ secrets.FLY_API_TOKEN }}
```

Get your API token:
```bash
flyctl auth token
```

Add it to GitHub: Settings → Secrets → Actions → New secret (`FLY_API_TOKEN`)

## Backup and Recovery

### Database Backups

```bash
# Create manual backup
flyctl ssh console --app gari-db -C "pg_dump -Fc \$DATABASE_URL > /data/backup.dump"

# Restore from backup
flyctl ssh console --app gari-db -C "pg_restore -d \$DATABASE_URL /data/backup.dump"
```

### Volume Snapshots

```bash
# List volumes
flyctl volumes list --app gari-db

# Create snapshot
flyctl volumes snapshots create <volume-id>

# List snapshots
flyctl volumes snapshots list <volume-id>
```

## Next Steps

1. ✅ Deploy app: `flyctl deploy`
2. ✅ Test endpoints: `curl https://gari.fly.dev/health`
3. ✅ Monitor logs: `flyctl logs`
4. Set up custom domain (optional)
5. Configure CI/CD (optional)
6. Set up monitoring alerts
7. Configure backups

## Support

- **Fly.io Docs**: https://fly.io/docs/
- **Fly.io Community**: https://community.fly.io/
- **Vapor Docs**: https://docs.vapor.codes/

## Quick Reference Commands

```bash
# Deploy
flyctl deploy

# Check status
flyctl status

# View logs
flyctl logs

# SSH into app
flyctl ssh console

# Scale app
flyctl scale count 2

# Restart app
flyctl apps restart

# List secrets
flyctl secrets list

# Database console
flyctl postgres connect --app gari-db
```

---

**Your app is now ready to deploy to Fly.io! 🚀**

Run `flyctl deploy` to get started.








