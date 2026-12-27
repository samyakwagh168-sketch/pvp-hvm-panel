
# 🚀 HMV Panel

**HMV Panel** is a modern VPS and server management panel built with Node.js and Express.

## ✨ Features

- Modern Neon Blue + Purple Theme
- User Registration & Login
- Secure Login System
- User Dashboard
- Admin Dashboard
- Server Creation Interface
- Start / Stop / Restart Controls
- JSON Database
- PM2 Process Management
- Easy One-Command Installation

## 📋 Requirements

- Debian / Ubuntu Linux
- Root or sudo access
- Internet connection
- Node.js 22 (installed automatically)

## ⚡ One-Command Installation

Run this command as root:
This is all in one cmd

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/samyakwagh168-sketch/pvp-hvm-panel/main/install.sh)
```

## 🌐 Panel Access

After installation, open:

```text
http://YOUR_SERVER_IP:8080
```

## 📁 Installation Directory

```text
/opt/hmv-panel/
```

## 📂 Folder Structure

```text
/opt/hmv-panel/
├── install.sh
├── start.sh
├── package.json
├── index.js
├── .env
├── data/
│   └── database.json
└── public/
    ├── index.html
    ├── style.css
    └── app.js
```

## ▶️ Start Panel

```bash
cd /opt/hmv-panel
bash start.sh
```

## 🔄 Restart Panel

```bash
pm2 restart hmv-panel
```

## 🛑 Stop Panel

```bash
pm2 stop hmv-panel
```

## 📊 Check Panel Status

```bash
pm2 status
```

## 🛠️ Technology Stack

- Node.js
- Express.js
- HTML5
- CSS3
- JavaScript
- PM2
- JSON Database

## ⚠️ Important Notes

- Currently supports Debian and Ubuntu.
- Admin credentials are generated during installation.
- Server start/stop/restart controls are currently simulated.
- Actual Docker container creation and VPS provisioning are not implemented.
- Additional security configuration is required before public production use.

## 👨‍💻 Developer

**HMV Panel**

Modern Server Management Panel.

---

⭐ If you like HMV Panel, give the repository a star!
