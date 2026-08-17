// Grow House UI controller

// DOM elements
const body = document.body;
const tabButtons = document.querySelectorAll('.nav-item');
const tabContents = document.querySelectorAll('.tab-content');
const closeBtn = document.getElementById('close-app');

// Stats Elements
const waterPct = document.getElementById('water-pct');
const waterBar = document.getElementById('water-bar');
const powerPct = document.getElementById('power-pct');
const powerBar = document.getElementById('power-bar');

const powerUsage = document.getElementById('power-usage');
const ventEff = document.getElementById('vent-eff');
const smellSuppression = document.getElementById('smell-suppression');
const autoWateringStatus = document.getElementById('auto-watering-status');

// Upgrade elements
const lvlLighting = document.getElementById('lvl-lighting');
const lvlVentilation = document.getElementById('lvl-ventilation');
const lvlWatering = document.getElementById('lvl-watering');

const buyLighting = document.getElementById('buy-lighting');
const buyVentilation = document.getElementById('buy-ventilation');
const buyWatering = document.getElementById('buy-watering');

// Refill buttons
const btnRefillWater = document.getElementById('refill-water');
const btnRefillPower = document.getElementById('refill-power');

// Initial tab switching logic
tabButtons.forEach(btn => {
    btn.addEventListener('click', () => {
        tabButtons.forEach(b => b.classList.remove('active'));
        tabContents.forEach(c => c.classList.remove('active'));

        btn.classList.add('active');
        const tabName = btn.getAttribute('data-tab');
        document.getElementById(`tab-${tabName}`).classList.add('active');
    });
});

// Close functionality
function closeUI() {
    body.style.display = 'none';
    fetch(`https://${GetParentResourceName()}/closeUI`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8'
        },
        body: JSON.stringify({})
    });
}

closeBtn.addEventListener('click', closeUI);
window.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
        closeUI();
    }
});

// Update UI state
function updateUI(data) {
    // Water & Power Refills
    waterPct.innerText = `${data.water}%`;
    waterBar.style.width = `${data.water}%`;
    powerPct.innerText = `${data.power}%`;
    powerBar.style.width = `${data.power}%`;

    // Calculate electrical load based on lighting level
    const currentLightingLvl = data.upgrades.lighting || 1;
    const kwLoad = currentLightingLvl === 1 ? '1.2 kW' : currentLightingLvl === 2 ? '2.5 kW' : '4.8 kW';
    powerUsage.innerText = kwLoad;

    // Ventilation Eff
    const currentVentLvl = data.upgrades.ventilation || 1;
    const ventNames = ['Basic Fans (Level 1)', 'Carbon Filter (Level 2)', 'Air Scrubber (Level 3)'];
    const smellSupps = ['35%', '75%', '99%'];
    ventEff.innerText = ventNames[currentVentLvl - 1] || 'Unknown';
    smellSuppression.innerText = smellSupps[currentVentLvl - 1] || '0%';

    // Watering system
    const currentWateringLvl = data.upgrades.watering || 1;
    const waterStatuses = ['Inaktiv (Manuell)', 'Drip Lines (Lvl 2)', 'Autom. Sprinkler (Lvl 3)'];
    autoWateringStatus.innerText = waterStatuses[currentWateringLvl - 1] || 'Unknown';

    // Upgrade Levels
    lvlLighting.innerText = `Level ${currentLightingLvl}`;
    lvlVentilation.innerText = `Level ${currentVentLvl}`;
    lvlWatering.innerText = `Level ${currentWateringLvl}`;

    // Badges Styling (Active levels)
    updateBadgeHighlight('lighting', currentLightingLvl);
    updateBadgeHighlight('ventilation', currentVentLvl);
    updateBadgeHighlight('watering', currentWateringLvl);

    // Disable upgrade button if maxed
    setupUpgradeButton(buyLighting, 'lighting', currentLightingLvl);
    setupUpgradeButton(buyVentilation, 'ventilation', currentVentLvl);
    setupUpgradeButton(buyWatering, 'watering', currentWateringLvl);
}

