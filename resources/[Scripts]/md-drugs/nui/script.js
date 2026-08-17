let data = {
    item: '',
    amount: 1,
    marketPrice: 1,
    tolerance: 1.0
};

const body = document.querySelector('body');
const negotiationContainer = document.getElementById('negotiation-container');
const slider = document.getElementById('price-slider');
const pricePerGramDisplay = document.getElementById('price-per-gram-display');
const totalPriceDisplay = document.getElementById('total-price-display');
const chancePercentage = document.getElementById('chance-percentage');
const chanceBar = document.getElementById('chance-bar');

const drugName = document.getElementById('drug-name');
const drugAmount = document.getElementById('drug-amount');
const marketPrice = document.getElementById('market-price');

const offerBtn = document.getElementById('offer-btn');
const cancelBtn = document.getElementById('cancel-btn');

window.addEventListener('message', (event) => {
    if (event.data.action === 'open') {
        data = event.data.data;
        
        if (deliveryContainer) deliveryContainer.style.display = 'none';
        if (stoveContainer) stoveContainer.style.display = 'none';
        if (negotiationContainer) negotiationContainer.style.display = 'block';

        // Populate UI
        drugName.textContent = data.itemLabel;
        drugAmount.textContent = data.amount + 'g';
        marketPrice.textContent = data.marketPrice + ' €/g';

        // Configure slider
        slider.min = Math.floor(data.marketPrice * 0.2); // allow lowballing
        slider.max = Math.max(Math.floor(data.marketPrice * 3.5), 100); // allow big markups
        slider.value = data.marketPrice; // default to market price

        body.style.display = 'flex';
        updateCalculation();
    }
});

function calculateChance(playerPrice) {
    const ratio = playerPrice / data.marketPrice;
    const adjustedRatio = ratio / data.tolerance;
    
    if (adjustedRatio <= 1.0) return 100;
    if (adjustedRatio <= 1.2) return 75;
    if (adjustedRatio <= 1.5) return 45;
    return 15;
}

function updateCalculation() {
    const value = parseInt(slider.value);
    pricePerGramDisplay.textContent = value.toLocaleString() + ' €';
    
    const total = value * data.amount;
    totalPriceDisplay.textContent = total.toLocaleString() + ' €';

    const chance = calculateChance(value);
    chancePercentage.textContent = chance + '%';
    chanceBar.style.width = chance + '%';

    // Reset color classes
    chancePercentage.className = 'stat-value';
    chanceBar.className = 'chance-bar-fill';

    if (chance === 100) {
        chancePercentage.classList.add('chance-high');
        chanceBar.classList.add('chance-high-bg');
    } else if (chance === 75) {
        chancePercentage.classList.add('chance-medium');
        chanceBar.classList.add('chance-medium-bg');
    } else if (chance === 45) {
        chancePercentage.classList.add('chance-low');
        chanceBar.classList.add('chance-low-bg');
    } else {
        chancePercentage.classList.add('chance-poor');
        chanceBar.classList.add('chance-poor-bg');
    }
}

slider.addEventListener('input', updateCalculation);

offerBtn.addEventListener('click', () => {
    body.style.display = 'none';
    fetch(`https://${GetParentResourceName()}/submitOffer`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ price: parseInt(slider.value) })
    });
});

