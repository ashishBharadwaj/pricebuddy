# PriceBuddy Deployment Guide for Ubuntu Server

## Overview
PriceBuddy - self-hosted price tracking with beautiful UI, JavaScript rendering, and multi-user support.

**Access Pattern:**
- **Direct:** `http://100.86.89.19:3000`
- **HTTPS:** `https://100.86.89.19:8444` (via Tailscale Serve)

---

## Port Allocation

| Service | Container Port | Direct HTTP | Tailscale Serve HTTPS |
|---------|----------------|-------------|----------------------|
| **Immich** | 2283 | `:2283` | `:8443` |
| **PriceBuddy** | 80 → 3000 | `:3000` | `:8444` 🆕 |

---

## Quick Deployment

### Step 1: Transfer Files to Server

**On your Mac:**
```bash
cd /Users/ashishbharadwajj/Documents/git-repos

# Transfer via Tailscale
rsync -avz --progress pricebuddy/ axsys@100.86.89.19:/home/axsys/pricebuddy/
```

### Step 2: SSH to Server

```bash
ssh axsys@100.86.89.19
```

### Step 3: Initial Setup

```bash
cd ~/pricebuddy

# Create .env from example
cp .env.example .env

# Generate Laravel app key
docker run --rm -v $(pwd):/app jez500/pricebuddy:latest php artisan key:generate --show

# Copy the output (starts with "base64:...")
# Edit .env and paste it into APP_KEY=
nano .env
```

### Step 4: Update Configuration

**Edit .env file:**
```bash
nano .env
```

**Required changes:**

1. **APP_KEY:** Paste the generated key from Step 3
   ```
   APP_KEY=base64:XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
   ```

2. **APP_URL:** Set your Tailscale IP
   ```
   APP_URL=http://100.86.89.19:3000
   ```

3. **Email settings** (for Gmail):
   ```
   MAIL_HOST=smtp.gmail.com
   MAIL_PORT=587
   MAIL_USERNAME=your-email@gmail.com
   MAIL_PASSWORD=your-gmail-app-password
   MAIL_FROM_ADDRESS=your-email@gmail.com
   ```

4. **Admin credentials** (change defaults!):
   ```
   APP_USER_EMAIL=your-email@example.com
   APP_USER_PASSWORD=your-secure-password
   ```

5. **Database password** (optional but recommended):
   ```
   DB_PASSWORD=choose-a-strong-password
   ```
   Also update in `docker-compose.yml`:
   ```yaml
   MYSQL_PASSWORD: choose-a-strong-password
   ```

**Save and exit:** `Ctrl+O`, `Enter`, `Ctrl+X`

### Step 5: Create Required Directories

```bash
mkdir -p storage database
```

### Step 6: Start Services

```bash
docker compose pull
docker compose up -d
```

### Step 7: Wait for Initialization

```bash
# Watch logs (wait for "Application ready")
docker compose logs -f app

# Press Ctrl+C when you see database migrations complete
```

**Expected in logs:**
```
Migration completed successfully
Application ready
```

### Step 8: Set Up Tailscale Serve (HTTPS)

```bash
# Enable HTTPS on port 8444
sudo tailscale serve --bg --https=8444 3000

# Verify
tailscale serve status
```

**Expected output:**
```
https://axsys:8443 proxy http://127.0.0.1:2283  (Immich)
https://axsys:8444 proxy http://127.0.0.1:3000  (PriceBuddy)
```

### Step 9: Access PriceBuddy

**Open browser (via Tailscale):**
```
https://100.86.89.19:8444
```

**Login with:**
- Email: The one you set in `APP_USER_EMAIL`
- Password: The one you set in `APP_USER_PASSWORD`

---

## First-Time Setup

### Change Admin Password

1. **Login** to PriceBuddy
2. **Click your profile** (top right)
3. **Change password** to something secure
4. **Update email** if needed

### Configure Notifications

**In PriceBuddy Settings:**

1. **Email Notifications:**
   - Already configured via `.env` file
   - Test by creating a watch and triggering notification

2. **Apprise (Alternative):**
   - Add Apprise URL in Settings
   - Format: `mailto://user:pass@smtp:587?to=recipient@email.com`

3. **Test Notification:**
   - Add a test product
   - Click "Test notification"
   - Check email inbox

---

## Adding Your First Product

### Step 1: Add a Store (if not exists)

**Navigate to:** Stores → Add New Store

**For Amazon India:**
- **Name:** Amazon India
- **URL:** `https://www.amazon.in`
- **Selectors:** (PriceBuddy may auto-detect, or use):
  - Price: `.a-price-whole`
  - Title: `#productTitle`

**For Flipkart:**
- **Name:** Flipkart
- **URL:** `https://www.flipkart.com`
- **Selectors:**
  - Price: `._30jeq3._16Jk6d`
  - Title: `.B_NuCI`
- **Enable JavaScript:** ✅ Yes (important!)

**For Myntra:**
- **Name:** Myntra
- **URL:** `https://www.myntra.com`
- **Selectors:**
  - Price: `.pdp-price strong`
  - Title: `.pdp-title`
- **Enable JavaScript:** ✅ Yes

### Step 2: Add a Product

**Navigate to:** Products → Add New

