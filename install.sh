
#!/usr/bin/env bash
# ======================================================
# HMV PANEL V1.0 - ALL IN ONE INSTALLER
# Neon Blue + Purple Theme
# ======================================================

set -Eeuo pipefail

APP_DIR="/opt/hmv-panel"
PORT="8080"
REPO="https://github.com/samyakwagh168-sketch/pvp-hvm-panel.git"
PM2_NAME="hmv-panel"

BLUE='\033[38;5;39m'
PURPLE='\033[38;5;141m'
CYAN='\033[38;5;51m'
GREEN='\033[38;5;82m'
RED='\033[38;5;196m'
NC='\033[0m'

info(){ echo -e "${CYAN}[INFO]${NC} $1"; }
ok(){ echo -e "${GREEN}[SUCCESS]${NC} $1"; }
fail(){ echo -e "${RED}[ERROR]${NC} $1"; }

banner(){
clear
echo -e "${BLUE}"
echo "  ██╗  ██╗███╗   ███╗██╗   ██╗"
echo "  ██║  ██║████╗ ████║██║   ██║"
echo "  ███████║██╔████╔██║██║   ██║"
echo "  ██╔══██║██║╚██╔╝██║██║   ██║"
echo "  ██║  ██║██║ ╚═╝ ██║╚██████╔╝"
echo "  ╚═╝  ╚═╝╚═╝     ╚═╝ ╚═════╝"
echo -e "${NC}"
echo -e "${PURPLE}       H M V   P A N E L${NC}"
echo -e "${CYAN}       INSTALLER V1.0${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo
}

root_check(){
if [[ "$EUID" -ne 0 ]]; then
fail "Run this installer as root."
exit 1
fi
}

install_requirements(){
if ! command -v apt-get >/dev/null 2>&1; then
fail "This installer currently supports Debian/Ubuntu."
exit 1
fi

apt-get update
apt-get install -y curl git ca-certificates build-essential

if ! command -v node >/dev/null 2>&1; then
curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
apt-get install -y nodejs
fi

npm install -g pm2
ok "System requirements installed."
}