cancelBtn.addEventListener('click', () => {
    body.style.display = 'none';
    fetch(`https://${GetParentResourceName()}/cancelOffer`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
});

// --- Delivery Logic ---
let delData = {
    itemLabel: '',
    orderAmount: 100,
    deliveredAmount: 0,
    inventoryAmount: 0,
    totalPrice: 0,
    timeLeft: ''
};

const deliveryContainer = document.getElementById('delivery-container');
const delDrugName = document.getElementById('del-drug-name');
const delRequired = document.getElementById('del-required');
const delTime = document.getElementById('del-time');
const delReward = document.getElementById('del-reward');
const delAmountDisplay = document.getElementById('del-amount-display');
const delSlider = document.getElementById('del-slider');
const delProgressBar = document.getElementById('del-progress-bar');

const delSubmitBtn = document.getElementById('del-submit-btn');
const delCancelBtn = document.getElementById('del-cancel-btn');

window.addEventListener('message', (event) => {
    if (event.data.action === 'openDelivery') {
        delData = event.data.data;
        
        document.getElementById('negotiation-container').style.display = 'none';
        deliveryContainer.style.display = 'block';
        body.style.display = 'flex';
        
        delDrugName.textContent = delData.itemLabel;
        delTime.textContent = delData.timeLeft;
        delReward.textContent = delData.totalPrice.toLocaleString() + ' €';
        
        const remaining = delData.orderAmount - delData.deliveredAmount;
        const maxGive = Math.min(remaining, delData.inventoryAmount);
        
        delRequired.textContent = delData.deliveredAmount + ' / ' + delData.orderAmount;
        
        delSlider.min = 1;
        delSlider.max = Math.max(1, maxGive);
        delSlider.value = maxGive;
        
        if (maxGive <= 0) {
            delSubmitBtn.disabled = true;
            delSubmitBtn.style.opacity = '0.5';
        } else {
            delSubmitBtn.disabled = false;
            delSubmitBtn.style.opacity = '1';
        }

        updateDeliveryCalculation();
    }
});

function updateDeliveryCalculation() {
    const value = parseInt(delSlider.value) || 0;
    const remaining = delData.orderAmount - delData.deliveredAmount;
    const actualGive = Math.min(value, remaining);
    
    delAmountDisplay.textContent = actualGive;
    
    const newDelivered = delData.deliveredAmount + actualGive;
    const percent = Math.min(100, Math.floor((newDelivered / delData.orderAmount) * 100));
    
    delProgressBar.style.width = percent + '%';
    
    delProgressBar.className = 'chance-bar-fill';
    if (percent < 33) {
        delProgressBar.classList.add('chance-poor-bg');
    } else if (percent < 66) {
        delProgressBar.classList.add('chance-medium-bg');
    } else {
        delProgressBar.classList.add('chance-high-bg');
    }
}

if (delSlider) {
    delSlider.addEventListener('input', updateDeliveryCalculation);
}

if (delSubmitBtn) {
    delSubmitBtn.addEventListener('click', () => {
        if (delSubmitBtn.disabled) return;
        body.style.display = 'none';
        deliveryContainer.style.display = 'none';
        fetch(`https://${GetParentResourceName()}/submitDelivery`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ amount: parseInt(delSlider.value) })
        });
    });
}

if (delCancelBtn) {
    delCancelBtn.addEventListener('click', () => {
        body.style.display = 'none';
        deliveryContainer.style.display = 'none';
        fetch(`https://${GetParentResourceName()}/cancelDelivery`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({})
        });
    });
}


// Key listeners for Enter & Escape
document.addEventListener('keydown', (event) => {
    if (body.style.display === 'flex') {
        const isDelivery = deliveryContainer && deliveryContainer.style.display === 'flex';
        const isStove = stoveContainer && stoveContainer.style.display === 'flex';
        if (event.key === 'Enter') {
            if (isStove) {
                if (stoveFinishBtn && !stoveFinishBtn.disabled) stoveFinishBtn.click();
            } else if (isDelivery) {
                if (delSubmitBtn) delSubmitBtn.click();
            } else {
                if (offerBtn) offerBtn.click();
            }
        } else if (event.key === 'Escape') {
            if (isStove) {
                if (stoveCancelBtn) stoveCancelBtn.click();
            } else if (isDelivery) {
                if (delCancelBtn) delCancelBtn.click();
            } else {
                if (cancelBtn) cancelBtn.click();
            }
        }
    }
});

// =====================================
// CRACK STOVE / COOKER LOGIC WITH AUDIO & MINIGAMES
// =====================================

// Web Audio API Synthesizer for NUI sound effects without assets
const audioCtx = new (window.AudioContext || window.webkitAudioContext)();