**Fill in:**
- **Product URL:** Full URL (e.g., `https://www.amazon.in/dp/B0XXXXX`)
- **Store:** Select from dropdown (Amazon India, Flipkart, etc.)
- **Title:** Auto-filled or manual
- **Target Price:** Price you want to buy at (get notified when reached)
- **Check Interval:** 6 hours recommended
- **Tags:** Optional (e.g., "Electronics", "Wishlist")

**Click "Save"**

### Step 3: Verify Scraping Works

**On the product page:**
- **Click "Check Now"** button
- **Wait a moment**
- **Price should appear** in the price history

**If price doesn't appear:**
- Check logs: `docker compose logs scraper`
- Verify JavaScript is enabled for the store
- Try the Visual Selector tool (if available)

---

## Features

### Price History Charts

**View price trends:**
- Navigate to product
- See graph of price changes over time
- Identify best time to buy

### Price Drop Notifications

**Auto-configured when:**
- Price drops below your target price
- Price drops by X% (configurable)
- Product comes back in stock

### Multi-User Support

**Add users:**
- Settings → Users → Add User
- Each user gets their own watchlist
- Share products across users (optional)

### Tags & Organization

**Organize products:**
- Create tags (e.g., "Electronics", "Clothing")
- Filter by tags
- Search across all products

---

## Maintenance

### View Logs

```bash
cd ~/pricebuddy

# All logs
docker compose logs -f

# Just app logs
docker compose logs -f app

# Just scraper logs
docker compose logs -f scraper
```

### Restart Services

```bash
docker compose restart

# Or restart specific service
docker compose restart app
docker compose restart scraper
```

### Update PriceBuddy

```bash
cd ~/pricebuddy

# Pull latest image
docker compose pull

# Restart with new image
docker compose up -d

# Check logs
docker compose logs -f
```

### Backup Database

```bash
cd ~/pricebuddy

# Backup database directory
tar -czf pricebuddy-backup-$(date +%Y%m%d).tar.gz database/ storage/

# Transfer to Mac via Tailscale
scp pricebuddy-backup-*.tar.gz your-mac-user@YOUR_MAC_IP:~/backups/
```

### Restore Database

```bash
cd ~/pricebuddy

# Stop services
docker compose down

# Restore from backup
tar -xzf pricebuddy-backup-YYYYMMDD.tar.gz

# Start services
docker compose up -d
```

---

## Troubleshooting

### Can't Login / Forgot Password

```bash
# Reset admin password
docker compose exec app php artisan user:reset-password admin@example.com

# Follow prompts to set new password
```

### Price Not Scraping

**Check scraper logs:**
```bash
docker compose logs scraper

# Look for errors like:
# - Timeout
# - Connection refused
# - Anti-bot detection
```

**Solutions:**
1. Enable JavaScript for the store
2. Increase scraper timeout in `.env`:
   ```
   SCRAPER_TIMEOUT=60
   ```
3. Add delays between requests
4. Check if site requires login (not supported)

### Email Not Sending

**Check app logs:**
```bash
docker compose logs app | grep -i mail
```

**Common fixes:**
1. Gmail: Use App Password, not regular password
2. Verify SMTP settings in `.env`
3. Check firewall allows outbound SMTP (port 587)
4. Test with different SMTP provider

### High Memory Usage

**Check resource usage:**
```bash
docker stats
```

**Reduce usage:**
1. Decrease scraping frequency (check interval)
2. Limit concurrent products being checked
3. Restart services: `docker compose restart`

### Database Errors

**Check database health:**
```bash
docker compose logs database
```

**Reset database (WARNING: Deletes all data):**
```bash
docker compose down
rm -rf database/
mkdir database
docker compose up -d
```

---

## Advanced Configuration

### Custom Scraper Settings

**Edit `.env`:**
```bash
# User agent (appears as regular browser)
SCRAPER_USER_AGENT="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"

# Timeout (seconds)
SCRAPER_TIMEOUT=30

# Enable JavaScript rendering globally
SCRAPER_JAVASCRIPT=true
```

### Scheduled Tasks

**PriceBuddy auto-checks prices based on:**
- Per-product check interval (set when adding product)
- Cron job runs every hour by default
- Products due for checking are processed

**Check cron status:**
```bash
docker compose exec app php artisan schedule:list
```

---

## Quick Reference

### Access URLs

| What | URL |
|------|-----|
| **PriceBuddy (HTTPS)** | `https://100.86.89.19:8444` |
| **PriceBuddy (Direct)** | `http://100.86.89.19:3000` |
| **Immich (HTTPS)** | `https://100.86.89.19:8443` |

### Default Credentials

- **Email:** Set in `.env` `APP_USER_EMAIL`
- **Password:** Set in `.env` `APP_USER_PASSWORD`
- **⚠️ Change these immediately after first login!**

### Common Commands

```bash
# Start
docker compose up -d

# Stop
docker compose down

# Restart
docker compose restart

# Logs
docker compose logs -f

# Update
docker compose pull && docker compose up -d

# Backup
tar -czf backup.tar.gz database/ storage/
```

---

## Support

- **PriceBuddy GitHub:** https://github.com/jez500/pricebuddy
- **Issues:** https://github.com/jez500/pricebuddy/issues
- **Filament Docs:** https://filamentphp.com/docs

---

**Deployment Date:** 2026-02-16
**Server:** Ubuntu Server via Tailscale
**Access:** Private network only (Tailscale)
