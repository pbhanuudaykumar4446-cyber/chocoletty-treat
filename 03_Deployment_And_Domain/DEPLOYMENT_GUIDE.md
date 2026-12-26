# Domain & 24/7 Cloud Deployment Guide

## Option 1: 24/7 Cloud Hosting on Render (Stays Online Even When PC & Antigravity Are Off)
1. Create a free account on **GitHub** (`github.com`) and create a new repository (e.g., `chocoletty-treat`).
2. Push this `chocoletty_treat` folder to that GitHub repository:
   ```powershell
   cd C:\Users\admin\.gemini\antigravity\scratch\chocoletty_treat
   git remote add origin https://github.com/<YOUR-USERNAME>/chocoletty-treat.git
   git branch -M main
   git push -u origin main
   ```
3. Create a free account on **Render** (`render.com`), click **New -> Blueprint** (or **New -> Web Service -> Docker** with Root Directory `web_server`).
4. Select your `chocoletty-treat` GitHub repo — `render.yaml` at the repo root is pre-configured (`plan: free`, `healthCheckPath: /health`, `rootDir: web_server`).
5. Optional Security: In Render **Environment**, set `ADMIN_USERNAME` and `ADMIN_PASSWORD` for your `/admin` login (never stored in Git).
6. Once deployed, Render gives you a permanent 24/7 URL like `https://chocoletty-treat.onrender.com/user` (and `/admin`).
   - *Tip for Render Free Tier*: Free services sleep after 15 minutes of inactivity and take ~30–50s to wake on the first visit. You can add a free monitor on UptimeRobot (`uptimerobot.com`) pinging `https://<your-app>.onrender.com/health` every 5 minutes so it stays warm, or upgrade to Render Starter (`$7/mo`) with a persistent `/app/data` disk.

## Option 2: Bind Your Custom Domain via Cloudflare Tunnel (PC Running)
1. Register a domain (e.g., `chocolettytreat.in` or `chocolettytreat.com`) and add it to `dash.cloudflare.com`.
2. Run in PowerShell inside `03_Deployment_And_Domain\` (or `web_server\`):
   ```powershell
   .\setup_domain_tunnel.ps1 -DomainName chocolettytreat.in
   ```

## Razorpay Live Payments Setup
1. Sign up on `dashboard.razorpay.com` and complete Merchant KYC (PAN + Bank Account + FSSAI/Business details).
2. First test with **Test Mode** keys (`rzp_test_...`), then switch to **Live Mode** (`rzp_live_...`) once KYC is approved.
3. Generate **Key ID & Key Secret** in Razorpay Dashboard → **Account & Settings → API Keys**.
4. In **Render Dashboard → chocoletty-treat → Environment**, add:
   - `RAZORPAY_KEY_ID` = your Key ID (`rzp_test_...` or `rzp_live_...`)
   - `RAZORPAY_KEY_SECRET` = your Key Secret (keep secret; never put in Git or frontend code)
   - `RAZORPAY_WEBHOOK_SECRET` = *(Optional)* Webhook secret if you configure webhook URL `https://chocoletty-treat.onrender.com/api/razorpay/webhook` for events `payment.captured` & `order.paid`
5. Save changes on Render (it restarts automatically). Check `/admin` → **Billing & Invoices** to confirm the gateway badge shows **TEST MODE ACTIVE** or **LIVE MODE ACTIVE**.