function playSound(type) {
    if (audioCtx.state === 'suspended') {
        audioCtx.resume();
    }
    const now = audioCtx.currentTime;
    if (type === 'click') {
        const osc = audioCtx.createOscillator();
        const gain = audioCtx.createGain();
        osc.type = 'sine';
        osc.frequency.setValueAtTime(800, now);
        osc.frequency.exponentialRampToValueAtTime(200, now + 0.04);
        gain.gain.setValueAtTime(0.3, now);
        gain.gain.exponentialRampToValueAtTime(0.01, now + 0.04);
        osc.connect(gain);
        gain.connect(audioCtx.destination);
        osc.start(now);
        osc.stop(now + 0.04);
    } else if (type === 'hiss' || type === 'hissLong') {
        const duration = type === 'hissLong' ? 1.5 : 0.3;
        const bufferSize = audioCtx.sampleRate * duration;
        const buffer = audioCtx.createBuffer(1, bufferSize, audioCtx.sampleRate);
        const data = buffer.getChannelData(0);
        for (let i = 0; i < bufferSize; i++) data[i] = Math.random() * 2 - 1;
        const noise = audioCtx.createBufferSource();
        noise.buffer = buffer;
        const filter = audioCtx.createBiquadFilter();
        filter.type = 'highpass';
        filter.frequency.value = 1200;
        const gain = audioCtx.createGain();
        gain.gain.setValueAtTime(0.35, now);
        gain.gain.exponentialRampToValueAtTime(0.001, now + duration);
        noise.connect(filter);
        filter.connect(gain);
        gain.connect(audioCtx.destination);
        noise.start(now);
    } else if (type === 'alarm') {
        const osc = audioCtx.createOscillator();
        const gain = audioCtx.createGain();
        osc.type = 'sawtooth';
        osc.frequency.setValueAtTime(1100, now);
        osc.frequency.setValueAtTime(750, now + 0.08);
        gain.gain.setValueAtTime(0.25, now);
        gain.gain.exponentialRampToValueAtTime(0.01, now + 0.15);
        osc.connect(gain);
        gain.connect(audioCtx.destination);
        osc.start(now);
        osc.stop(now + 0.15);
    } else if (type === 'explode') {
        // Explosions-Boom Synthesizer
        const osc = audioCtx.createOscillator();
        const gain = audioCtx.createGain();
        osc.type = 'triangle';
        osc.frequency.setValueAtTime(150, now);
        osc.frequency.exponentialRampToValueAtTime(20, now + 0.8);
        gain.gain.setValueAtTime(1.0, now);
        gain.gain.exponentialRampToValueAtTime(0.001, now + 0.8);
        osc.connect(gain);
        gain.connect(audioCtx.destination);
        osc.start(now);
        osc.stop(now + 0.8);

        // Noise burst for explosion
        const bufSize = audioCtx.sampleRate * 0.6;
        const buf = audioCtx.createBuffer(1, bufSize, audioCtx.sampleRate);
        const d = buf.getChannelData(0);
        for (let i = 0; i < bufSize; i++) d[i] = Math.random() * 2 - 1;
        const noise = audioCtx.createBufferSource();
        noise.buffer = buf;
        const nGain = audioCtx.createGain();
        nGain.gain.setValueAtTime(0.6, now);
        nGain.gain.exponentialRampToValueAtTime(0.001, now + 0.6);
        noise.connect(nGain);
        nGain.connect(audioCtx.destination);
        noise.start(now);
    }
}

const stoveContainer = document.getElementById('stove-container');
const stoveStatusDot = document.getElementById('stove-status-dot');
const stoveStatusText = document.getElementById('stove-status-text');
const stoveTempValue = document.getElementById('stove-temp-value');
const stoveTempBar = document.getElementById('stove-temp-bar');
const stoveHeatDisplay = document.getElementById('stove-heat-display');
const stovePowerBtn = document.getElementById('stove-power-btn');
const stoveAddIngredientsBtn = document.getElementById('stove-add-ingredients-btn');
const cookSpinner = document.getElementById('cook-spinner');
const stoveCookProgressText = document.getElementById('stove-cook-progress-text');
const stoveCookProgressBar = document.getElementById('stove-cook-progress-bar');
const stoveCancelBtn = document.getElementById('stove-cancel-btn');
const stoveFinishBtn = document.getElementById('stove-finish-btn');

const preset0 = document.getElementById('preset-0');
const preset40 = document.getElementById('preset-40');
const preset65 = document.getElementById('preset-65');
const preset100 = document.getElementById('preset-100');
const heatMinusBtn = document.getElementById('heat-minus-btn');
const heatPlusBtn = document.getElementById('heat-plus-btn');

