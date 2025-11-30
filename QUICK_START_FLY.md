# 🚀 Quick Start: Deploy to Fly.io

## Option 1: Automated Script (Recommended)

```bash
cd /Users/appleuser/Desktop/gari/gari
./deploy-to-fly.sh
```

The script will:
- ✅ Check if flyctl is installed
- ✅ Authenticate you with Fly.io
- ✅ Create PostgreSQL database
- ✅ Set up environment variables
- ✅ Deploy your app

## Option 2: Manual Deployment

### 1. Install Fly CLI

```bash
brew install flyctl
```

### 2. Login to Fly.io

```bash
flyctl auth login
```

### 3. Create PostgreSQL Database

```bash
flyctl postgres create --name gari-db --region iad
```

### 4. Deploy App

```bash
flyctl launch --no-deploy
flyctl postgres attach gari-db
flyctl secrets set JWT_SECRET=$(openssl rand -base64 32)
flyctl secrets set AUTO_MIGRATE=true
flyctl deploy
```

## After Deployment

Your app will be live at: **https://gari.fly.dev**

### Key Endpoints

- **Health Check**: `https://gari.fly.dev/health`
- **OpenAPI Docs**: `https://gari.fly.dev/openapi`
- **WebSocket Bids**: `wss://gari.fly.dev/ws/auctions/{id}?token={jwt}`

### Useful Commands

```bash
# View logs
flyctl logs

# Check status
flyctl status

# Open in browser
flyctl open

# SSH into app
flyctl ssh console

# Restart app
flyctl apps restart
```

## Configuration Files Created

- ✅ `fly.toml` - Fly.io configuration
- ✅ `.dockerignore` - Docker build optimization
- ✅ `deploy-to-fly.sh` - Automated deployment script
- ✅ `FLY_DEPLOYMENT_GUIDE.md` - Complete deployment guide

## Environment Variables Set

- `JWT_SECRET` - Random secure token
- `AUTO_MIGRATE` - Automatically run migrations
- `MIN_BID_INCREMENT` - Minimum bid increment ($100)
- `BID_RATE_LIMIT_MS` - Rate limit for bids (500ms)
- `DATABASE_URL` - Auto-set by Fly.io

## Scaling

```bash
# Add more instances
flyctl scale count 2

# Increase memory
flyctl scale memory 2048

# Add regions for global deployment
flyctl regions add lhr fra syd
```

## Cost Estimate

- **App VM** (1GB RAM): ~$10/month
- **PostgreSQL** (10GB): ~$5/month
- **Total**: ~$15/month

*Free tier available with limitations*

## Need Help?

- 📖 **Full Guide**: See `FLY_DEPLOYMENT_GUIDE.md`
- 🌐 **Fly.io Docs**: https://fly.io/docs/
- 💬 **Community**: https://community.fly.io/

---

**Ready to deploy?** Run `./deploy-to-fly.sh` now! 🚀








