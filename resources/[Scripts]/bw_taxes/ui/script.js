let krankenAktiv = false;
let fahrzeugeData = [];

window.addEventListener('message', function(event) {
    const data = event.data;
    if (data.action === 'open') {
        document.body.style.display = 'flex';
        
        // Kosten setzen
        document.getElementById('health-cost').innerText = `${data.kostenKranken} €`;
        document.getElementById('vehicle-cost').innerText = `${data.kostenFahrzeug} €`;
        
        // Krankenversicherungs-Status setzen
        krankenAktiv = data.krankenStatus;
        updateHealthCard();
        
        // Fahrzeugliste aufbauen
        fahrzeugeData = data.fahrzeuge;
        renderVehicles();
    }
});

// Health Insurance UI aktualisieren
function updateHealthCard() {
    const desc = document.getElementById('health-desc');
    const btn = document.getElementById('health-toggle-btn');
    
    if (krankenAktiv) {
        desc.innerText = 'Status: Versichert';
        desc.className = 'status-desc status-active';
        btn.innerText = 'Kündigen';
        btn.className = 'btn btn-danger';
    } else {
        desc.innerText = 'Status: Nicht versichert';
        desc.className = 'status-desc status-inactive';
        btn.innerText = 'Abschließen';
        btn.className = 'btn btn-primary';
    }
}

// Fahrzeugliste rendern
function renderVehicles() {
    const list = document.getElementById('vehicle-list');
    list.innerHTML = '';
    
    if (fahrzeugeData.length === 0) {
        list.innerHTML = '<div class="no-vehicles">Du besitzt aktuell keine angemeldeten Fahrzeuge.</div>';
        return;
    }
    
    fahrzeugeData.forEach((veh, index) => {
        const item = document.createElement('div');
        item.className = 'vehicle-item';
        
        const isInsured = veh.insured;
        const btnClass = isInsured ? 'btn btn-danger' : 'btn btn-primary';
        const btnText = isInsured ? 'Kündigen' : 'Versichern';
        
        item.innerHTML = `
            <div class="veh-icon">
                <i class="fas fa-car"></i>
            </div>
            <div class="veh-details">
                <div class="veh-name">${veh.label}</div>
                <div class="veh-plate">${veh.plate}</div>
            </div>
            <div class="veh-action">
                <button class="btn ${btnClass}" onclick="toggleVehicle(${index})">${btnText}</button>
            </div>
        `;
        list.appendChild(item);
    });
}

// Krankenversicherung abschließen/kündigen
document.getElementById('health-toggle-btn').addEventListener('click', function() {
    krankenAktiv = !krankenAktiv;
    updateHealthCard();
    
    fetch(`https://${GetParentResourceName()}/toggleKranken`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({
            state: krankenAktiv
        })
    });
});

// Fahrzeugversicherung abschließen/kündigen
window.toggleVehicle = function(index) {
    const veh = fahrzeugeData[index];
    veh.insured = !veh.insured;
    
    renderVehicles();
    
    fetch(`https://${GetParentResourceName()}/toggleFahrzeug`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({
            plate: veh.plate,
            state: veh.insured
        })
    });
};

// Schließen
function closeUI() {
    document.body.style.display = 'none';
    fetch(`https://${GetParentResourceName()}/close`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({})
    });
}

document.getElementById('close-btn').addEventListener('click', closeUI);

window.addEventListener('keydown', function(event) {
    if (event.key === 'Escape') {
        closeUI();
    }
});