const cokeMinusBtn = document.getElementById('coke-minus-btn');
const cokePlusBtn = document.getElementById('coke-plus-btn');
const sodaMinusBtn = document.getElementById('soda-minus-btn');
const sodaPlusBtn = document.getElementById('soda-plus-btn');
const cokeAmountDisplay = document.getElementById('coke-amount-display');
const sodaAmountDisplay = document.getElementById('soda-amount-display');
const ovenDoorBtn = document.getElementById('oven-door-btn');
const ovenDoorHatch = document.getElementById('oven-door-hatch');
const ovenCoils = document.getElementById('oven-coils');
const doorIcon = document.getElementById('door-icon');
const doorWindowGlass = document.getElementById('door-window-glass');
const ovenPot = document.getElementById('oven-pot-visual');

const emergencyBtn = document.getElementById('emergency-btn');
const pressureVal = document.getElementById('pressure-val-num');
const pressureBar = document.getElementById('pressure-bar');
const valveBtn = document.getElementById('valve-btn');
const coolBtn = document.getElementById('cool-btn');
const stirBtn = document.getElementById('stir-btn');
const stirIcon = document.getElementById('stir-icon');
const catalystBtn = document.getElementById('catalyst-btn');

let catalystUsed = false;

let stovePower = false;
let stoveTemp = 20.0;
let stoveHeatSetting = 0;
let stovePressure = 0.0; // 0 - 100 PSI
let lastStirTime = 0; // timestamp
let needStirWarning = false;

let ingredientsAdded = false;
let cookProgress = 0.0;
let stoveInterval = null;
let overheatCooldown = false;
let currentStoveData = null;
let isDoorOpen = false;

let cokeAmount = 2;
let sodaAmount = 1;
let currentSmokeState = null;

function setHeatSetting(val) {
    playSound('click');
    stoveHeatSetting = Math.max(0, Math.min(100, val));
    if (stoveHeatDisplay) stoveHeatDisplay.textContent = stoveHeatSetting + '%';

    [preset0, preset40, preset65, preset100].forEach(btn => {
        if (btn) {
            const heatVal = parseInt(btn.getAttribute('data-heat'));
            btn.classList.toggle('active', heatVal === stoveHeatSetting);
        }
    });
}

[preset0, preset40, preset65, preset100].forEach(btn => {
    if (btn) btn.addEventListener('click', () => { if (stovePower) setHeatSetting(parseInt(btn.getAttribute('data-heat'))); });
});

if (heatMinusBtn) heatMinusBtn.addEventListener('click', () => { setHeatSetting(stoveHeatSetting - 5); });
if (heatPlusBtn) heatPlusBtn.addEventListener('click', () => { setHeatSetting(stoveHeatSetting + 5); });

function updateAmountsDisplay() {
    if (cokeAmountDisplay) cokeAmountDisplay.textContent = cokeAmount + 'g';
    if (sodaAmountDisplay) sodaAmountDisplay.textContent = sodaAmount + 'g';
}

if (cokeMinusBtn) cokeMinusBtn.addEventListener('click', () => { playSound('click'); if (cokeAmount > 1) { cokeAmount--; updateAmountsDisplay(); } });
if (cokePlusBtn) cokePlusBtn.addEventListener('click', () => { playSound('click'); if (cokeAmount < 5) { cokeAmount++; updateAmountsDisplay(); } });
if (sodaMinusBtn) sodaMinusBtn.addEventListener('click', () => { playSound('click'); if (sodaAmount > 1) { sodaAmount--; updateAmountsDisplay(); } });
if (sodaPlusBtn) sodaPlusBtn.addEventListener('click', () => { playSound('click'); if (sodaAmount < 5) { sodaAmount++; updateAmountsDisplay(); } });

if (ovenDoorBtn) {
    ovenDoorBtn.addEventListener('click', () => {
        if (!stovePower) return;
        playSound('hiss');
        isDoorOpen = !isDoorOpen;
        if (ovenDoorHatch) ovenDoorHatch.classList.toggle('door-open', isDoorOpen);
        ovenDoorBtn.classList.toggle('door-open-state', isDoorOpen);
        if (doorIcon) doorIcon.className = isDoorOpen ? 'fa-solid fa-door-open' : 'fa-solid fa-door-closed';
    });
}

