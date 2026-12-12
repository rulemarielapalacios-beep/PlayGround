#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_DIR="$PROJECT_DIR/dist"
PORT="${PORT:-3000}"
cd "$PROJECT_DIR"

if [[ ! "$PORT" =~ ^[0-9]+$ ]] || (( PORT < 1 || PORT > 65535 )); then
  echo "PORT must be a valid TCP port, got: $PORT" >&2
  exit 1
fi

/usr/bin/time -p mkdir -p "$OUTPUT_DIR"

if [[ -f "$PROJECT_DIR/package.json" ]]; then
  if [[ -f "$PROJECT_DIR/package-lock.json" ]]; then
    /usr/bin/time -p npm ci --no-audit --no-fund
  else
    /usr/bin/time -p npm install --no-audit --no-fund
  fi
  /usr/bin/time -p npm run build
  [[ -f "$OUTPUT_DIR/index.html" ]] || { echo "Build did not produce $OUTPUT_DIR/index.html" >&2; exit 1; }
elif [[ -f "$PROJECT_DIR/index.html" ]]; then
  /usr/bin/time -p cp "$PROJECT_DIR/index.html" "$OUTPUT_DIR/index.html"
elif [[ ! -f "$OUTPUT_DIR/index.html" ]]; then
  # Keep a clean checkout runnable while there is no separate app source yet.
  /usr/bin/time -p tee "$OUTPUT_DIR/index.html" >/dev/null <<'HTML'
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<meta name="theme-color" content="#090d17"><title>Hollow Vale — A little knight's journey</title>
<style>
:root{color-scheme:dark;font-family:Georgia,"Times New Roman",serif;background:#080b13;color:#e5e6e9}*{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;background:radial-gradient(ellipse at 50% 12%,#20273b 0,#111725 34%,#080b13 76%);overflow:hidden}.frame{width:min(100vw,1100px);padding:clamp(10px,2.4vw,25px)}header{display:flex;justify-content:space-between;align-items:center;margin:0 2px 10px;color:#aab5cb;font:12px/1.4 system-ui,sans-serif;letter-spacing:.18em;text-transform:uppercase}.brand{color:#d8e2f5}.brand b{color:#83c9d0;font-weight:600}.stage{position:relative;border:1px solid #596782;border-radius:4px;overflow:hidden;box-shadow:0 20px 70px #000b,0 0 35px #6c91bd19;background:#10182a}canvas{display:block;width:100%;height:auto;aspect-ratio:16/9;touch-action:none}.hud{position:absolute;inset:0;pointer-events:none;padding:17px 19px;display:flex;justify-content:space-between;align-items:flex-start;font:12px system-ui,sans-serif;color:#dce7f3;text-shadow:0 2px 4px #000}.hearts{letter-spacing:.25em;color:#d6f1f0;font-size:20px;line-height:1}.hint{position:absolute;left:50%;bottom:18px;transform:translateX(-50%);white-space:nowrap;color:#c5d5e0;font:11px system-ui,sans-serif;opacity:.8}.title{position:absolute;inset:0;display:grid;place-content:center;text-align:center;background:#0b1018ed;padding:20px}.title h1{font-size:clamp(30px,7vw,62px);letter-spacing:.08em;font-weight:400;margin:0 0 3px;color:#edf5f6;text-shadow:0 0 22px #b6e4ee75}.title p{margin:8px 0;color:#b9c9d5;font:13px system-ui,sans-serif;letter-spacing:.06em}.title button{margin:17px auto 0;border:1px solid #b5dce1;background:#1a2934;color:#e8f5f4;padding:12px 25px;border-radius:2px;letter-spacing:.16em;cursor:pointer;font:12px system-ui,sans-serif}.title button:hover{background:#294550}.title .sub{font-size:11px;color:#9caabb}.touch{display:none;position:absolute;inset:auto 12px 12px;justify-content:space-between;pointer-events:none}.title:not([style*="display: none"])~.touch{display:none}.touchgroup{display:flex;gap:8px}.touch button{width:53px;height:53px;border-radius:50%;border:1px solid #d5e7ee70;background:#182636b8;color:#edf8fb;font-size:19px;touch-action:none;pointer-events:auto}.touch .attack{width:62px;background:#355460aa}@media(max-width:700px){body{align-items:center}.frame{padding:9px}.stage{border-radius:3px}.hud{padding:9px 11px}.touch{display:flex}.hint{bottom:76px;font-size:10px}header{font-size:10px;margin-bottom:7px}.title p{font-size:12px}}
</style>
</head>
<body><main class="frame"><header><span class="brand">✧ <b>HOLLOW VALE</b> / THE QUIET BELOW</span><span id="counter">WANDERER'S JOURNEY</span></header><section class="stage"><canvas id="game" width="960" height="540" aria-label="Playable cave platform game"></canvas><div class="hud"><span class="hearts" id="hearts">♥ ♥ ♥</span><span>GLIMMER <b id="score">0</b></span></div><div class="hint" id="hint">← → MOVE &nbsp;·&nbsp; SPACE / ↑ JUMP &nbsp;·&nbsp; Z / X STRIKE</div><div class="title" id="title"><h1>HOLLOW VALE</h1><p>A quiet journey beneath the fading light.</p><p class="sub">Find the three lost lanterns. Beware what stirs in the dark.</p><button id="start">DESCEND</button></div><div class="touch"><div class="touchgroup"><button data-key="ArrowLeft" aria-label="Move left">←</button><button data-key="ArrowRight" aria-label="Move right">→</button><button data-key="Space" aria-label="Jump">↑</button></div><div class="touchgroup"><button class="attack" data-key="KeyZ" aria-label="Strike">✦</button></div></div></section></main>
<script>
(()=>{'use strict';const c=document.querySelector('#game'),g=c.getContext('2d'),title=document.querySelector('#title'),scoreEl=document.querySelector('#score'),heartsEl=document.querySelector('#hearts'),counter=document.querySelector('#counter');let running=false,keys=new Set(),score=0,frame=0,camera=0,health=3,won=false;const W=960,H=540,worldW=2600,ground=454,player={x:90,y:390,vx:0,vy:0,w:28,h:42,face:1,on:false,attack:0,inv:0};const platforms=[{x:0,y:ground,w:560},{x:620,y:ground-54,w:230},{x:940,y:ground-114,w:210},{x:1230,y:ground-48,w:270},{x:1580,y:ground-105,w:190},{x:1870,y:ground-54,w:240},{x:2200,y:ground-125,w:250},{x:2500,y:ground,w:180}];const lanterns=[{x:735,y:ground-82,taken:false},{x:1335,y:ground-76,taken:false},{x:1985,y:ground-82,taken:false}];const bugs=[{x:440,y:ground-24,lo:390,hi:530,d:1,alive:true},{x:1040,y:ground-138,lo:960,hi:1120,d:-1,alive:true},{x:1720,y:ground-129,lo:1600,hi:1750,d:1,alive:true},{x:2320,y:ground-149,lo:2220,hi:2410,d:-1,alive:true}];function reset(){player.x=90;player.y=390;player.vx=player.vy=0;player.face=1;player.attack=0;player.inv=0;score=0;health=3;won=false;camera=0;lanterns.forEach(a=>a.taken=false);bugs.forEach(b=>b.alive=true);scoreEl.textContent='0';heartsEl.textContent='♥ ♥ ♥';counter.textContent="WANDERER'S JOURNEY"}function start(){if(won)reset();running=true;title.style.display='none';c.focus();loop()}document.querySelector('#start').addEventListener('click',start);window.addEventListener('keydown',e=>{if(['ArrowLeft','ArrowRight','ArrowUp','Space'].includes(e.code))e.preventDefault();keys.add(e.code);if(!running&&(e.code==='Enter'))start();if(['KeyZ','KeyX'].includes(e.code)&&running)player.attack=15});window.addEventListener('keyup',e=>keys.delete(e.code));document.querySelectorAll('.touch button').forEach(b=>{const k=b.dataset.key;for(const ev of ['pointerdown','pointerup','pointercancel','pointerleave'])b.addEventListener(ev,e=>{e.preventDefault();if(ev==='pointerdown'){keys.add(k);if(k==='KeyZ')player.attack=15}else keys.delete(k)})});function draw(){g.clearRect(0,0,W,H);const sky=g.createLinearGradient(0,0,0,H);sky.addColorStop(0,'#121b2c');sky.addColorStop(.62,'#1c2639');sky.addColorStop(1,'#0b111c');g.fillStyle=sky;g.fillRect(0,0,W,H);for(let i=0;i<36;i++){let x=((i*173-camera*.18)%(W+80)+W+80)%(W+80),y=38+(i*79)%340;g.fillStyle=`rgba(172,211,228,${.14+(i%4)*.06})`;g.beginPath();g.arc(x,y,1+(i%3)*.5,0,7);g.fill()}for(let layer=0;layer<3;layer++){g.fillStyle=['#202a3d','#182234','#111a28'][layer];g.beginPath();g.moveTo(0,H);for(let x=0;x<=W+20;x+=20){let y=120+layer*55+Math.sin((x+camera*(.16+layer*.13))*.013+layer)*32+Math.cos(x*.031+layer)*13;g.lineTo(x,y)}g.lineTo(W,H);g.fill()}g.save();g.translate(-camera,0);for(const p of platforms){g.fillStyle='#111a28';g.fillRect(p.x,p.y,p.w,H-p.y+60);g.fillStyle='#596c82';g.fillRect(p.x,p.y,p.w,5);g.fillStyle='#8296a7';for(let x=p.x+12;x<p.x+p.w-5;x+=39)g.fillRect(x,p.y+9+(x%3)*4,2,7);for(let n=0;n<Math.floor(p.w/95);n++){let x=p.x+n*95+40;g.fillStyle='#223147';g.beginPath();g.moveTo(x,p.y+4);g.lineTo(x+14,p.y-31-(n%2)*12);g.lineTo(x+28,p.y+4);g.fill()}}for(const l of lanterns)if(!l.taken){let pulse=1+Math.sin(frame*.08+l.x)*.18;g.shadowBlur=22;g.shadowColor='#9ce7ed';g.fillStyle='#b9f4f0';g.beginPath();g.arc(l.x,l.y,7*pulse,0,7);g.fill();g.shadowBlur=0;g.strokeStyle='#779ba7';g.beginPath();g.moveTo(l.x,l.y+7);g.lineTo(l.x,l.y+21);g.stroke()}for(const b of bugs)if(b.alive){g.fillStyle='#344958';g.beginPath();g.ellipse(b.x,b.y+5,18,14,0,0,7);g.fill();g.fillStyle='#d9f4eb';g.fillRect(b.x-6,b.y+2,3,4);g.fillRect(b.x+5,b.y+2,3,4);g.strokeStyle='#547386';g.beginPath();g.moveTo(b.x-8,b.y+14);g.lineTo(b.x-13,b.y+21);g.moveTo(b.x+8,b.y+14);g.lineTo(b.x+13,b.y+21);g.stroke()}drawKnight(g,player.x,player.y);g.restore();g.fillStyle='#0a111b';g.fillRect(0,ground+2,W,H-ground);let fog=g.createLinearGradient(0,ground,0,H);fog.addColorStop(0,'#1a2636');fog.addColorStop(1,'#0a0e17');g.fillStyle=fog;g.fillRect(0,ground,W,H-ground)}function drawKnight(ctx,x,y){ctx.save();ctx.translate(x-camera,y);if(player.inv>0&&frame%5<2)ctx.globalAlpha=.35;ctx.fillStyle='#10151f';ctx.beginPath();ctx.ellipse(14,39,13,4,0,0,7);ctx.fill();ctx.fillStyle='#d8e0e6';ctx.beginPath();ctx.ellipse(14,16,14,17,0,0,7);ctx.fill();ctx.fillStyle='#f0f3f1';ctx.beginPath();ctx.moveTo(3,14);ctx.quadraticCurveTo(1,-2,7,-4);ctx.lineTo(12,5);ctx.quadraticCurveTo(19,-4,23,0);ctx.quadraticCurveTo(30,8,26,18);ctx.quadraticCurveTo(22,28,8,27);ctx.closePath();ctx.fill();ctx.fillStyle='#172435';ctx.fillRect(10,13,3,7);ctx.fillRect(20,13,3,7);ctx.fillStyle='#5e8791';ctx.fillRect(11,14,2,4);ctx.fillRect(21,14,2,4);ctx.fillStyle='#242e3c';ctx.fillRect(6,29,16,8);ctx.fillStyle='#bbd5dc';ctx.fillRect(3,36,9,5);ctx.fillRect(17,36,9,5);if(player.attack>0){ctx.strokeStyle='#def5ed';ctx.lineWidth=4;ctx.shadowBlur=14;ctx.shadowColor='#c4f6ed';ctx.beginPath();ctx.arc(player.face>0?29:-1,19,22,-1.15,1.15);ctx.stroke();ctx.shadowBlur=0}ctx.restore()}function loop(){if(!running)return;frame++;const left=keys.has('ArrowLeft')||keys.has('KeyA'),right=keys.has('ArrowRight')||keys.has('KeyD'),jump=keys.has('Space')||keys.has('ArrowUp')||keys.has('KeyW');player.vx=(right?1:0)-(left?1:0);if(player.vx)player.face=Math.sign(player.vx);player.vx*=3.4;if(jump&&player.on){player.vy=-10;player.on=false}player.vy=Math.min(player.vy+.48,12);player.x=Math.max(0,Math.min(worldW-player.w,player.x+player.vx));let prevY=player.y;player.y+=player.vy;player.on=false;for(const p of platforms)if(player.x+player.w>p.x&&player.x<p.x+p.w&&prevY+player.h<=p.y+5&&player.y+player.h>=p.y&&player.vy>=0){player.y=p.y-player.h;player.vy=0;player.on=true}if(player.y>H+30){player.x=90;player.y=200;player.vy=0;hurt()}if(player.attack>0){player.attack--;const ax=player.x+player.w/2+player.face*32;for(const b of bugs)if(b.alive&&Math.abs(b.x-ax)<43&&Math.abs(b.y-(player.y+22))<42){b.alive=false;score+=25;scoreEl.textContent=score}}for(const b of bugs)if(b.alive){b.x+=b.d*.8;if(b.x<b.lo||b.x>b.hi)b.d*=-1;if(player.inv<=0&&Math.abs((player.x+14)-b.x)<30&&Math.abs((player.y+21)-b.y)<30)hurt()}for(const l of lanterns)if(!l.taken&&Math.abs(player.x+14-l.x)<25&&Math.abs(player.y+20-l.y)<33){l.taken=true;score+=100;scoreEl.textContent=score;counter.textContent=`LANTERNS ${lanterns.filter(a=>a.taken).length} / 3`;if(lanterns.every(a=>a.taken)){won=true;running=false;title.querySelector('h1').textContent='LIGHT RESTORED';title.querySelector('p').textContent='The vale remembers the dawn.';title.querySelector('.sub').textContent='Your lanterns glow through the quiet below.';title.querySelector('button').textContent='WANDER AGAIN';title.style.display='grid'}}if(player.inv>0)player.inv--;camera=Math.max(0,Math.min(worldW-W,player.x-W*.36));draw();requestAnimationFrame(loop)}function hurt(){health--;player.inv=90;player.vy=-6;heartsEl.textContent='♥ '.repeat(Math.max(0,health)).trim()||'—';if(health<=0){running=false;title.querySelector('h1').textContent='THE VALE IS QUIET';title.querySelector('p').textContent='Even a small light can find its way back.';title.querySelector('.sub').textContent='The three lanterns are still waiting.';title.querySelector('button').textContent='TRY AGAIN';title.style.display='grid';reset()}}draw()})();
</script></body></html>
HTML
fi

/usr/bin/time -p mkdir -p /home/runner/work/_temp/omgithub-web
/usr/bin/time -p node - "$PROJECT_DIR" "$OUTPUT_DIR" <<'NODE'
const fs = require('node:fs');
const path = require('node:path');
const [project, directory] = process.argv.slice(2);
fs.writeFileSync('/home/runner/work/_temp/omgithub-web/deployment-output.json', JSON.stringify({ project, directory: path.resolve(directory) }));
NODE

/usr/bin/time -p node --input-type=module - "$OUTPUT_DIR" "$PORT" <<'NODE'
import { createServer } from 'node:http';
import { readFileSync, statSync } from 'node:fs';
import { extname, resolve, sep } from 'node:path';
const root = resolve(process.argv[2]);
const port = Number(process.argv[3]);
const mime = { '.html':'text/html; charset=utf-8', '.js':'text/javascript; charset=utf-8', '.css':'text/css; charset=utf-8', '.json':'application/json', '.svg':'image/svg+xml', '.png':'image/png', '.jpg':'image/jpeg' };
const server = createServer((req, res) => {
  try {
    const pathname = decodeURIComponent(new URL(req.url, 'http://localhost').pathname);
    let file = resolve(root, `.${pathname}`);
    if (file !== root && !file.startsWith(root + sep)) { res.writeHead(403); res.end('Forbidden'); return; }
    if (statSync(file).isDirectory()) file = resolve(file, 'index.html');
    const body = readFileSync(file);
    res.writeHead(200, { 'Content-Type': mime[extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
    res.end(body);
  } catch { res.writeHead(404); res.end('Not found'); }
});
server.listen(port, '0.0.0.0', () => console.log(`Serving ${root} on 0.0.0.0:${port}`));
NODE
