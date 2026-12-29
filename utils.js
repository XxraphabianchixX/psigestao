const SUPABASE_URL = 'https://onnbuxlxffswhxuvsurk.supabase.co';
const SUPABASE_KEY = 'sb_publishable_4rEX1dDk9hEQqnzdIaGWFg_jIDSWFCP';

function createPsiClient(role) {
  return window.supabase.createClient(SUPABASE_URL, SUPABASE_KEY, {
    global: { headers: { 'x-psigestao-role': role } }
  });
}

function uid(p) { return p + '-' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6); }
function esc(s) { return String(s || '').replace(/[&<>"']/g, c => ({ '&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;' }[c])); }
function formatBRL(v) { return Number(v || 0).toLocaleString('pt-BR', { style: 'currency', currency: 'BRL' }); }
function formatDate(d) { if (!d) return '-'; const [y,m,day] = d.split('-'); return `${day}/${m}/${y}`; }
function formatDT(iso) { if (!iso) return '-'; return new Date(iso).toLocaleString('pt-BR'); }

function normalizeMeetUrl(raw) {
  const val = String(raw || '').trim();
  if (!val) return '';
  const withScheme = /^https?:\/\//i.test(val) ? val : 'https://' + val;
  try {
    const u = new URL(withScheme);
    if (u.protocol !== 'https:' && u.protocol !== 'http:') return '';
    return u.toString();
  } catch (_) {
    return '';
  }
}

function toggleSidebar() {
  document.getElementById('sidebar')?.classList.toggle('open');
  document.getElementById('sidebarOverlay')?.classList.toggle('open');
}
function closeSidebar() {
  document.getElementById('sidebar')?.classList.remove('open');
  document.getElementById('sidebarOverlay')?.classList.remove('open');
}

let toastTimer = null;
function showToast(msg, type = 'success') {
  let el = document.getElementById('psiToast');
  if (!el) {
    el = document.createElement('div');
    el.id = 'psiToast';
    document.body.appendChild(el);
  }
  el.textContent = msg;
  el.className = 'toast show ' + type;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => { el.className = 'toast'; }, 3200);
}