if (valveBtn) {
    valveBtn.addEventListener('click', () => {
        if (!stovePower) return;
        playSound('hissLong');
        stovePressure = Math.max(0, stovePressure - 35);
    });
}

if (coolBtn) {
    coolBtn.addEventListener('click', () => {
        if (!stovePower) return;
        playSound('hissLong');
        stoveTemp = Math.max(20.0, stoveTemp - 40.0);
    });
}

if (stirBtn) {
    stirBtn.addEventListener('click', () => {
        if (!ingredientsAdded) return;
        playSound('click');
        lastStirTime = Date.now();
        needStirWarning = false;
        if (stirIcon) {
            stirIcon.classList.add('stir-spinning');
            setTimeout(() => stirIcon.classList.remove('stir-spinning'), 800);
        }
    });
}

if (catalystBtn) {
    catalystBtn.addEventListener('click', () => {
        if (!ingredientsAdded || catalystUsed || catalystBtn.disabled) return;
        playSound('click');
        catalystUsed = true;
        cookProgress = Math.min(100.0, cookProgress + 15.0);
        catalystBtn.disabled = true;
        catalystBtn.classList.remove('catalyst-active');
    });
}

if (emergencyBtn) {
    emergencyBtn.addEventListener('click', () => {
        playSound('alarm');
        // NOT-AUS: instant shutdown
        stovePower = false;
        stoveHeatSetting = 0;
        stovePressure = 0;
        if (stoveHeatDisplay) stoveHeatDisplay.textContent = '0%';
        stopSmoke();
        stovePowerBtn.className = 'round-btn power-btn';
        if (heatMinusBtn) heatMinusBtn.disabled = true;
        if (heatPlusBtn) heatPlusBtn.disabled = true;
        if (valveBtn) valveBtn.disabled = true;
        if (stirBtn) stirBtn.disabled = true;
    });
}

function triggerSmoke(color) {
    if (currentSmokeState === color) return;
    currentSmokeState = color;
    fetch(`https://${GetParentResourceName()}/stoveSmoke`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ color: color, index: currentStoveData ? currentStoveData.index : 1 })
    });
}

function stopSmoke() {
    if (currentSmokeState) {
        currentSmokeState = null;
        fetch(`https://${GetParentResourceName()}/stoveSmokeStop`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ index: currentStoveData ? currentStoveData.index : 1 })
        });
    }
}

function resetStoveState() {
    stopSmoke();
    if (stoveInterval) clearInterval(stoveInterval);
    stoveInterval = null;
    stovePower = false;
    stoveTemp = 20.0;
    stoveHeatSetting = 0;
    stovePressure = 0.0;
    lastStirTime = 0;
    needStirWarning = false;

    catalystUsed = false;
    ingredientsAdded = false;
    cookProgress = 0.0;
    overheatCooldown = false;
    isDoorOpen = false;

    if (ovenDoorHatch) { ovenDoorHatch.classList.remove('door-open'); }
    if (ovenDoorBtn) { ovenDoorBtn.disabled = true; ovenDoorBtn.classList.remove('door-open-state'); }
    if (doorIcon) doorIcon.className = 'fa-solid fa-door-closed';
    if (ovenCoils) ovenCoils.className = 'oven-grill';
    if (doorWindowGlass) doorWindowGlass.classList.remove('glowing');
    if (ovenPot) { ovenPot.style.display = 'none'; ovenPot.classList.remove('cooking'); }

    if (stoveStatusDot) stoveStatusDot.className = 'stove-status-indicator s-off';
    if (stoveStatusText) stoveStatusText.textContent = 'SYSTEM OFFLINE';
    if (stoveTempValue) stoveTempValue.textContent = '20';
    if (stoveTempBar) { stoveTempBar.style.width = '7%'; stoveTempBar.className = 'temp-track-fill'; }
    if (stoveHeatDisplay) stoveHeatDisplay.textContent = '0%';

    if (pressureVal) { pressureVal.textContent = '0'; }
    if (pressureBar) { pressureBar.style.width = '0%'; pressureBar.className = 'pressure-fill'; }
    if (valveBtn) valveBtn.disabled = true;
    if (coolBtn) coolBtn.disabled = true;
    if (stirBtn) stirBtn.disabled = true;
    if (catalystBtn) { catalystBtn.disabled = true; catalystBtn.classList.remove('catalyst-active'); }

    if (heatMinusBtn) heatMinusBtn.disabled = true;
    if (heatPlusBtn) heatPlusBtn.disabled = true;

    cokeAmount = 2; sodaAmount = 1;
    if (cokeMinusBtn) cokeMinusBtn.disabled = true;
    if (cokePlusBtn) cokePlusBtn.disabled = true;
    if (sodaMinusBtn) sodaMinusBtn.disabled = true;
    if (sodaPlusBtn) sodaPlusBtn.disabled = true;
    updateAmountsDisplay();

    if (stovePowerBtn) { stovePowerBtn.className = 'round-btn power-btn'; }
    if (stoveAddIngredientsBtn) { stoveAddIngredientsBtn.disabled = true; stoveAddIngredientsBtn.innerHTML = '<i class="fa-solid fa-fire-flame-curved"></i>'; }
    if (cookSpinner) cookSpinner.style.display = 'none';
    if (stoveCookProgressText) stoveCookProgressText.textContent = '0%';
    if (stoveCookProgressBar) stoveCookProgressBar.style.width = '0%';
    if (stoveFinishBtn) stoveFinishBtn.disabled = true;

    [preset0, preset40, preset65, preset100].forEach(btn => { if (btn) btn.classList.remove('active'); });
    if (preset0) preset0.classList.add('active');
}

