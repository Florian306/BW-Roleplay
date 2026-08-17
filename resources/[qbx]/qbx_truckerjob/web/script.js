// Resource name (FiveM NUI helper)
const resourceName = (typeof GetParentResourceName !== 'undefined') ? GetParentResourceName() : 'qbx_truckerjob';

const app = document.getElementById('app');

// ── State ──────────────────────────────────────────
let playerData = { name: 'Fahrer', level: 1, xp: 0, stats: { deliveries: 0 } };
let contracts   = [];
let vehicles    = [];
let selectedContract = null;
let selectedVehicle  = null;

// ── Tab Navigation ─────────────────────────────────
document.querySelectorAll('.nav-btn').forEach(btn => {
    btn.addEventListener('click', () => {
        document.querySelectorAll('.nav-btn').forEach(b => b.classList.remove('active'));
        document.querySelectorAll('.tab-content').forEach(c => c.classList.remove('active'));

        btn.classList.add('active');
        const tab = btn.getAttribute('data-tab');
        document.getElementById(`${tab}-tab`).classList.add('active');

        const titles = {
            home: `Willkommen zurück, ${playerData.name}!`,
            contracts: 'Verfügbare Frachtverträge',
            vehicles:  'Mietbarer Fuhrpark'
        };
        document.getElementById('tab-title').textContent = titles[tab] || '';
    });
});

// ── Close Button ───────────────────────────────────
document.getElementById('close-btn').addEventListener('click', closeUI);

// ── Escape Key ─────────────────────────────────────
document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' || e.code === 'Escape') closeUI();
});

function closeUI() {
    app.classList.remove('visible');
    fetch(`https://${resourceName}/closeUI`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
}

// ── FiveM NUI Message Listener ─────────────────────
window.addEventListener('message', function(event) {
    const item = event.data;

    if (item.action === 'openUI') {
        playerData = item.playerData;
        contracts  = item.contracts;
        vehicles   = item.vehicles;

        app.classList.add('visible');
        updateDashboard();
    } else if (item.action === 'closeUI') {
        app.classList.remove('visible');
    } else if (item.action === 'openSignature') {
        // Populate receipt fields
        const receiptNum = '#LS-' + Math.floor(10000 + Math.random() * 90000);
        const now = new Date();
        const dateStr = now.toLocaleDateString('de-DE') + ' ' + now.toLocaleTimeString('de-DE', { hour: '2-digit', minute: '2-digit' });

        document.getElementById('receipt-number').textContent = receiptNum;
        document.getElementById('receipt-date').textContent   = dateStr;
        document.getElementById('receipt-contract').textContent = item.contractTitle || '—';
        document.getElementById('receipt-cargo').textContent    = item.cargoType    || '—';
        document.getElementById('receipt-store').textContent    = item.storeLabel   || '—';
        document.getElementById('receipt-distance').textContent = item.distance ? item.distance + ' m' : '—';
        document.getElementById('receipt-pay').textContent      = item.estimatedPay ? '$' + item.estimatedPay.toLocaleString() : '—';
        document.getElementById('receipt-xp').textContent       = item.xpReward ? '+' + item.xpReward + ' XP' : '—';

        clearSignature();
        document.getElementById('signature-modal').classList.remove('hidden');
    }
});

// ── Dashboard Render ───────────────────────────────
function updateDashboard() {
    document.getElementById('user-name').textContent     = playerData.name;
    document.getElementById('level-val').textContent     = playerData.level;
    document.getElementById('stats-deliveries').textContent = playerData.stats.deliveries;
    document.getElementById('tab-title').textContent     = `Willkommen zurück, ${playerData.name}!`;

    const xpNeeded = playerData.level * 500;
    const pct      = Math.min(100, (playerData.xp / xpNeeded) * 100);
    document.getElementById('xp-fill').style.width  = `${pct}%`;
    document.getElementById('xp-text').textContent  = `${playerData.xp} / ${xpNeeded} XP`;

    renderContracts();
    renderVehicles();
}

// ── Contracts ──────────────────────────────────────
function renderContracts() {
    const list = document.getElementById('contracts-list');
    list.innerHTML = '';

    if (!contracts.length) {
        list.innerHTML = '<p style="color:var(--text-secondary); padding:20px;">Keine Verträge verfügbar.</p>';
        return;
    }

    contracts.forEach(contract => {
        const isLocked   = playerData.level < contract.level;
        const isSelected = selectedContract === contract.id;
        const card       = document.createElement('div');
        card.className   = `contract-card ${isLocked ? 'card-locked' : ''} ${isSelected ? 'card-selected' : ''}`;

        card.innerHTML = `
            <div class="card-header">
                <span class="card-title">${contract.title}</span>
                <span class="badge badge-${contract.cargoType}">${contract.cargoType}</span>
            </div>
            <p class="card-desc">${contract.description}</p>
            <div class="card-stats">
                <div class="card-stat">
                    <span class="stat-title">Multiplikator</span>
                    <span class="stat-number">x${contract.multiplier}</span>
                </div>
                <div class="card-stat">
                    <span class="stat-title">XP-Belohnung</span>
                    <span class="stat-number">${contract.xpReward} XP</span>
                </div>
                <div class="card-stat">
                    <span class="stat-title">Mindestlevel</span>
                    <span class="stat-number">Lvl ${contract.level}</span>
                </div>
            </div>
            <div class="card-action">
                ${isLocked
                    ? `<button class="btn btn-locked" disabled><i class="fa-solid fa-lock"></i> Gesperrt (Lvl ${contract.level})</button>`
                    : `<button class="btn btn-select" onclick="selectContract('${contract.id}')">
                           ${isSelected ? '<i class="fa-solid fa-check"></i> Ausgewählt' : 'Vertrag wählen'}
                       </button>`
                }
            </div>`;
        list.appendChild(card);
    });
}

// ── Vehicles ───────────────────────────────────────
function renderVehicles() {
    const list = document.getElementById('vehicles-list');
    list.innerHTML = '';

    if (!vehicles.length) {
        list.innerHTML = '<p style="color:var(--text-secondary); padding:20px;">Keine Fahrzeuge verfügbar.</p>';
        return;
    }

    vehicles.forEach(vehicle => {
        const isLocked   = playerData.level < vehicle.level;
        const isSelected = selectedVehicle === vehicle.model;
        const card       = document.createElement('div');
        card.className   = `vehicle-card ${isLocked ? 'card-locked' : ''} ${isSelected ? 'card-selected' : ''}`;

        card.innerHTML = `
            <div class="card-header">
                <span class="card-title">${vehicle.label}</span>
            </div>
            <div class="card-stats">
                <div class="card-stat">
                    <span class="stat-title">Kaution</span>
                    <span class="stat-number">$${vehicle.price}</span>
                </div>
                <div class="card-stat">
                    <span class="stat-title">Mindestlevel</span>
                    <span class="stat-number">Lvl ${vehicle.level}</span>
                </div>
            </div>
            <div class="card-action">
                ${isLocked
                    ? `<button class="btn btn-locked" disabled><i class="fa-solid fa-lock"></i> Gesperrt (Lvl ${vehicle.level})</button>`
                    : `<button class="btn btn-select" onclick="selectVehicle('${vehicle.model}')">
                           ${isSelected ? '<i class="fa-solid fa-check"></i> Ausgewählt' : 'Lkw mieten'}
                       </button>`
                }
            </div>`;
        list.appendChild(card);
    });
}

// ── Selection Handlers ─────────────────────────────
window.selectContract = function(id) {
    selectedContract = id;
    renderContracts();
    tryStartJob();
};

window.selectVehicle = function(model) {
    selectedVehicle = model;
    renderVehicles();
    tryStartJob();
};

function tryStartJob() {
    if (!selectedContract || !selectedVehicle) return;

    fetch(`https://${resourceName}/startJob`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ contractId: selectedContract, vehicleModel: selectedVehicle })
    });
}

