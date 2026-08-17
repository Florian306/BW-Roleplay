document.addEventListener('DOMContentLoaded', () => {
    fetchServerStats();
    fetchMarketPrices();
    fetchHouses();
    performPlayerSearch('*'); // Auto-load latest character from DB

    // Refresh telemetry
    setInterval(fetchServerStats, 10000);
    setInterval(fetchMarketPrices, 15000);
    setInterval(fetchHouses, 30000);

    const searchBtn = document.getElementById('search-btn');
    const searchInput = document.getElementById('player-search-input');

    if (searchBtn) {
        searchBtn.addEventListener('click', () => {
            performPlayerSearch(searchInput.value.trim());
        });
    }

    if (searchInput) {
        searchInput.addEventListener('keypress', (e) => {
            if (e.key === 'Enter') {
                performPlayerSearch(searchInput.value.trim());
            }
        });
    }
});

function mathFloor(val) {
    return Math.floor(val);
}

// Fetch Live Server Telemetry
async function fetchServerStats() {
    try {
        const res = await fetch('api/stats');
        if (res.ok) {
            const data = await res.json();
            document.getElementById('server-name').textContent = data.hostname || 'SERVER DASHBOARD';
            document.getElementById('online-players').textContent = `${data.onlinePlayers || 0} / ${data.maxPlayers || 64}`;
            
            if (document.getElementById('online-police')) document.getElementById('online-police').textContent = data.policeOnline || 0;
            if (document.getElementById('online-ambulance')) document.getElementById('online-ambulance').textContent = data.ambulanceOnline || 0;

            const minutes = mathFloor((data.uptime || 0) / 60);
            const hours = mathFloor(minutes / 60);
            document.getElementById('server-uptime').textContent = hours > 0 ? `${hours}h ${minutes % 60}m` : `${minutes}m`;
        }
    } catch (err) {
        console.warn('Could not fetch server stats', err);
    }
}

// Fetch Market / Drug Prices
async function fetchMarketPrices() {
    try {
        const res = await fetch('api/prices');
        if (res.ok) {
            const prices = await res.json();
            renderPrices(prices);
        }
    } catch (err) {
        console.warn('Could not fetch prices', err);
    }
}

function renderPrices(prices) {
    const container = document.getElementById('price-container');
    if (!container) return;

    container.innerHTML = '';
    prices.forEach(item => {
        const isUp = item.trend && item.trend.includes('+');
        const card = document.createElement('div');
        card.className = 'price-card';
        card.innerHTML = `
            <div class="price-top">
                <span class="price-item-name"><i class="fa-solid ${item.icon || 'fa-capsules'}"></i> ${item.name}</span>
                <span class="price-trend ${isUp ? 'trend-up' : 'trend-down'}">${item.trend || '0%'}</span>
            </div>
            <div class="price-val">${item.price} €/g</div>
            <span class="price-demand">Nachfrage: <strong>${item.demand || 'Normal'}</strong></span>
        `;
        container.appendChild(card);
    });
}

// Fetch Property Market / Houses
async function fetchHouses() {
    try {
        const res = await fetch('api/houses');
        if (res.ok) {
            const houses = await res.json();
            renderHouses(houses);
        }
    } catch (err) {
        console.warn('Could not fetch houses', err);
    }
}

function renderHouses(houses) {
    const container = document.getElementById('house-market-container');
    if (!container) return;

    if (!houses || houses.length === 0) {
        container.innerHTML = `<div class="placeholder-msg"><i class="fa-solid fa-house-circle-xmark"></i><p>Keine Immobilien in der Datenbank eingetragen.</p></div>`;
        return;
    }

    container.innerHTML = '';
    houses.forEach(h => {
        const card = document.createElement('div');
        card.className = 'price-card house-card';
        card.innerHTML = `
            <div class="price-top">
                <span class="price-item-name"><i class="fa-solid fa-house"></i> ${h.label || h.name}</span>
                <span class="price-trend ${h.forSale ? 'trend-up' : 'trend-down'}">${h.forSale ? 'ZU VERKAUFEN' : 'BELEGT'}</span>
            </div>
            <div class="price-val">${(h.price || 0).toLocaleString()} €</div>
            <span class="price-demand">Status: <strong>${h.owned ? 'Vergeben' : 'Frei'}</strong></span>
        `;
        container.appendChild(card);
    });
}

