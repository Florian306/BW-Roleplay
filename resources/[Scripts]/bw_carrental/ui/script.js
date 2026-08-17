const app = document.getElementById('app');
const closeBtn = document.getElementById('close-btn');
const locationName = document.getElementById('location-name');
const vehicleList = document.getElementById('vehicle-list');

let currentLocationId = null;

// Listen for messages from Lua
window.addEventListener('message', function(event) {
    const data = event.data;
    if (data.action === 'open') {
        currentLocationId = data.locId;
        locationName.textContent = data.title;
        renderVehicles(data.vehicles);
        app.classList.remove('hidden');
    }
});

// Render vehicle cards
function renderVehicles(vehicles) {
    vehicleList.innerHTML = '';
    vehicles.forEach((veh, index) => {
        const card = document.createElement('div');
        card.className = 'vehicle-card';
        card.innerHTML = `
            <div class="veh-info">
                <h3>${veh.label}</h3>
                <p>Modell: ${veh.model.toUpperCase()}</p>
            </div>
            <div class="veh-pricing">
                <div class="price-item">
                    <span class="price-label">Miete</span>
                    <span class="price-value rent">€${veh.price}</span>
                </div>
                <div class="price-item">
                    <span class="price-label">Kaution</span>
                    <span class="price-value deposit">€${veh.deposit}</span>
                </div>
            </div>
            <button class="rent-btn" onclick="rentVehicle(${index + 1})">Fahrzeug Mieten</button>
        `;
        vehicleList.appendChild(card);
    });
}

// Rent function
window.rentVehicle = function(index) {
    fetch(`https://${GetParentResourceName()}/rentVehicle`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({
            locId: currentLocationId,
            vehIndex: index
        })
    }).then(resp => resp.json()).then(resp => {
        closeUI();
    });
}

// Close function
function closeUI() {
    app.classList.add('hidden');
    fetch(`https://${GetParentResourceName()}/closeUI`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({})
    });
}

closeBtn.addEventListener('click', closeUI);

// Close on Escape key
document.addEventListener('keyup', function(event) {
    if (event.key === "Escape") {
        closeUI();
    }
});