function updateStoveLoop() {
    if (!stovePower) {
        if (stoveTemp > 20.0) stoveTemp = Math.max(20.0, stoveTemp - 2.5);
        if (stovePressure > 0) stovePressure = Math.max(0, stovePressure - 2.0);
        if (ovenCoils) ovenCoils.className = 'oven-grill';
        if (doorWindowGlass) doorWindowGlass.classList.remove('glowing');
    } else {
        const targetIncrease = (stoveHeatSetting / 100.0) * 8.0;
        const coolingLoss = ((stoveTemp - 20.0) / 300.0) * 3.5;
        stoveTemp = Math.min(300.0, Math.max(20.0, stoveTemp + targetIncrease - coolingLoss));

        // Pressure increases with heat
        if (stoveTemp > 100) {
            const pressInc = ((stoveTemp - 100) / 200.0) * 1.8;
            stovePressure = Math.min(100, stovePressure + pressInc);
        } else {
            stovePressure = Math.max(0, stovePressure - 1.0);
        }

        if (ovenCoils) {
            if (stoveTemp >= 250) {
                ovenCoils.className = 'oven-grill heat-overheat';
            } else if (stoveTemp > 40) {
                ovenCoils.className = 'oven-grill heat-on';
            } else {
                ovenCoils.className = 'oven-grill';
            }
        }
        if (doorWindowGlass) doorWindowGlass.classList.toggle('glowing', stoveTemp > 100);
    }

    const roundedTemp = Math.round(stoveTemp);
    if (stoveTempValue) stoveTempValue.textContent = roundedTemp;

    const tempPercent = Math.min(100, Math.max(7, (stoveTemp / 300.0) * 100));
    if (stoveTempBar) {
        stoveTempBar.style.width = tempPercent + '%';
        if (roundedTemp >= 250) stoveTempBar.className = 'temp-track-fill t-danger';
        else if (roundedTemp >= 180) stoveTempBar.className = 'temp-track-fill t-optimal';
        else if (stovePower) stoveTempBar.className = 'temp-track-fill t-heating';
        else stoveTempBar.className = 'temp-track-fill';
    }

    // Pressure Meter UI Update
    const roundPressure = Math.round(stovePressure);
    if (pressureVal) {
        pressureVal.textContent = roundPressure;
    }
    if (pressureBar) {
        pressureBar.style.width = roundPressure + '%';
        if (roundPressure > 80) pressureBar.className = 'pressure-fill p-fill-danger';
        else if (roundPressure > 55) pressureBar.className = 'pressure-fill p-fill-high';
        else pressureBar.className = 'pressure-fill';
    }
    if (valveBtn) valveBtn.disabled = !stovePower;

    // Warning audio if pressure or temp is critical
    if (roundPressure > 85 || roundedTemp >= 250) {
        playSound('alarm');
    }

    // High Pressure & Explosion Check
    if (roundPressure >= 100) {
        playSound('explode');
        if (stoveStatusDot) stoveStatusDot.className = 'stove-status-indicator s-danger';
        if (stoveStatusText) stoveStatusText.textContent = 'EXPLODIRT!';
        
        fetch(`https://${GetParentResourceName()}/stoveExplode`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ index: currentStoveData ? currentStoveData.index : 1 })
        });

        body.style.display = 'none';
        stoveContainer.style.display = 'none';
        resetStoveState();
        return;
    } else if (roundedTemp >= 250 || roundPressure > 85) {
        if (stoveStatusDot) stoveStatusDot.className = 'stove-status-indicator s-danger';
        if (stoveStatusText) stoveStatusText.textContent = roundPressure > 85 ? 'DRUCK KRITISCH!' : 'ÜBERHITZUNG';
        triggerSmoke('yellow');
        if (!overheatCooldown) {
            overheatCooldown = true;
            fetch(`https://${GetParentResourceName()}/stoveOverheat`, {
                method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({})
            });
            setTimeout(() => { overheatCooldown = false; }, 4000);
        }
    } else if (roundedTemp >= 180 && roundedTemp <= 220 && stovePower) {
        if (stoveStatusDot) stoveStatusDot.className = 'stove-status-indicator s-optimal';
        if (stoveStatusText) stoveStatusText.textContent = 'OPTIMAL';
        if (ingredientsAdded) triggerSmoke('white');
    } else if (stovePower) {
        if (stoveStatusDot) stoveStatusDot.className = 'stove-status-indicator s-heating';
        if (stoveStatusText) stoveStatusText.textContent = 'VORHEIZT...';
        if (ingredientsAdded) triggerSmoke('white');
    } else {
        if (stoveStatusDot) stoveStatusDot.className = 'stove-status-indicator s-off';
        if (stoveStatusText) stoveStatusText.textContent = 'SYSTEM OFFLINE';
        stopSmoke();
    }

    // Enable ingredient steppers when optimal temp reached AND door is open
    if (stovePower && roundedTemp >= 180 && roundedTemp <= 220 && !ingredientsAdded && isDoorOpen) {
        if (cokeMinusBtn) cokeMinusBtn.disabled = false;
        if (cokePlusBtn) cokePlusBtn.disabled = false;
        if (sodaMinusBtn) sodaMinusBtn.disabled = false;
        if (sodaPlusBtn) sodaPlusBtn.disabled = false;
        if (stoveAddIngredientsBtn) stoveAddIngredientsBtn.disabled = false;
    } else if (!ingredientsAdded) {
        if (cokeMinusBtn) cokeMinusBtn.disabled = true;
        if (cokePlusBtn) cokePlusBtn.disabled = true;
        if (sodaMinusBtn) sodaMinusBtn.disabled = true;
        if (sodaPlusBtn) sodaPlusBtn.disabled = true;
        if (stoveAddIngredientsBtn) stoveAddIngredientsBtn.disabled = true;
    }

    if (coolBtn) coolBtn.disabled = !stovePower;

    // Cooking Progress & Catalyst Boost check
    if (ingredientsAdded && cookProgress < 100.0) {
        if (stirBtn) stirBtn.disabled = !stovePower;
        if (coolBtn) coolBtn.disabled = !stovePower;

        // Catalyst Boost unlocks around 40-70% if not used
        if (cookProgress >= 40.0 && cookProgress <= 70.0 && !catalystUsed && stovePower) {
            if (catalystBtn) {
                catalystBtn.disabled = false;
                catalystBtn.classList.add('catalyst-active');
            }
        } else if (!catalystUsed) {
            if (catalystBtn) {
                catalystBtn.disabled = true;
                catalystBtn.classList.remove('catalyst-active');
            }
        }

        const timeSinceStir = (Date.now() - lastStirTime) / 1000;
        const needsStirring = timeSinceStir > 12; // Must stir every 12s

        if (!stovePower) {
            cookProgress = Math.max(0, cookProgress - 0.5);
            if (stoveCookProgressText) stoveCookProgressText.textContent = Math.floor(cookProgress) + '% ⚠';
        } else if (needsStirring) {
            // Cooking halts if not stirred!
            if (stoveStatusText) stoveStatusText.textContent = 'UMRÜHREN!';
            if (stoveStatusDot) stoveStatusDot.className = 'stove-status-indicator s-heating';
        } else if (roundedTemp >= 180 && roundedTemp <= 220) {
            cookProgress += 2.5;
        } else if (roundedTemp > 220 && roundedTemp < 250) {
            cookProgress += 1.2;
        } else if (roundedTemp >= 250) {
            cookProgress += 0.5;
        } else {
            cookProgress += 0.3;
        }

        if (cookProgress >= 100.0) {
            cookProgress = 100.0;
            if (cookSpinner) cookSpinner.style.display = 'none';
            if (stoveFinishBtn) stoveFinishBtn.disabled = false;
            stopSmoke();
            if (ovenPot) ovenPot.classList.remove('cooking');
        }

        const roundedProgress = Math.floor(cookProgress);
        if (stoveCookProgressText) stoveCookProgressText.textContent = roundedProgress + '%';
        if (stoveCookProgressBar) stoveCookProgressBar.style.width = roundedProgress + '%';
    }
}