// Perform Character Search
async function performPlayerSearch(query) {
    if (!query) return;

    const infoContainer = document.getElementById('player-info-container');
    const placeholder = document.getElementById('player-placeholder');
    const vehContainer = document.getElementById('vehicle-container');

    try {
        const res = await fetch(`api/player?id=${encodeURIComponent(query)}`);
        if (res.ok) {
            const data = await res.json();
            if (data.success) {
                placeholder.style.display = 'none';
                infoContainer.style.display = 'flex';

                document.getElementById('char-name').textContent = `${data.firstname} ${data.lastname}`;
                document.getElementById('char-citizenid').textContent = `CID: ${data.citizenid}`;
                const visaElem = document.getElementById('char-visa');
                const visaCard = visaElem ? visaElem.parentElement : null;
                if (visaElem) {
                    visaElem.textContent = data.visaStatus || 'Legal Eingereist ✅';
                    if (data.isIllegal) {
                        visaElem.style.color = '#ef4444';
                        if (visaCard) { visaCard.style.background = 'rgba(239,68,68,0.12)'; visaCard.style.borderColor = 'rgba(239,68,68,0.3)'; }
                    } else {
                        visaElem.style.color = '#10b981';
                        if (visaCard) { visaCard.style.background = 'rgba(16,185,129,0.08)'; visaCard.style.borderColor = 'rgba(16,185,129,0.2)'; }
                    }
                }
                document.getElementById('char-cash').textContent = `${(data.cash || 0).toLocaleString()} €`;
                document.getElementById('char-bank').textContent = `${(data.bank || 0).toLocaleString()} €`;
                document.getElementById('char-job').textContent = `${data.jobLabel} (${data.jobGrade})`;
                document.getElementById('char-phone').textContent = data.phone || 'N/A';

                // Render Vehicles & Player Houses
                renderVehicles(data.vehicles || []);
                renderPlayerHouses(data.houses || []);
            } else {
                placeholder.style.display = 'block';
                infoContainer.style.display = 'none';
                placeholder.innerHTML = `<i class="fa-solid fa-triangle-exclamation" style="color:#ef4444;"></i><p>${data.message || 'Kein Charakter gefunden'}</p>`;
                vehContainer.innerHTML = `<div class="placeholder-msg"><p>Keine Fahrzeuge gefunden.</p></div>`;
            }
        }
    } catch (err) {
        console.error('Search failed', err);
    }
}

function renderVehicles(vehicles) {
    const vehContainer = document.getElementById('vehicle-container');
    if (!vehContainer) return;

    if (!vehicles || vehicles.length === 0) {
        vehContainer.innerHTML = `<div class="placeholder-msg"><i class="fa-solid fa-car"></i><p>Dieser Charakter besitzt keine Fahrzeuge in der Garage.</p></div>`;
        return;
    }

    vehContainer.innerHTML = '';
    vehicles.forEach(v => {
        const item = document.createElement('div');
        item.className = 'vehicle-item';
        item.innerHTML = `
            <div>
                <span class="veh-name">${v.vehicle || 'Fahrzeug'}</span>
                <span class="veh-plate">${v.plate || 'N/A'}</span>
            </div>
            <span class="veh-garage"><i class="fa-solid fa-warehouse"></i> ${v.garage || 'Impound'}</span>
        `;
        vehContainer.appendChild(item);
    });
}

function renderPlayerHouses(houses) {
    const container = document.getElementById('player-house-container');
    if (!container) return;

    if (!houses || houses.length === 0) {
        container.innerHTML = `<div class="placeholder-msg"><i class="fa-solid fa-house-user"></i><p>Dieser Charakter besitzt derzeit keine Immobilien.</p></div>`;
        return;
    }

    container.innerHTML = '';
    houses.forEach(h => {
        const item = document.createElement('div');
        item.className = 'vehicle-item';
        item.innerHTML = `
            <div>
                <span class="veh-name">${h.house || 'Immobilie'}</span>
            </div>
            <span class="veh-plate" style="color:#10b981; background:rgba(16,185,129,0.1); border-color:rgba(16,185,129,0.2);"><i class="fa-solid fa-key"></i> Besitzer</span>
        `;
        container.appendChild(item);
    });
}
