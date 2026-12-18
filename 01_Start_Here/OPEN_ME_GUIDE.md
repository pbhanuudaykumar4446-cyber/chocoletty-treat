# Chocoletty Treat — Quick Start Guide

## Folder Order on Your PC
1. **`01_Start_Here/`** — Double-click `start_chocoletty.bat` anytime to start the server + public link (the latest public link is saved automatically in `CURRENT_LIVE_LINK.txt`).
   - **`Chocoletty_Treat_Offline.html`** — Standalone offline file (works anywhere on phone or PC with NO internet and NO server!).
   - **`enable_auto_start_on_login.bat`** — Double-click once if you want the server + live link to auto-start every time you log in to Windows.
2. **`02_Media_Assets/`** — Organized studio product images (`Studio_Product_Images/`) and a backup of your uploaded logo & videos (`Uploaded_Backup/`).
3. **`03_Deployment_And_Domain/`** — Cloud deployment (`Dockerfile`, `render.yaml`), `setup_domain_tunnel.ps1`, and `DEPLOYMENT_GUIDE.md` (use Render for 24/7 uptime even when your PC is turned off).
4. **`web_server/`** — Live backend (`ChocolettyServer.java`), web frontend (`public/index.html`, `public/sw.js`, `public/manifest.webmanifest`), `build_offline_bundle.ps1`, and persistent database/media (`data/`).
5. **`apps/`** — Flutter cross-platform source code for `user_app` and `admin_app`.
6. **`packages/chocoletty_core/`** — Shared Flutter models, state store, theme, and 3D/pipeline widgets.

## Current Live Links & Offline Access
- **Latest Public Link:** See `01_Start_Here\CURRENT_LIVE_LINK.txt` (currently `https://parameters-frequently-cells-loaded.trycloudflare.com/user` & `/admin`)
- **Offline App (PWA):** Open the live link once in Chrome/Edge/Safari and tap **📲 Offline App** (or *Add to Home Screen*) — after that, the link opens even offline!
- **Portable Offline File:** Send `01_Start_Here\Chocoletty_Treat_Offline.html` (or download from `/chocoletty-offline.html?download=1`) to any phone or PC to view all chocolates offline.
- **Local PC Links:** `http://localhost:8080/user` and `http://localhost:8080/admin`