window.addEventListener('message', (event) => {
    if (event.data.action === 'openStove') {
        currentStoveData = event.data.data;
        resetStoveState();

        if (negotiationContainer) negotiationContainer.style.display = 'none';
        if (deliveryContainer) deliveryContainer.style.display = 'none';
        stoveContainer.style.display = 'block';
        body.style.display = 'flex';

        stoveInterval = setInterval(updateStoveLoop, 400);
    }
});

stovePowerBtn.addEventListener('click', () => {
    playSound('click');
    stovePower = !stovePower;
    if (stovePower) {
        setHeatSetting(65);
        if (heatMinusBtn) heatMinusBtn.disabled = false;
        if (heatPlusBtn) heatPlusBtn.disabled = false;
        if (ovenDoorBtn) ovenDoorBtn.disabled = false;
        stovePowerBtn.className = 'round-btn power-btn s-on';
    } else {
        stoveHeatSetting = 0;
        if (stoveHeatDisplay) stoveHeatDisplay.textContent = '0%';
        if (heatMinusBtn) heatMinusBtn.disabled = true;
        if (heatPlusBtn) heatPlusBtn.disabled = true;
        stopSmoke();
        stovePowerBtn.className = 'round-btn power-btn';
        [preset0, preset40, preset65, preset100].forEach(btn => { if (btn) btn.classList.remove('active'); });
        if (preset0) preset0.classList.add('active');
    }
});