create_project(){
mkdir -p "$APP_DIR/public" "$APP_DIR/data"
cd "$APP_DIR"

cat > package.json <<'EOF'
{
  "name": "hmv-panel",
  "version": "1.0.0",
  "private": true,
  "scripts": {
    "start": "node index.js"
  },
  "dependencies": {
    "bcryptjs": "^2.4.3",
    "dotenv": "^16.4.7",
    "express": "^4.21.2",
    "express-session": "^1.18.1",
    "helmet": "^8.0.0"
  }
}
EOF

cat > index.js <<'EOF'
require("dotenv").config();

const express = require("express");
const session = require("express-session");
const bcrypt = require("bcryptjs");
const helmet = require("helmet");
const fs = require("fs");
const path = require("path");

const app = express();
const PORT = Number(process.env.PORT || 8080);
const DB_FILE = path.join(__dirname, "data", "database.json");

if (!process.env.SESSION_SECRET) {
  console.error("SESSION_SECRET missing.");
  process.exit(1);
}

if (!fs.existsSync(DB_FILE)) {
  fs.writeFileSync(DB_FILE, JSON.stringify({
    users: [],
    servers: []
  }, null, 2));
}

function readDB() {
  return JSON.parse(fs.readFileSync(DB_FILE, "utf8"));
}

function writeDB(data) {
  const temp = DB_FILE + ".tmp";
  fs.writeFileSync(temp, JSON.stringify(data, null, 2));
  fs.renameSync(temp, DB_FILE);
}

async function seedAdmin() {
  const db = readDB();
  const username = process.env.ADMIN_USERNAME;
  const password = process.env.ADMIN_PASSWORD;

  if (!username || !password) {
    throw new Error("Admin credentials are missing.");
  }

  if (!db.users.some(u => u.username === username)) {
    db.users.push({
      id: 1,
      username,
      password: await bcrypt.hash(password, 12),
      role: "admin"
    });
    writeDB(db);
  }
}

app.disable("x-powered-by");
app.use(helmet({
  contentSecurityPolicy: {
    directives: {
      defaultSrc: ["'self'"],
      styleSrc: ["'self'", "'unsafe-inline'"],
      scriptSrc: ["'self'"],
      imgSrc: ["'self'", "data:"]
    }
  }
}));

app.use(express.json({limit:"20kb"}));
app.use(express.urlencoded({extended:false}));

app.use(session({
  name: "hmv.sid",
  secret: process.env.SESSION_SECRET,
  resave: false,
  saveUninitialized: false,
  cookie: {
    httpOnly: true,
    sameSite: "strict",
    secure: process.env.COOKIE_SECURE === "true",
    maxAge: 1000 * 60 * 60 * 4
  }
}));

function auth(req, res, next) {
  if (!req.session.user) {
    return res.status(401).json({error:"Please login."});
  }
  next();
}

function admin(req, res, next) {
  if (req.session.user?.role !== "admin") {
    return res.status(403).json({error:"Admin access required."});
  }
  next();
}

app.post("/api/login", async (req,res) => {
  const {username,password} = req.body || {};

  if (typeof username !== "string" ||
      typeof password !== "string" ||
      username.length > 40 || password.length > 200) {
    return res.status(400).json({error:"Invalid credentials."});
  }

  const db = readDB();
  const user = db.users.find(u => u.username === username);

  if (!user || !(await bcrypt.compare(password,user.password))) {
    return res.status(401).json({error:"Incorrect username or password."});
  }

  req.session.regenerate(err => {
    if (err) return res.status(500).json({error:"Session error."});
    req.session.user = {
      id:user.id,
      username:user.username,
      role:user.role
    };
    res.json({success:true,user:req.session.user});
  });
});

app.post("/api/register", async (req,res) => {
  const {username,password} = req.body || {};

  if (typeof username !== "string" ||
      !/^[a-zA-Z0-9_]{3,24}$/.test(username) ||
      typeof password !== "string" ||
      password.length < 12 || password.length > 100) {
    return res.status(400).json({
      error:"Use a 3-24 character username and password of at least 12 characters."
    });
  }

  const db = readDB();

  if (db.users.some(u => u.username === username)) {
    return res.status(409).json({error:"Username already exists."});
  }

  const user = {
    id: Date.now(),
    username,
    password: await bcrypt.hash(password,12),
    role:"user"
  };

  db.users.push(user);
  writeDB(db);

  res.json({success:true});
});

app.post("/api/logout", auth, (req,res) => {
  req.session.destroy(() => {
    res.clearCookie("hmv.sid");
    res.json({success:true});
  });
});

app.get("/api/me", auth, (req,res) => {
  res.json({user:req.session.user});
});

app.get("/api/servers", auth, (req,res) => {
  const db = readDB();
  const servers = db.servers.filter(s =>
    req.session.user.role === "admin" ||
    s.userId === req.session.user.id
  );
  res.json({servers});
});

app.post("/api/servers", auth, (req,res) => {
  const name = req.body?.name;

  if (typeof name !== "string" ||
      !/^[a-zA-Z0-9_-]{3,30}$/.test(name)) {
    return res.status(400).json({
      error:"Server name must be 3-30 letters, numbers, _ or -."
    });
  }

  const db = readDB();

  const server = {
    id:Date.now(),
    userId:req.session.user.id,
    name,
    status:"created",
    createdAt:new Date().toISOString()
  };

  db.servers.push(server);
  writeDB(db);

  res.json({success:true,server});
});

app.post("/api/servers/:id/:action", auth, (req,res) => {
  const actions = ["start","stop","restart"];
  const action = req.params.action;

  if (!actions.includes(action)) {
    return res.status(400).json({error:"Invalid action."});
  }

  const db = readDB();
  const server = db.servers.find(s =>
    String(s.id) === req.params.id &&
    (req.session.user.role === "admin" ||
     s.userId === req.session.user.id)
  );

  if (!server) {
    return res.status(404).json({error:"Server not found."});
  }

  // Demo status only. No real Docker container is started.
  server.status = action === "stop" ? "stopped" : "created";
  writeDB(db);

  res.json({success:true,server});
});

app.get("/api/admin", auth, admin, (req,res) => {
  const db = readDB();
  res.json({
    users:db.users.map(u => ({
      id:u.id,
      username:u.username,
      role:u.role
    })),
    serverCount:db.servers.length
  });
});

app.use(express.static(path.join(__dirname,"public")));

app.get("*",(req,res) => {
  res.sendFile(path.join(__dirname,"public","index.html"));
});

seedAdmin().then(() => {
  app.listen(PORT,"0.0.0.0",() => {
    console.log(`HMV Panel running on port ${PORT}`);
  });
}).catch(err => {
  console.error(err);
  process.exit(1);
});
EOF

cat > public/index.html <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>HMV Panel</title>
<link rel="stylesheet" href="/style.css">
</head>
<body>
<header>
  <div class="brand">HMV <span>PANEL</span></div>
  <div id="user"></div>
</header>

<main>
<section id="auth" class="card">
  <h1>Welcome to HMV Panel</h1>
  <p>Neon server management dashboard</p>
  <input id="username" placeholder="Username" autocomplete="username">
  <input id="password" type="password" placeholder="Password" autocomplete="current-password">
  <button onclick="login()">Login</button>
  <button class="secondary" onclick="register()">Register</button>
  <p id="message"></p>
</section>

<section id="dashboard" class="hidden">
  <h1>Dashboard</h1>
  <div class="grid">
    <div class="card"><small>Panel</small><h2>HMV Panel</h2></div>
    <div class="card"><small>Account</small><h2 id="role">User</h2></div>
    <div class="card"><small>Servers</small><h2 id="count">0</h2></div>
  </div>

  <div class="card">
    <h2>Create Server</h2>
    <input id="serverName" placeholder="Server name">
    <button onclick="createServer()">Create</button>
  </div>

  <div class="card">
    <h2>Your Servers</h2>
    <div id="servers"></div>
  </div>

  <div class="card hidden" id="adminCard">
    <h2>Admin Overview</h2>
    <div id="adminData"></div>
  </div>

  <button class="secondary" onclick="logout()">Logout</button>
</section>
</main>
<script src="/app.js"></script>
</body>
</html>
EOF

cat > public/style.css <<'EOF'
*{box-sizing:border-box}
body{
 margin:0;
 background:radial-gradient(ellipse at top,#17234b,#080c18 65%);
 color:#f5f7ff;
 font-family:Arial,sans-serif;
 min-height:100vh
}
header{
 display:flex;justify-content:space-between;align-items:center;
 padding:22px 7%;background:#10182bcc;
 border-bottom:1px solid #394a80
}
.brand{font-size:24px;font-weight:900;letter-spacing:3px}
.brand span{color:#a58bff}
main{max-width:1000px;margin:35px auto;padding:16px}
h1{color:#9d9bff}
.card{
 background:linear-gradient(145deg,#182342dd,#10172add);
 border:1px solid #4655a0;border-radius:17px;
 padding:24px;margin:17px 0;
 box-shadow:0 12px 35px #0005
}
input{
 width:100%;padding:14px;margin:9px 0;
 border-radius:9px;border:1px solid #4859a2;
 background:#090f20;color:white;font-size:15px
}
button{
 padding:12px 20px;margin:7px 5px 7px 0;
 border:0;border-radius:9px;
 background:linear-gradient(100deg,#426eff,#955cff);
 color:white;font-weight:bold;cursor:pointer
}
button.secondary{background:#303c5d}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(180px,1fr));gap:12px}
.server{
 padding:15px;margin:12px 0;background:#0b1226;
 border:1px solid #354477;border-radius:12px
}
small{color:#a9b6df}
.hidden{display:none!important}
#message{color:#ff9aaf}
</style>
EOF

cat > public/app.js <<'EOF'
const $ = id => document.getElementById(id);

async function api(url,method="GET",body) {
  const res = await fetch(url,{
    method,
    headers:{"Content-Type":"application/json"},
    credentials:"same-origin",
    body:body ? JSON.stringify(body) : undefined
  });

  const data = await res.json().catch(()=>({}));
  if(!res.ok) throw new Error(data.error || "Request failed");
  return data;
}

async function login(){
  try{
    await api("/api/login","POST",{
      username:$("username").value,
      password:$("password").value
    });
    await loadDashboard();
  }catch(e){$("message").textContent=e.message}
}

async function register(){
  try{
    await api("/api/register","POST",{
      username:$("username").value,
      password:$("password").value
    });
    $("message").textContent="Account created. Please login.";
  }catch(e){$("message").textContent=e.message}
}

async function logout(){
  await api("/api/logout","POST");
  $("dashboard").classList.add("hidden");
  $("auth").classList.remove("hidden");
  $("user").textContent="";
}

async function createServer(){
  try{
    await api("/api/servers","POST",{name:$("serverName").value});
    $("serverName").value="";
    await loadServers();
  }catch(e){alert(e.message)}
}

async function serverAction(id,action){
  try{
    await api(`/api/servers/${id}/${action}`,"POST");
    await loadServers();
  }catch(e){alert(e.message)}
}

async function loadServers(){
  const data=await api("/api/servers");
  $("count").textContent=data.servers.length;
  $("servers").innerHTML="";

  for(const server of data.servers){
    const div=document.createElement("div");
    div.className="server";

    const title=document.createElement("strong");
    title.textContent=server.name;

    const status=document.createElement("p");
    status.textContent="Status: "+server.status;

    div.append(title,status);

    for(const action of ["start","stop","restart"]){
      const btn=document.createElement("button");
      btn.textContent=action.toUpperCase();
      btn.onclick=()=>serverAction(server.id,action);
      div.append(btn);
    }

    $("servers").append(div);
  }
}

async function loadDashboard(){
  const data=await api("/api/me");
  $("auth").classList.add("hidden");
  $("dashboard").classList.remove("hidden");
  $("user").textContent=data.user.username;
  $("role").textContent=data.user.role;
  await loadServers();

  if(data.user.role==="admin"){
    $("adminCard").classList.remove("hidden");
    const admin=await api("/api/admin");
    $("adminData").textContent=
      `Registered users: ${admin.users.length} | Server records: ${admin.serverCount}`;
  }
}

(async()=>{
  try{await loadDashboard()}catch(e){}
})();
EOF

npm install

if [[ ! -f .env ]]; then
  ADMIN_PASSWORD="$(openssl rand -hex 12)"
  SESSION_SECRET="$(openssl rand -hex 32)"

  cat > .env <<EOF
PORT=$PORT
SESSION_SECRET=$SESSION_SECRET
ADMIN_USERNAME=admin
ADMIN_PASSWORD=$ADMIN_PASSWORD
EOF

  chmod 600 .env

  echo
  echo "===================================="
  echo "HMV PANEL ADMIN LOGIN"
  echo "Username: admin"
  echo "Password: $ADMIN_PASSWORD"
  echo "Save this password securely."
  echo "===================================="
fi

cat > "$APP_DIR/start.sh" <<'EOF'
#!/usr/bin/env bash
cd /opt/hmv-panel
pm2 start npm --name hmv-panel -- start
pm2 save
EOF

chmod +x "$APP_DIR/start.sh"

pm2 delete "$PM2_NAME" >/dev/null 2>&1 || true
pm2 start npm --name "$PM2_NAME" -- start
pm2 save

ok "HMV Panel installed successfully!"
echo "Panel URL: http://YOUR-VPS-IP:$PORT"
echo "Project: $APP_DIR"

banner
ok "INSTALLATION COMPLETE"
