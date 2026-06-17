#!/bin/bash
# Kingdom FX Bot — Run this ONE command in Termux
# ─────────────────────────────────────────────────
# 1. Open Termux
# 2. Type: cd /storage/emulated/0/Download
# 3. Type: bash SETUP.sh
# 4. Open Chrome → http://localhost:8888
# 5. Chrome menu ⋮ → Add to Home Screen → Add

GREEN='\033[0;32m'; GOLD='\033[1;33m'; NC='\033[0m'; BOLD='\033[1m'
clear
echo -e "${GOLD}${BOLD}"
echo "╔══════════════════════════════════════════════╗"
echo "║   KINGDOM FX BOT — INSTALLING...            ║"
echo "║   Dr Strange Algo Trading                    ║"
echo "╚══════════════════════════════════════════════╝"
echo -e "${NC}"

# Allow storage access
termux-setup-storage 2>/dev/null; sleep 2

# Install Node.js
echo -e "${GOLD}Installing Node.js...${NC}"
pkg update -y -q 2>/dev/null
pkg install -y nodejs 2>/dev/null
echo -e "${GREEN}✅ Node.js: $(node -v)${NC}"

# Copy app file to persistent location
mkdir -p $HOME/KingdomFX
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cp "$SCRIPT_DIR/KingdomFX_Dashboard.html" $HOME/KingdomFX/index.html

# Create the server
cat > $HOME/KingdomFX/server.js << 'SERVEREOF'
const http = require('http');
const fs   = require('fs');
const path = require('path');
const app  = path.join(__dirname, 'index.html');

http.createServer((req, res) => {
  fs.readFile(app, (err, data) => {
    if (err) { res.writeHead(500); res.end('Error'); return; }
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    res.end(data);
  });
}).listen(8888, '0.0.0.0', () => {
  console.log('\n╔══════════════════════════════════════════╗');
  console.log('║  ✅ KINGDOM FX BOT IS RUNNING!           ║');
  console.log('╠══════════════════════════════════════════╣');
  console.log('║  Open Chrome on your phone:              ║');
  console.log('║  → http://localhost:8888                 ║');
  console.log('║                                          ║');
  console.log('║  ADD TO HOME SCREEN:                     ║');
  console.log('║  Chrome ⋮ menu → Add to Home Screen     ║');
  console.log('╚══════════════════════════════════════════╝\n');
});
SERVEREOF

# Create auto-start shortcut
cat > $HOME/.shortcuts/KingdomFX 2>/dev/null << 'SHORTEOF'
#!/bin/bash
node ~/KingdomFX/server.js
SHORTEOF
chmod +x $HOME/.shortcuts/KingdomFX 2>/dev/null || true

# Show success
echo ""
echo -e "${GREEN}${BOLD}"
echo "╔══════════════════════════════════════════════╗"
echo "║  ✅ DONE! Kingdom FX Bot installed           ║"
echo "╠══════════════════════════════════════════════╣"
echo "║                                              ║"
echo "║  OPEN CHROME NOW AND GO TO:                  ║"
echo "║                                              ║"
echo "║      http://localhost:8888                   ║"
echo "║                                              ║"
echo "║  Then: Chrome ⋮ → Add to Home Screen        ║"
echo "║  Name: Kingdom FX Bot → Add                  ║"
echo "║                                              ║"
echo "║  The bot icon will appear on your            ║"
echo "║  home screen like a real app!                ║"
echo "║                                              ║"
echo "║  NEXT TIME: just tap the icon                ║"
echo "║  (open Termux first in background)           ║"
echo "╚══════════════════════════════════════════════╝"
echo -e "${NC}"
echo ""
# Start server
node $HOME/KingdomFX/server.js