stoveAddIngredientsBtn.addEventListener('click', () => {
    if (stoveAddIngredientsBtn.disabled) return;
    playSound('hiss');
    ingredientsAdded = true;
    lastStirTime = Date.now();
    if (cokeMinusBtn) cokeMinusBtn.disabled = true;
    if (cokePlusBtn) cokePlusBtn.disabled = true;
    if (sodaMinusBtn) sodaMinusBtn.disabled = true;
    if (sodaPlusBtn) sodaPlusBtn.disabled = true;
    stoveAddIngredientsBtn.disabled = true;
    stoveAddIngredientsBtn.innerHTML = '<i class="fa-solid fa-fire-flame-curved" style="color:#f97316;"></i>';
    if (cookSpinner) cookSpinner.style.display = 'inline-block';
    if (ovenPot) { ovenPot.style.display = 'block'; ovenPot.classList.add('cooking'); }
    if (stirBtn) stirBtn.disabled = false;
    triggerSmoke('white');
});

stoveFinishBtn.addEventListener('click', () => {
    if (stoveFinishBtn.disabled) return;
    playSound('click');
    stopSmoke();
    body.style.display = 'none';
    stoveContainer.style.display = 'none';

    fetch(`https://${GetParentResourceName()}/stoveFinish`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
            index: currentStoveData ? currentStoveData.index : 1,
            cokeAmount: cokeAmount,
            sodaAmount: sodaAmount
        })
    });
    resetStoveState();
});

stoveCancelBtn.addEventListener('click', () => {
    playSound('click');
    stopSmoke();
    body.style.display = 'none';
    stoveContainer.style.display = 'none';
    resetStoveState();

    fetch(`https://${GetParentResourceName()}/stoveCancel`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({})
    });
});
