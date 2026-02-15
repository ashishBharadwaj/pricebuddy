# PriceBuddy - Self-Hosted Price Tracker

Beautiful price tracking with multi-user support, JavaScript rendering, and price history charts.

## 🚀 Quick Start

**See:** [DEPLOYMENT-GUIDE.md](./DEPLOYMENT-GUIDE.md) for complete setup instructions.

---

## 📊 Port Allocation (No Conflicts!)

| Service | Container Port | Direct HTTP | Tailscale Serve HTTPS | Notes |
|---------|----------------|-------------|----------------------|-------|
| **EduXul** | 80, 443 | N/A (internal) | Cloudflare Tunnel | Public web app |
| **Immich** | 2283 | `:2283` | `:8443` | Private photo library |
| **PriceBuddy** | 80 → 3000 | `:3000` | `:8444` 🆕 | Private price tracking |

**✅ No port conflicts** - Each service uses unique ports
- EduXul: Uses 80/443 internally with Cloudflare tunnel
- Immich: 2283 (direct), 8443 (HTTPS)
- PriceBuddy: 3000 (direct), 8444 (HTTPS)

---

## 🔗 Access URLs

**From any Tailscale device:**

| Service | HTTPS (Recommended) | Direct HTTP |
|---------|-------------------|-------------|
| **PriceBuddy** | `https://[TAILSCALE_IP]:8444` | `http://[TAILSCALE_IP]:3000` |
| **Immich** | `https://[TAILSCALE_IP]:8443` | `http://[TAILSCALE_IP]:2283` |
| **EduXul** | Via Cloudflare domain | N/A |

---

## ✨ Features

- ✅ **Price tracking** for Amazon, Flipkart, Myntra, and custom stores
- ✅ **JavaScript rendering** via SeleniumBase (handles dynamic sites)
- ✅ **Price history charts** - visualize price trends over time
- ✅ **Email notifications** - get alerts on price drops
- ✅ **Multi-user support** - each user gets their own watchlist
- ✅ **Tags & organization** - organize products with custom tags
- ✅ **Beautiful Filament UI** - modern, responsive admin interface
- ✅ **Target price alerts** - notify when price hits your target
- ✅ **Multiple notification channels** - Email, Apprise, Pushover, Gotify

---

## 📦 What's Included

```
pricebuddy/
├── docker-compose.yml       # Main deployment config
├── .env.example            # Environment template
├── DEPLOYMENT-GUIDE.md     # Complete setup guide
├── setup.sh                # Automated setup script
└── README.md               # This file
```

---

## 🎯 Quick Deployment

### On Your Mac (Prepare Files)

```bash
cd /Users/ashishbharadwajj/Documents/git-repos

# Transfer to server
rsync -avz pricebuddy/ axsys@[TAILSCALE_IP]:/home/axsys/pricebuddy/
```

### On Ubuntu Server (Deploy)

```bash
cd ~/pricebuddy

# Run automated setup
chmod +x setup.sh
./setup.sh
```

**The script will:**
1. ✅ Check prerequisites (Docker, Tailscale)
2. ✅ Create `.env` file
3. ✅ Generate Laravel APP_KEY
4. ✅ Pull Docker images
5. ✅ Start services (app, database, scraper)
6. ✅ Set up HTTPS via Tailscale Serve (port 8444)
7. ✅ Provide access URLs

---

## 🔐 Default Credentials

**Set in `.env` file:**
- **Email:** `APP_USER_EMAIL` (default: `admin@example.com`)
- **Password:** `APP_USER_PASSWORD` (default: `admin`)

**⚠️ CHANGE THESE IMMEDIATELY after first login!**

---

## 📝 Configuration

**Email notifications (.env file):**
```bash
MAIL_HOST=smtp.gmail.com
MAIL_PORT=587
MAIL_USERNAME=your-email@gmail.com
MAIL_PASSWORD=your-gmail-app-password
MAIL_FROM_ADDRESS=your-email@gmail.com
```

**For Gmail:** Use App Password (not regular password)
- Get one here: https://myaccount.google.com/apppasswords

---

## 🛠️ Common Commands

```bash
cd ~/pricebuddy

# Start services
docker compose up -d

# Stop services
docker compose down

# View logs
docker compose logs -f

# Restart
docker compose restart

# Update to latest version
docker compose pull && docker compose up -d

# Backup database
tar -czf backup.tar.gz database/ storage/
```

---

## 🌐 Adding Stores & Products

### Step 1: Add Store

**Navigate to:** Stores → Add New

**Example: Flipkart**
- **Name:** Flipkart
- **URL:** `https://www.flipkart.com`
- **Price Selector:** `._30jeq3._16Jk6d`
- **Title Selector:** `.B_NuCI`
- **Enable JavaScript:** ✅ Yes

### Step 2: Add Product

**Navigate to:** Products → Add New

- **URL:** Full product URL
- **Store:** Select from dropdown
- **Target Price:** Desired price (get notified when reached)
- **Check Interval:** 6 hours (recommended)
- **Tags:** Optional (e.g., "Electronics")

### Step 3: Monitor

- View price history charts
- Get email notifications on price drops
- Track multiple products across stores

---

## 🔍 Supported Stores

| Store | JavaScript Required | Tested |
|-------|-------------------|--------|
| Amazon India | Recommended | ✅ |
| Flipkart | ✅ Required | ✅ |
| Myntra | ✅ Required | ✅ |
| AliExpress | ✅ Yes | ⚠️ Not tested |
| eBay | ✅ Yes | ⚠️ Not tested |
| **Custom stores** | Configurable | ✅ Supported |

---

## 📊 CSS Selectors Quick Reference

```css
/* Flipkart */
._30jeq3._16Jk6d          /* Price */
.B_NuCI                   /* Title */

/* Myntra */
.pdp-price strong         /* Price */
.pdp-title                /* Title */

/* Amazon India */
.a-price-whole            /* Price */
#productTitle             /* Title */
```

---

## 🐛 Troubleshooting

### Can't Login

```bash
# Reset admin password
docker compose exec app php artisan user:reset-password admin@example.com
```

### Price Not Scraping

1. Enable JavaScript for the store
2. Check scraper logs: `docker compose logs scraper`
3. Increase timeout in `.env`: `SCRAPER_TIMEOUT=60`

### Email Not Sending

1. Verify SMTP settings in `.env`
2. Gmail: Use App Password
3. Check logs: `docker compose logs app | grep -i mail`

---

## 📚 Resources

- **GitHub:** https://github.com/jez500/pricebuddy
- **Filament Docs:** https://filamentphp.com/docs
- **Laravel Docs:** https://laravel.com/docs

---

## ⚙️ Technical Details

**Stack:**
- Laravel 11.x (PHP framework)
- Filament 3.x (Admin panel)
- MySQL 8.2 (Database)
- SeleniumBase (JavaScript rendering)
- Docker & Docker Compose

**Services:**
- `app` - Main Laravel application
- `database` - MySQL database
- `scraper` - SeleniumBase scraper for JavaScript sites

---

## 🎉 Features Coming Soon

- [ ] Multi-currency support
- [ ] Webhook notifications
- [ ] Price prediction (ML-based)
- [ ] Mobile app
- [ ] API access

---

**Status:** Ready for deployment ✅
**Last Updated:** 2026-02-16
**Access:** Private network only (Tailscale)