// ── Signature Canvas ──────────────────────────────
const canvas = document.getElementById('signature-canvas');
const ctx = canvas.getContext('2d');
let isDrawing = false;
let hasSigned = false;

// Setup canvas
ctx.lineWidth = 3;
ctx.lineCap = 'round';
ctx.strokeStyle = '#000000';

function getMousePos(e) {
    const rect = canvas.getBoundingClientRect();
    const scaleX = canvas.width / rect.width;
    const scaleY = canvas.height / rect.height;
    return {
        x: (e.clientX - rect.left) * scaleX,
        y: (e.clientY - rect.top) * scaleY
    };
}

canvas.addEventListener('mousedown', (e) => {
    isDrawing = true;
    hasSigned = true;
    const pos = getMousePos(e);
    ctx.beginPath();
    ctx.moveTo(pos.x, pos.y);
});

canvas.addEventListener('mousemove', (e) => {
    if (!isDrawing) return;
    const pos = getMousePos(e);
    ctx.lineTo(pos.x, pos.y);
    ctx.stroke();
});

canvas.addEventListener('mouseup', () => isDrawing = false);
canvas.addEventListener('mouseout', () => isDrawing = false);

window.clearSignature = function() {
    ctx.clearRect(0, 0, canvas.width, canvas.height);
    hasSigned = false;
};

window.closeSignatureModal = function() {
    document.getElementById('signature-modal').classList.add('hidden');
    fetch(`https://${resourceName}/closeUI`, { method: 'POST' });
};

window.submitSignature = function() {
    if (!hasSigned) return;
    document.getElementById('signature-modal').classList.add('hidden');
    fetch(`https://${resourceName}/finishDeliverySignature`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
};