function updateBadgeHighlight(category, level) {
    for (let i = 1; i <= 3; i++) {
        const badge = document.getElementById(`badge-${category}-${i}`);
        if (badge) {
            if (i === level) {
                badge.classList.add('active');
            } else {
                badge.classList.remove('active');
            }
        }
    }
}

function setupUpgradeButton(button, type, currentLevel) {
    if (currentLevel >= 3) {
        button.innerText = 'MAX LEVEL';
        button.className = 'upgrade-btn maxed';
        button.disabled = true;
    } else {
        const costText = type === 'lighting' ? (currentLevel === 1 ? '15.000 €' : '35.000 €') :
                         type === 'ventilation' ? (currentLevel === 1 ? '12.000 €' : '25.000 €') :
                         (currentLevel === 1 ? '10.000 €' : '30.000 €');
        button.innerText = `Lvl ${currentLevel + 1} kaufen (${costText})`;
        button.className = 'upgrade-btn';
        button.disabled = false;
    }
}

// POST actions back to lua client
function postAction(endpoint, bodyData = {}) {
    fetch(`https://${GetParentResourceName()}/${endpoint}`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8'
        },
        body: JSON.stringify(bodyData)
    }).catch(err => console.log('Fetch ignorable cancel:', err));
}

btnRefillWater.addEventListener('click', () => postAction('refillWater'));
btnRefillPower.addEventListener('click', () => postAction('refillPower'));

buyLighting.addEventListener('click', () => postAction('buyUpgrade', { type: 'lighting' }));
buyVentilation.addEventListener('click', () => postAction('buyUpgrade', { type: 'ventilation' }));
buyWatering.addEventListener('click', () => postAction('buyUpgrade', { type: 'watering' }));

// Listen for messages
const laptopContainer = document.getElementById('laptop-container');
const plantContainer = document.getElementById('plant-container');
const plantCloseBtn = document.getElementById('close-plant-nui');

const plantSortLabel = document.getElementById('plant-sort-label');
const plantGenderStatus = document.getElementById('plant-gender-status');

const plantHealthPct = document.getElementById('plant-health-pct');
const plantHealthBar = document.getElementById('plant-health-bar');
const plantWaterPct = document.getElementById('plant-water-pct');
const plantWaterBar = document.getElementById('plant-water-bar');
const plantFoodPct = document.getElementById('plant-food-pct');
const plantFoodBar = document.getElementById('plant-food-bar');

const plantPestWarning = document.getElementById('plant-pest-warning');
const pestWarningText = document.getElementById('pest-warning-text');

// Plant actions
const actionWater = document.getElementById('action-water');
const actionFertilize = document.getElementById('action-fertilize');
const actionSpray = document.getElementById('action-spray');
const actionCutLeaves = document.getElementById('action-cut-leaves');
const actionClone = document.getElementById('action-clone');
const actionHarvest = document.getElementById('action-harvest');
const actionDestroy = document.getElementById('action-destroy');
const actionTestDisease = document.getElementById('action-test-disease');

let activePlantData = null;

// Close plant NUI
plantCloseBtn.addEventListener('click', closeUI);

// Plant Actions Event Listeners
actionWater.addEventListener('click', () => {
    postAction('plantAction', { action: 'water', plantId: activePlantData.id });
    closeUI();
});

actionFertilize.addEventListener('click', () => {
    postAction('plantAction', { action: 'fertilize', plantId: activePlantData.id });
    closeUI();
});

actionSpray.addEventListener('click', () => {
    postAction('plantAction', { action: 'spray', plantId: activePlantData.id });
    closeUI();
});

actionCutLeaves.addEventListener('click', () => {
    plantContainer.style.display = 'none';
    document.getElementById('leaf-cutting-game').style.display = 'flex';
    startGame();
});

actionClone.addEventListener('click', () => {
    postAction('plantAction', { action: 'clone', plantId: activePlantData.id });
    closeUI();
});

actionHarvest.addEventListener('click', () => {
    postAction('plantAction', { action: 'harvest', plantId: activePlantData.id });
    closeUI();
});

actionDestroy.addEventListener('click', () => {
    postAction('plantAction', { action: 'destroy', plantId: activePlantData.id });
    closeUI();
});

