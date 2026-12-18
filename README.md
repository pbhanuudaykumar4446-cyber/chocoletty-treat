# Chocoletty Treat (`chocoletty_treat`)

Complete Chocolate Making, Foil Sealing, 3D Showcase & E-Commerce Platform (**Customer App + Admin Panel + Live Web Server + Flutter Apps**).

## Organized Folder Structure

```text
chocoletty_treat/
├── 01_Start_Here/                 # 1-click launcher (start_chocoletty.bat) & quick guide
├── 02_Media_Assets/               # Studio chocolate photos & uploaded logo/video backups
├── 03_Deployment_And_Domain/      # Dockerfile, render.yaml, domain tunnel script & guide
├── web_server/                    # Live Java HTTP server, frontend UI, assets & data/
│   ├── ChocolettyServer.java
│   ├── public/index.html          # Flipkart-Luxe User Store + Secured Admin Dashboard
│   ├── assets/                    # Studio chocolate images
│   └── data/                      # state.json, admin_accounts.jsonl, uploads/
├── packages/
│   └── chocoletty_core/           # Shared Flutter models, store, theme & 3D widgets
└── apps/
    ├── user_app/                  # Flutter Customer Mobile & Web App
    └── admin_app/                 # Flutter Admin & Chocolatier App
```

## Quick Launch (Web + Mobile)
- Double-click `01_Start_Here\start_chocoletty.bat` to launch the server (`http://localhost:8080/user` & `/admin`) and Cloudflare public tunnel.

## Flutter Apps Setup (Once Flutter SDK Is Installed)
```powershell
cd packages\chocoletty_core; flutter pub get
cd ..\..\apps\user_app; flutter pub get; flutter run -d chrome
cd ..\admin_app; flutter pub get; flutter run -d chrome
```
