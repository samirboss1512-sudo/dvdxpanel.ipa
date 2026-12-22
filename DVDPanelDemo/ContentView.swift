<!doctype html>
<html lang="ro">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover" />
  <meta name="theme-color" content="#05060b" />
  <title>DVD Vault — 2027 Edition</title>
  <style>
    :root {
      --bg: #05060b;
      --surface: rgba(16, 19, 30, 0.72);
      --surface-solid: #10131e;
      --line: rgba(255, 255, 255, 0.08);
      --txt: #f5f7ff;
      --mut: #8e98b2;
      --acc: #7c3aed;
      --acc2: #06b6d4;
      --ok: #10b981;
      --ease: cubic-bezier(0.22, 1, 0.36, 1);
      --spring: cubic-bezier(0.34, 1.56, 0.64, 1);
    }

    * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }

    html, body {
      margin: 0;
      min-height: 100%;
      background: var(--bg);
      color: var(--txt);
      font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", system-ui, sans-serif;
      overflow-x: hidden;
      -webkit-font-smoothing: antialiased;
    }

    /* Fundal ambiental static GPU-friendly (zero lag la scroll) */
    body::before, body::after {
      content: "";
      position: fixed;
      inset: -20%;
      pointer-events: none;
      z-index: -1;
      transform: translateZ(0);
    }
    body::before {
      background: radial-gradient(circle at 18% 12%, rgba(124, 58, 237, 0.22), transparent 42%),
                  radial-gradient(circle at 86% 24%, rgba(6, 182, 212, 0.16), transparent 40%);
    }
    body::after {
      background: radial-gradient(circle at 50% 95%, rgba(16, 185, 129, 0.10), transparent 45%);
    }

    .wrap {
      max-width: 780px;
      margin: 0 auto;
      padding: calc(18px + env(safe-area-inset-top)) 16px calc(36px + env(safe-area-inset-bottom));
    }

    /* Header sticky fluid */
    .topbar {
      display: flex;
      justify-content: space-between;
      align-items: center;
      gap: 12px;
      padding: 14px 16px;
      border-radius: 22px;
      background: var(--surface);
      border: 1px solid var(--line);
      backdrop-filter: blur(16px);
      -webkit-backdrop-filter: blur(16px);
      margin-bottom: 16px;
      animation: fadeUp 0.55s var(--ease) both;
    }

    .brand-group { display: flex; align-items: center; gap: 12px; }
    .logo {
      width: 42px; height: 42px;
      border-radius: 14px;
      display: grid; place-items: center;
      font-weight: 800; font-size: 14px; letter-spacing: 0.5px;
      background: linear-gradient(135deg, var(--acc), var(--acc2));
      box-shadow: 0 8px 24px rgba(124, 58, 237, 0.35);
      transform: translateZ(0);
    }

    .brand-title { margin: 0; font-size: 18px; font-weight: 700; letter-spacing: -0.3px; }
    .brand-sub { margin: 2px 0 0; font-size: 12px; color: var(--mut); }

    .status-pill {
      display: inline-flex; align-items: center; gap: 7px;
      padding: 7px 12px; border-radius: 999px;
      font-size: 11px; font-weight: 700; letter-spacing: 0.4px;
      color: var(--ok);
      background: rgba(16, 185, 129, 0.12);
      border: 1px solid rgba(16, 185, 129, 0.28);
      white-space: nowrap;
    }
    .dot {
      width: 7px; height: 7px; border-radius: 50%;
      background: var(--ok);
      animation: pulse 2.2s ease-in-out infinite;
    }

    /* Search bar tactil */
    .search-box {
      position: relative;
      margin-bottom: 14px;
      animation: fadeUp 0.55s 0.06s var(--ease) both;
    }
    .search-box input {
      width: 100%;
      padding: 14px 16px 14px 44px;
      border-radius: 16px;
      border: 1px solid var(--line);
      background: var(--surface);
      color: var(--txt);
      font-size: 15px;
      outline: none;
      transition: border-color 0.25s var(--ease), transform 0.25s var(--ease);
    }
    .search-box input:focus {
      border-color: rgba(124, 58, 237, 0.65);
      transform: translateY(-1px);
    }
    .search-ico {
      position: absolute; left: 15px; top: 50%;
      transform: translateY(-50%);
      color: var(--mut); font-size: 15px; pointer-events: none;
    }

    /* Filter chips animate */
    .chips {
      display: flex; gap: 8px; overflow-x: auto; padding-bottom: 6px; margin-bottom: 12px;
      scrollbar-width: none;
      animation: fadeUp 0.55s 0.12s var(--ease) both;
    }
    .chips::-webkit-scrollbar { display: none; }
    .chip {
      border: 1px solid var(--line);
      background: rgba(255, 255, 255, 0.03);
      color: var(--mut);
      padding: 8px 14px;
      border-radius: 999px;
      font-size: 12px; font-weight: 600;
      cursor: pointer; white-space: nowrap;
      transition: transform 0.2s var(--spring), background 0.2s var(--ease), color 0.2s var(--ease), border-color 0.2s var(--ease);
    }
    .chip:active { transform: scale(0.92); }
    .chip.active {
      background: linear-gradient(135deg, rgba(124, 58, 237, 0.28), rgba(6, 182, 212, 0.22));
      border-color: rgba(124, 58, 237, 0.55);
      color: var(--txt);
    }

    /* Cards cu micro-interacțiuni 60/120fps */
    .grid { display: grid; gap: 14px; }

    .card {
      position: relative;
      background: var(--surface);
      border: 1px solid var(--line);
      border-radius: 22px;
      padding: 18px;
      overflow: hidden;
      transform: translateZ(0);
      will-change: transform, opacity;
      transition: transform 0.28s var(--spring), border-color 0.25s var(--ease);
      animation: fadeUp 0.5s var(--ease) both;
    }
    .card:hover {
      border-color: rgba(124, 58, 237, 0.42);
      transform: translateY(-2px);
    }
    .card:active {
      transform: scale(0.985);
    }

    .card-head {
      display: flex; justify-content: space-between; align-items: flex-start; gap: 12px;
    }
    .app-meta { display: flex; gap: 12px; align-items: center; }
    .app-icon {
      width: 48px; height: 48px; border-radius: 14px;
      display: grid; place-items: center;
      font-weight: 800; font-size: 16px;
      background: linear-gradient(135deg, #1b2238, #121728);
      border: 1px solid rgba(255,255,255,0.1);
      color: #c4b5fd;
      flex-shrink: 0;
    }
    .app-name { margin: 0; font-size: 16px; font-weight: 700; letter-spacing: -0.2px; }
    .app-ver { font-size: 12px; color: var(--mut); margin-top: 2px; }

    .tag {
      font-size: 10px; font-weight: 800; letter-spacing: 0.5px;
      padding: 5px 10px; border-radius: 999px;
      background: rgba(124, 58, 237, 0.18);
      color: #d8b4fe;
      border: 1px solid rgba(124, 58, 237, 0.35);
      white-space: nowrap;
    }

    .desc {
      margin: 12px 0;
      color: var(--mut);
      font-size: 13.5px;
      line-height: 1.48;
    }

    .hash {
      display: flex; align-items: center; justify-content: space-between; gap: 8px;
      padding: 9px 12px;
      border-radius: 12px;
      background: rgba(0, 0, 0, 0.35);
      border: 1px solid rgba(255, 255, 255, 0.05);
      font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
      font-size: 11px; color: #b8c2dc;
      overflow: hidden;
    }
    .hash span { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }

    /* Butoane 2027 cu efect tactile + shimmer */
    .actions {
      display: flex; gap: 10px; margin-top: 14px;
    }
    .btn {
      position: relative;
      overflow: hidden;
      border: 0;
      border-radius: 14px;
      padding: 12px 16px;
      font-size: 14px; font-weight: 700;
      cursor: pointer; text-decoration: none;
      display: inline-flex; align-items: center; justify-content: center; gap: 8px;
      transform: translateZ(0);
      transition: transform 0.18s var(--spring), opacity 0.2s var(--ease);
    }
    .btn:active { transform: scale(0.94); }

    .btn-primary {
      flex: 1;
      color: #fff;
      background: linear-gradient(135deg, var(--acc), #5b21b6 60%, var(--acc2));
      box-shadow: 0 8px 22px rgba(124, 58, 237, 0.32);
    }
    .btn-primary::after {
      content: "";
      position: absolute; top: 0; left: -120%;
      width: 60%; height: 100%;
      background: linear-gradient(90deg, transparent, rgba(255,255,255,0.28), transparent);
      transform: skewX(-20deg);
      animation: shimmer 3.6s ease-in-out infinite;
    }

    .btn-ghost {
      background: rgba(255, 255, 255, 0.06);
      color: var(--txt);
      border: 1px solid var(--line);
    }

    /* Toast notification */
    .toast {
      position: fixed;
      left: 50%; bottom: calc(22px + env(safe-area-inset-bottom));
      transform: translate(-50%, 90px);
      opacity: 0;
      background: #111625;
      border: 1px solid rgba(16, 185, 129, 0.45);
      color: var(--txt);
      padding: 11px 18px;
      border-radius: 999px;
      font-size: 13px; font-weight: 600;
      box-shadow: 0 12px 32px rgba(0, 0, 0, 0.5);
      transition: transform 0.32s var(--spring), opacity 0.25s var(--ease);
      pointer-events: none;
      z-index: 50;
    }
    .toast.show { transform: translate(-50%, 0); opacity: 1; }

    @keyframes fadeUp {
      from { opacity: 0; transform: translate3d(0, 14px, 0); }
      to   { opacity: 1; transform: translate3d(0, 0, 0); }
    }
    @keyframes pulse {
      0%, 100% { transform: scale(1); opacity: 1; }
      50%      { transform: scale(1.35); opacity: 0.55; }
    }
    @keyframes shimmer {
      0%   { left: -120%; }
      35%  { left: 160%; }
      100% { left: 160%; }
    }

    @media (prefers-reduced-motion: reduce) {
      *, *::before, *::after { animation: none !important; transition: none !important; }
    }
  </style>
</head>
<body>
  <div class="wrap">
    <header class="topbar">
      <div class="brand-group">
        <div class="logo">DVD</div>
        <div>
          <h1 class="brand-title" id="brand">DVD Vault</h1>
          <p class="brand-sub" id="note">Private Signed OTA Hub</p>
        </div>
      </div>
      <div class="status-pill"><span class="dot"></span>CERT LOCKED</div>
    </header>

    <div class="search-box">
      <span class="search-ico">⌕</span>
      <input id="q" type="search" placeholder="Caută aplicații, versiuni, tag-uri..." autocomplete="off" />
    </div>

    <div class="chips" id="chips">
      <button class="chip active" data-tag="ALL">Toate</button>
      <button class="chip" data-tag="EXCLUSIVE">Exclusive</button>
      <button class="chip" data-tag="TOOLS">Tools</button>
      <button class="chip" data-tag="TWEAKS">Tweaks</button>
    </div>

    <main class="grid" id="list"></main>
  </div>

  <div class="toast" id="toast">Copiat!</div>

<script>
let DATA = { items: [] };
let activeTag = 'ALL';

const brand = document.getElementById('brand');
const note = document.getElementById('note');
const q = document.getElementById('q');
const list = document.getElementById('list');
const toast = document.getElementById('toast');

function showToast(msg) {
  toast.textContent = msg;
  toast.classList.add('show');
  clearTimeout(window.__t);
  window.__t = setTimeout(() => toast.classList.remove('show'), 1800);
}

async function load() {
  try {
    const res = await fetch('./apps.json?t=' + Date.now());
    DATA = await res.json();
  } catch {
    DATA = {
      brand: 'DVD Vault',
      certNote: 'Semnat exclusiv cu certificatul proprietarului.',
      items: [
        {
          name: 'DVD Studio Suite',
          tag: 'EXCLUSIVE',
          version: '2.4.0',
          size: '48 MB',
          sha256: 'e3b0c44298fc1c149afbf4c8996fb924',
          manifestUrl: 'https://USER.github.io/REPO/dvd-studio.plist',
          notes: 'Build semnat FlareStore. Necesită UDID inclus în profil.'
        }
      ]
    };
  }
  brand.textContent = DATA.brand || 'DVD Vault';
  note.textContent = DATA.certNote || 'Private Signed OTA Hub';
  render();
}

function render() {
  const term = q.value.trim().toLowerCase();
  const items = (DATA.items || []).filter(x => {
    const matchTag = activeTag === 'ALL' || (x.tag || '').toUpperCase() === activeTag;
    const matchText = !term || JSON.stringify(x).toLowerCase().includes(term);
    return matchTag && matchText;
  });

  if (!items.length) {
    list.innerHTML = `<div class="card" style="text-align:center;color:var(--mut)">Niciun build găsit pentru filtrul curent.</div>`;
    return;
  }

  list.innerHTML = items.map((x, i) => {
    const initials = (x.name || 'DV').slice(0, 2).toUpperCase();
    const ota = `itms-services://?action=download-manifest&url=${encodeURIComponent(x.manifestUrl || '')}`;
    return `
      <article class="card" style="animation-delay:${Math.min(i * 45, 220)}ms">
        <div class="card-head">
          <div class="app-meta">
            <div class="app-icon">${initials}</div>
            <div>
              <h2 class="app-name">${x.name}</h2>
              <div class="app-ver">v${x.version || '1.0'} • ${x.size || '—'}</div>
            </div>
          </div>
          <span class="tag">${x.tag || 'BUILD'}</span>
        </div>
        <p class="desc">${x.notes || ''}</p>
        <div class="hash">
          <span>SHA-256: ${x.sha256 || 'n/a'}</span>
        </div>
        <div class="actions">
          <a class="btn btn-primary" href="${ota}">Instalează OTA</a>
          <button class="btn btn-ghost" type="button" onclick="copyHash('${(x.sha256 || '').replace(/'/g, '')}')">Copiază</button>
        </div>
      </article>
    `;
  }).join('');
}

function copyHash(val) {
  if (!val) return showToast('Nu există hash');
  navigator.clipboard?.writeText(val).then(() => showToast('SHA-256 copiat!'));
}

document.getElementById('chips').addEventListener('click', (e) => {
  const btn = e.target.closest('.chip');
  if (!btn) return;
  document.querySelectorAll('.chip').forEach(c => c.classList.remove('active'));
  btn.classList.add('active');
  activeTag = btn.dataset.tag;
  render();
});

q.addEventListener('input', render);
load();
</script>
</body>
</html>