actionTestDisease.addEventListener('click', () => {
    postAction('plantAction', { action: 'testDisease', plantId: activePlantData.id });
    closeUI();
});

function updatePlantUI(data) {
    activePlantData = data;
    
    plantSortLabel.innerText = data.sortLabel;
    
    let genderLabel = data.gender === 'female' ? 'Weiblich' : 'Männlich';
    let isMaxStage = data.stage === data.maxStages;
    let statusText = isMaxStage ? 'Erntebereit' : `Wachsend (Stufe ${data.stage}/${data.maxStages})`;
    plantGenderStatus.innerText = `Geschlecht: ${genderLabel} | Status: ${statusText}`;
    
    // Stats
    plantHealthPct.innerText = `${data.health}%`;
    plantHealthBar.style.width = `${data.health}%`;
    
    plantWaterPct.innerText = `${data.water}%`;
    plantWaterBar.style.width = `${data.water}%`;
    
    plantFoodPct.innerText = `${data.food}%`;
    plantFoodBar.style.width = `${data.food}%`;
    
    // Pests & Protection
    if (!data.pests || data.pests === "") {
        // Healthy & Unprotected -> Show Spray Button
        plantPestWarning.style.display = 'none';
        actionSpray.style.display = 'flex';
        actionCutLeaves.style.display = 'none';
        actionSpray.innerHTML = '<i class="fa-solid fa-spray-can"></i> Schützen';
    } else if (data.pests === "protected") {
        // Protected -> Hide Spray, show Protected badge in label
        plantPestWarning.style.display = 'none';
        actionSpray.style.display = 'none';
        actionCutLeaves.style.display = 'none';
        plantGenderStatus.innerText += ' | (Geschützt)';
    } else {
        // Infested -> Hide Spray, show Cut Leaves
        plantPestWarning.style.display = 'flex';
        let pestName = data.pests === 'milben' ? 'Spinnmilben!' : 'Schimmel!';
        pestWarningText.innerText = `Befall: ${pestName}`;
        actionSpray.style.display = 'none';
        actionCutLeaves.style.display = 'flex';
    }
    
    // Harvest visibility
    if (isMaxStage) {
        actionHarvest.style.display = 'flex';
        actionClone.style.display = 'none';
    } else {
        actionHarvest.style.display = 'none';
        // Can only clone if healthy and not max stage and > stage 1
        if (data.stage > 1 && (!data.pests || data.pests === "" || data.pests === "protected")) {
            if (data.cloned === 1) {
                actionClone.style.display = 'flex';
                actionClone.disabled = true;
                actionClone.innerHTML = '<i class="fa-solid fa-clone"></i> Bereits geklont';
                actionClone.style.opacity = '0.5';
            } else {
                actionClone.style.display = 'flex';
                actionClone.disabled = false;
                actionClone.innerHTML = '<i class="fa-solid fa-clone"></i> Klonen';
                actionClone.style.opacity = '1.0';
            }
        } else {
            actionClone.style.display = 'none';
        }
    }

    // Genetics
    let genData = { yield: 1.0, speed: 1.0 };
    if (data.genetics) {
        try {
            genData = JSON.parse(data.genetics);
        } catch (e) {
            console.error("Failed to parse genetics", e);
        }
    }
    
    document.getElementById('genetics-yield').innerText = `${Math.round(genData.yield * 100)}%`;
    document.getElementById('genetics-speed').innerText = `${Math.round(genData.speed * 100)}%`;
}

window.addEventListener('message', (event) => {
    const appContainer = document.getElementById('app-container');
    if (event.data.action === 'open') {
        body.style.display = 'flex';
        if (laptopContainer) laptopContainer.style.display = 'flex';
        if (appContainer) appContainer.style.display = 'flex';
        plantContainer.style.display = 'none';
        updateUI(event.data.data);
    } else if (event.data.action === 'update') {
        updateUI(event.data.data);
    } else if (event.data.action === 'openPlant') {
        body.style.display = 'flex';
        if (laptopContainer) laptopContainer.style.display = 'none';
        if (appContainer) appContainer.style.display = 'none';
        plantContainer.style.display = 'block';
        updatePlantUI(event.data.data);
    } else if (event.data.action === 'close') {
        body.style.display = 'none';
    }
});

