const overlay = document.getElementById('overlay');
const invGrid = document.getElementById('inv-grid');
const groundGrid = document.getElementById('ground-grid');
const invWeight = document.getElementById('inv-weight');
const invBar = document.getElementById('inv-bar');
const groundCount = document.getElementById('ground-count');
const dropAmount = document.getElementById('drop-amount');
const invSearch = document.getElementById('inv-search');
const groundSearch = document.getElementById('ground-search');

const ctxMenu = document.getElementById('ctx-menu');
const ctxAction = document.getElementById('ctx-action');

let state = {
  items: [],
  ground: [],
  weight: 0,
  maxWeight: 24
};

let activeCtx = null;

function post(endpoint, body = {}) {
  fetch(`https://${GetParentResourceName()}/${endpoint}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body)
  });
}

function hideCtx() {
  ctxMenu.classList.add('hidden');
  activeCtx = null;
}

function openCtx(x, y, mode, payload) {
  activeCtx = { mode, payload };
  ctxAction.textContent = mode === 'drop' ? 'Drop' : 'Pick up';
  ctxMenu.style.left = `${x}px`;
  ctxMenu.style.top = `${y}px`;
  ctxMenu.classList.remove('hidden');
}

function renderGrid(el, list, mode, query) {
  el.innerHTML = '';
  const q = (query || '').trim().toLowerCase();
  const filtered = list.filter((it) => it.label.toLowerCase().includes(q));

  if (filtered.length === 0) {
    const empty = document.createElement('div');
    empty.className = 'empty-msg';
    empty.textContent = mode === 'drop' ? 'No items in inventory.' : 'Nothing on the ground.';
    el.appendChild(empty);
    return;
  }

  filtered.forEach((item) => {
    const card = document.createElement('div');
    card.className = 'slot';

    card.innerHTML = `
      <span class="slot-count">${item.count}</span>
      <div class="slot-icon">${item.icon || '📦'}</div>
      <div class="slot-label">${item.label}</div>
    `;

    card.addEventListener('contextmenu', (e) => {
      e.preventDefault();
      openCtx(e.clientX, e.clientY, mode, item);
    });

    el.appendChild(card);
  });
}

function render() {
  const pct = state.maxWeight > 0 ? Math.min(100, (state.weight / state.maxWeight) * 100) : 0;
  invWeight.textContent = `${state.weight} / ${state.maxWeight}`;
  invBar.style.width = `${pct}%`;
  groundCount.textContent = `${state.ground.length} item${state.ground.length === 1 ? '' : 's'}`;

  renderGrid(invGrid, state.items, 'drop', invSearch.value);
  renderGrid(groundGrid, state.ground, 'pickup', groundSearch.value);
}

ctxAction.addEventListener('click', () => {
  if (!activeCtx) return;

  if (activeCtx.mode === 'drop') {
    const amt = Math.max(1, parseInt(dropAmount.value, 10) || 1);
    post('drop', { name: activeCtx.payload.name, amount: amt });
  } else {
    post('pickup', { id: activeCtx.payload.id });
  }

  hideCtx();
});

document.addEventListener('click', (e) => {
  if (!ctxMenu.contains(e.target)) hideCtx();
});

invSearch.addEventListener('input', render);
groundSearch.addEventListener('input', render);

window.addEventListener('message', ({ data: msg }) => {
  if (!msg) return;

  if (msg.action === 'open' && msg.data) {
    state.items = msg.data.items || [];
    state.ground = msg.data.ground || [];
    state.weight = msg.data.weight || 0;
    state.maxWeight = msg.data.maxWeight || 24;
    if (msg.data.defaultAmount) dropAmount.value = msg.data.defaultAmount;
    render();
    overlay.classList.remove('hidden');
    return;
  }

  if (msg.action === 'close') {
    hideCtx();
    overlay.classList.add('hidden');
  }
});

window.addEventListener('keydown', (e) => {
  if (e.key === 'Escape' && !overlay.classList.contains('hidden')) {
    hideCtx();
    post('close');
  }
});