let leavesRemaining = 5;

function startGame() {
    // Spawn between 3 and 7 leaves randomly
    leavesRemaining = Math.floor(Math.random() * 5) + 3;
    const counter = document.getElementById('game-counter');
    counter.innerText = `Blätter übrig: ${leavesRemaining}`;
    counter.style.background = 'rgba(255, 204, 0, 0.15)';
    counter.style.color = '#ffcc00';
    
    const container = document.getElementById('leaves-container');
    container.innerHTML = '';
    
    // Generate random positions centered around the plant branches
    const leafPositions = [];
    for (let i = 0; i < leavesRemaining; i++) {
        const top = Math.floor(Math.random() * 30) + 20; // 20% to 50%
        const left = Math.floor(Math.random() * 36) + 26; // 26% to 62%
        const rot = Math.floor(Math.random() * 90) - 45; // -45deg to 45deg
        leafPositions.push({ top: `${top}%`, left: `${left}%`, rot: `${rot}deg` });
    }
    
    leafPositions.forEach((pos) => {
        const leaf = document.createElement('img');
        leaf.src = 'leaf.png';
        leaf.className = 'diseased-leaf';
        leaf.style.top = pos.top;
        leaf.style.left = pos.left;
        leaf.style.transform = `rotate(${pos.rot})`;
        
        leaf.addEventListener('click', () => {
            if (leaf.classList.contains('falling')) return;
            
            leaf.classList.add('falling');
            leavesRemaining--;
            counter.innerText = `Blätter übrig: ${leavesRemaining}`;
            
            if (leavesRemaining <= 0) {
                counter.innerText = 'Pflanze geheilt!';
                counter.style.background = 'rgba(0, 255, 102, 0.2)';
                counter.style.color = '#00ff66';
                
                setTimeout(() => {
                    document.getElementById('leaf-cutting-game').style.display = 'none';
                    postAction('plantAction', { action: 'cutLeaves', plantId: activePlantData.id });
                    closeUI();
                }, 1000);
            }
        });
        
        container.appendChild(leaf);
    });
}

document.getElementById('cancel-game-btn').addEventListener('click', () => {
    document.getElementById('leaf-cutting-game').style.display = 'none';
    plantContainer.style.display = 'block';
});

// --- CROSSBREED LAB LOGIC ---
const labContainer = document.getElementById('crossbreed-container');
const btnCloseLab = document.getElementById('close-lab-nui');
const slotA = document.getElementById('slot-a');
const slotB = document.getElementById('slot-b');
const btnFusion = document.getElementById('btn-fusion');
const seedModal = document.getElementById('seed-selection-modal');
const btnCloseSeedModal = document.getElementById('close-seed-modal');
const seedListContainer = document.getElementById('seed-list-container');
const fusionOverlay = document.getElementById('fusion-overlay');
const breedFocus = document.getElementById('breed-focus');

let availableSeeds = [];
let selectedSeedA = null;
let selectedSeedB = null;
let choosingSlot = null; // 'A' or 'B'

btnCloseLab.addEventListener('click', () => {
    closeUI();
});

btnCloseSeedModal.addEventListener('click', () => {
    seedModal.style.display = 'none';
});

slotA.addEventListener('click', () => {
    choosingSlot = 'A';
    openSeedSelection();
});

slotB.addEventListener('click', () => {
    choosingSlot = 'B';
    openSeedSelection();
});

function openSeedSelection() {
    seedListContainer.innerHTML = '';
    
    if (availableSeeds.length === 0) {
        seedListContainer.innerHTML = '<p style="color: #aaa; text-align: center; padding: 20px;">Keine Samen im Inventar gefunden.</p>';
    } else {
        availableSeeds.forEach(seed => {
            // Check if already selected in the other slot
            if ((choosingSlot === 'A' && selectedSeedB && selectedSeedB.slot === seed.slot) ||
                (choosingSlot === 'B' && selectedSeedA && selectedSeedA.slot === seed.slot)) {
                return; // Skip this seed
            }
            
            const div = document.createElement('div');
            div.className = 'seed-item';
            div.innerHTML = `
                <div class="seed-info">
                    <h4>${seed.label} <span style="font-size: 0.8rem; color: #888;">(Gen ${seed.gen || 1})</span></h4>
                    <div class="seed-stats">
                        <span>Ertrag: <strong>${Math.round((seed.yield||0.5) * 100)}%</strong></span>
                        <span>Wachstum: <strong>${Math.round((seed.speed||0.5) * 100)}%</strong></span>
                        <span>Immunität: <strong>${Math.round((seed.immunity||0.5) * 100)}%</strong></span>
                        <span>THC: <strong>${seed.thc || 10}%</strong></span>
                        <span style="color: #ff6b6b;">Durst: <strong>${Math.round((seed.thirst||1.0) * 100)}%</strong></span>
                    </div>
                </div>
                <i class="fa-solid fa-chevron-right" style="color: #aaa;"></i>
            `;
            
            div.addEventListener('click', () => {
                selectSeed(seed);
            });
            
            seedListContainer.appendChild(div);
        });
    }
    
    seedModal.style.display = 'flex';
}

function selectSeed(seed) {
    seedModal.style.display = 'none';
    
    if (choosingSlot === 'A') {
        selectedSeedA = seed;
        slotA.classList.add('filled');
        slotA.innerHTML = `
            <i class="fa-solid fa-leaf"></i>
            <span>${seed.label}</span>
            <small style="color: #4a5c4a; font-size: 0.7rem; margin-top: 5px;">Gen ${seed.gen || 1} | THC ${seed.thc || 10}%</small>
        `;
    } else {
        selectedSeedB = seed;
        slotB.classList.add('filled');
        slotB.innerHTML = `
            <i class="fa-solid fa-leaf"></i>
            <span>${seed.label}</span>
            <small style="color: #4a5c4a; font-size: 0.7rem; margin-top: 5px;">Gen ${seed.gen || 1} | THC ${seed.thc || 10}%</small>
        `;
    }
    
    checkFusionReady();
}

function checkFusionReady() {
    const connector = document.getElementById('fusion-connector');
    if (selectedSeedA && selectedSeedB) {
        btnFusion.disabled = false;
        if (connector) connector.classList.add('active');
    } else {
        btnFusion.disabled = true;
        if (connector) connector.classList.remove('active');
    }
}

function resetLab() {
    selectedSeedA = null;
    selectedSeedB = null;
    slotA.classList.remove('filled');
    slotB.classList.remove('filled');
    slotA.innerHTML = '<i class="fa-solid fa-seedling"></i><span>Samen A wählen</span>';
    slotB.innerHTML = '<i class="fa-solid fa-seedling"></i><span>Samen B wählen</span>';
    btnFusion.disabled = true;
    breedFocus.value = 'none';
    fusionOverlay.style.display = 'none';
}

btnFusion.addEventListener('click', () => {
    if (!selectedSeedA || !selectedSeedB) return;
    
    // Play Animation
    fusionOverlay.style.display = 'flex';
    
    setTimeout(() => {
        postAction('crossbreedSeeds', {
            slotA: selectedSeedA.slot,
            slotB: selectedSeedB.slot,
            focus: breedFocus.value
        });
        
        setTimeout(() => {
            closeUI();
        }, 1000); // Close after showing epicness briefly
    }, 3000);
});

// Intercept message listener to handle openCrossbreed
const originalListener = window.onmessage;
window.addEventListener('message', (event) => {
    if (event.data.action === 'openCrossbreed') {
        body.style.display = 'flex';
        plantContainer.style.display = 'none';
        if (document.getElementById('app-container')) document.getElementById('app-container').style.display = 'none';
        if (document.getElementById('laptop-container')) document.getElementById('laptop-container').style.display = 'none';
        
        labContainer.style.display = 'block';
        availableSeeds = event.data.seeds || [];
        resetLab();
    } else if (event.data.action === 'close') {
        labContainer.style.display = 'none';
        seedModal.style.display = 'none';
        fusionOverlay.style.display = 'none';
    }
});
