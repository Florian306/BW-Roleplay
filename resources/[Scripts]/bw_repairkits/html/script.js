let active = false;
let minigameMode = 'engine';
let currentPhase = 0;
let timeRemaining = 60; // seconds
let totalTime = 60;
let timerInterval = null;

// Elements
const container = document.getElementById('minigame-container');
const timerFill = document.getElementById('timer-fill');
const instructionText = document.getElementById('instruction');

const phaseCover = document.getElementById('phase-cover');
const phaseParts = document.getElementById('phase-parts');
const phaseScrews = document.getElementById('phase-screws');
const phaseCables = document.getElementById('phase-cables');

// API call to Lua
function finishGame(success) {
    if (!active) return;
    active = false;
    clearInterval(timerInterval);
    container.style.display = 'none';
    
    fetch(`https://${GetParentResourceName()}/repairResult`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ success })
    }).catch(() => {});
    
    resetGame();
}

function resetGame() {
    clearInterval(timerInterval);
    document.getElementById('bg-layer').className = 'engine-bg';
    
    // Reset Engine Phases
    engineCover.style.transform = 'translate(-50%, -50%)';
    engineCover.style.opacity = '1';
    
    // Reset Phase 1
    brokenParts.forEach(p => {
        p.style.display = 'block';
        p.dataset.removed = 'false';
    });
    
    // Reset Phase 2
    screwsData.forEach(s => {
        s.progress = 0;
        s.done = false;
        s.el.classList.remove('done');
        s.el.querySelector('.screw-progress').style.background = `conic-gradient(#00ff88 0%, transparent 0%)`;
        s.el.querySelector('.screw-head').style.transform = `rotate(0deg)`;
    });
    
    // Reset Phase 3
    cablesData.forEach(c => {
        c.connected = false;
        c.el.classList.remove('connected');
    });
    document.getElementById('cables-svg').innerHTML = '';
    
    currentPhase = 0;
    phaseCover.style.display = 'block';
    phaseParts.style.display = 'none';
    phaseScrews.style.display = 'none';
    phaseCables.style.display = 'none';
    
    // Reset Tire Phases
    document.getElementById('phase-tire-screws').style.display = 'none';
    document.getElementById('phase-tire-remove').style.display = 'none';
    document.getElementById('phase-tire-place').style.display = 'none';
    tireScrewsData.forEach(s => {
        s.progress = 0;
        s.done = false;
        s.el.classList.remove('done');
        s.el.querySelector('.screw-progress').style.background = `conic-gradient(#d9772b 0%, transparent 0%)`;
        s.el.querySelector('.screw-head').style.transform = `rotate(0deg)`;
    });
    oldTire.style.transform = 'translate(-50%, -50%)';
    oldTire.style.top = '50%'; oldTire.style.left = '50%';
    newTire.style.transform = 'translate(-50%, -50%)';
    newTire.style.bottom = '10%'; newTire.style.left = '10%';
}

function startGame(duration) {
    resetGame();
    active = true;
    totalTime = duration || 60;
    timeRemaining = totalTime;
    minigameMode = 'engine';
    container.style.display = 'block';
    instructionText.innerText = 'Entferne die Motorabdeckung! (Ziehen)';
    
    timerInterval = setInterval(() => {
        timeRemaining -= 0.1;
        const pct = (timeRemaining / totalTime) * 100;
        timerFill.style.width = pct + '%';
        if (pct < 30) timerFill.style.background = '#ff4444';
        else if (pct < 60) timerFill.style.background = '#ffaa00';
        else timerFill.style.background = '#00ff88';
        
        if (timeRemaining <= 0) {
            finishGame(false);
        }
    }, 100);
}

// ---------------------------
// Phase 0: Cover
// ---------------------------
const engineCover = document.getElementById('engine-cover');
let draggingCover = false;
let startX, startY;

engineCover.addEventListener('mousedown', (e) => {
    if (!active || currentPhase !== 0) return;
    draggingCover = true;
    startX = e.clientX;
    startY = e.clientY;
});

document.addEventListener('mousemove', (e) => {
    if (draggingCover) {
        const dx = e.clientX - startX;
        const dy = e.clientY - startY;
        engineCover.style.transform = `translate(calc(-50% + ${dx}px), calc(-50% + ${dy}px))`;
        
        // If dragged far enough, remove it
        if (Math.abs(dx) > 200 || Math.abs(dy) > 150) {
            draggingCover = false;
            engineCover.style.opacity = '0';
            setTimeout(() => {
                currentPhase = 1;
                phaseCover.style.display = 'none';
                phaseParts.style.display = 'block';
                instructionText.innerText = 'Baue die defekten Teile aus! (Anklicken)';
            }, 300);
        }
    }
});

document.addEventListener('mouseup', () => {
    if (draggingCover) {
        draggingCover = false;
        engineCover.style.transform = 'translate(-50%, -50%)'; // snap back
    }
});

// ---------------------------
// Phase 1: Broken Parts
// ---------------------------
const brokenParts = document.querySelectorAll('.broken-part');

brokenParts.forEach(part => {
    part.addEventListener('mousedown', () => {
        if (!active || currentPhase !== 1 || part.dataset.removed === 'true') return;
        part.dataset.removed = 'true';
        part.style.display = 'none';
        
        // Check if all removed
        const allRemoved = Array.from(brokenParts).every(p => p.dataset.removed === 'true');
        if (allRemoved) {
            currentPhase = 2;
            phaseParts.style.display = 'none';
            phaseScrews.style.display = 'block';
            instructionText.innerText = 'Ziehe die neuen Schrauben fest! (Gedrückt halten)';
        }
    });
});

// ---------------------------
// Phase 2: Screws
// ---------------------------
const screws = document.querySelectorAll('#phase-screws .screw');
const screwdriver = document.getElementById('screwdriver');
let activeScrew = null;
const screwsData = Array.from(screws).map(el => ({
    el,
    progress: 0,
    done: false
}));

screws.forEach((screwEl, index) => {
    screwEl.addEventListener('mousedown', () => {
        if (!active || currentPhase !== 2 || screwsData[index].done) return;
        activeScrew = index;
    });
});

document.addEventListener('mousemove', (e) => {
    if (currentPhase === 2) {
        const rect = container.getBoundingClientRect();
        screwdriver.style.left = (e.clientX - rect.left) + 'px';
        screwdriver.style.top = (e.clientY - rect.top) + 'px';
    }
});

document.addEventListener('mouseup', () => {
    activeScrew = null;
});

function loop() {
    if (active && currentPhase === 2 && activeScrew !== null) {
        const sd = screwsData[activeScrew];
        if (!sd.done) {
            sd.progress += 0.8; // speed of tightening (slower now)
            
            // Animate screwdriver pushing down (instead of swinging)
            const pushY = Math.sin(sd.progress * 0.5) * 6; 
            screwdriver.style.transform = `translate(-50%, calc(-100% + ${pushY}px)) rotate(15deg)`;
            
            sd.el.querySelector('.screw-head').style.transform = `rotate(${sd.progress * 8}deg)`;
            sd.el.querySelector('.screw-progress').style.background = `conic-gradient(#00ff88 ${sd.progress}%, transparent ${sd.progress}%)`;
            
            if (sd.progress >= 100) {
                sd.progress = 100;
                sd.done = true;
                sd.el.classList.add('done');
                activeScrew = null;
                screwdriver.style.transform = `translate(-50%, -100%) rotate(15deg)`;
                
                if (screwsData.every(s => s.done)) {
                    currentPhase = 3;
                    phaseScrews.style.display = 'none';
                    phaseCables.style.display = 'block';
                    instructionText.innerText = 'Verbinde die gleichfarbigen Kabel! (Drag & Drop)';
                    initCables();
                }
            }
        }
    }
    requestAnimationFrame(loop);
}
requestAnimationFrame(loop);


// ---------------------------
// Phase 3: Cables
// ---------------------------
const ports = document.querySelectorAll('.port');
const targets = document.querySelectorAll('.port-target');
const svg = document.getElementById('cables-svg');
let activeCable = null;
let tempLine = null;

const cablesData = Array.from(ports).map(el => ({
    el,
    color: el.dataset.color,
    connected: false
}));

function getCenter(el) {
    const rect = el.getBoundingClientRect();
    const svgRect = svg.getBoundingClientRect();
    return {
        x: rect.left + rect.width / 2 - svgRect.left,
        y: rect.top + rect.height / 2 - svgRect.top
    };
}

function initCables() {
    const pos = ['15%', '35%', '55%', '75%', '95%'];
    pos.sort(() => Math.random() - 0.5);
    targets.forEach((t, i) => {
        t.style.top = pos[i];
    });
}

ports.forEach((portEl, index) => {
    portEl.addEventListener('mousedown', (e) => {
        if (!active || currentPhase !== 3 || cablesData[index].connected) return;
        activeCable = index;
        const start = getCenter(portEl);
        tempLine = document.createElementNS('http://www.w3.org/2000/svg', 'path');
        const cColor = cablesData[index].color;
        const strokeColor = cColor === 'red' ? '#a83232' : cColor === 'blue' ? '#325aa8' : cColor === 'green' ? '#41a832' : cColor === 'yellow' ? '#a89b32' : '#7332a8';
        tempLine.setAttribute('stroke', strokeColor);
        tempLine.setAttribute('stroke-width', '10');
        tempLine.setAttribute('stroke-linecap', 'round');
        tempLine.setAttribute('fill', 'none');
        svg.appendChild(tempLine);
        updateLine(start.x, start.y, e.clientX - svg.getBoundingClientRect().left, e.clientY - svg.getBoundingClientRect().top);
    });
});

document.addEventListener('mousemove', (e) => {
    if (currentPhase === 3 && activeCable !== null && tempLine) {
        const portEl = ports[activeCable];
        const start = getCenter(portEl);
        const svgRect = svg.getBoundingClientRect();
        updateLine(start.x, start.y, e.clientX - svgRect.left, e.clientY - svgRect.top);
    }
});

targets.forEach(targetEl => {
    targetEl.addEventListener('mouseup', () => {
        if (activeCable !== null) {
            const cableColor = cablesData[activeCable].color;
            const targetColor = targetEl.dataset.color;
            if (cableColor === targetColor) {
                cablesData[activeCable].connected = true;
                ports[activeCable].classList.add('connected');
                
                const start = getCenter(ports[activeCable]);
                const end = getCenter(targetEl);
                
                const line = document.createElementNS('http://www.w3.org/2000/svg', 'path');
                const strokeColor = cableColor === 'red' ? '#a83232' : cableColor === 'blue' ? '#325aa8' : cableColor === 'green' ? '#41a832' : cableColor === 'yellow' ? '#a89b32' : '#7332a8';
                line.setAttribute('stroke', strokeColor);
                line.setAttribute('stroke-width', '10');
                line.setAttribute('stroke-linecap', 'round');
                line.setAttribute('fill', 'none');
                
                const controlX = (start.x + end.x) / 2;
                line.setAttribute('d', `M ${start.x} ${start.y} C ${controlX} ${start.y}, ${controlX} ${end.y}, ${end.x} ${end.y}`);
                svg.appendChild(line);
                
                if (cablesData.every(c => c.connected)) finishGame(true);
            }
        }
    });
});

document.addEventListener('mouseup', () => {
    if (currentPhase === 3) {
        activeCable = null;
        if (tempLine) {
            tempLine.remove();
            tempLine = null;
        }
    }
});

function updateLine(x1, y1, x2, y2) {
    const controlX = (x1 + x2) / 2;
    tempLine.setAttribute('d', `M ${x1} ${y1} C ${controlX} ${y1}, ${controlX} ${y2}, ${x2} ${y2}`);
}

// ---------------------------
// Tire Minigame Logic
// ---------------------------
const tireScrews = document.querySelectorAll('.tire-screw');
const tireScrewdriver = document.getElementById('tire-screwdriver');
let activeTireScrew = null;
const tireScrewsData = Array.from(tireScrews).map(el => ({ el, progress: 0, done: false }));

tireScrews.forEach((screwEl, index) => {
    screwEl.addEventListener('mousedown', () => {
        if (!active || (currentPhase !== 10 && currentPhase !== 13) || tireScrewsData[index].done) return;
        activeTireScrew = index;
    });
});

document.addEventListener('mousemove', (e) => {
    if (currentPhase === 10 || currentPhase === 13) {
        const rect = container.getBoundingClientRect();
        tireScrewdriver.style.left = (e.clientX - rect.left) + 'px';
        tireScrewdriver.style.top = (e.clientY - rect.top) + 'px';
    }
});

document.addEventListener('mouseup', () => {
    activeTireScrew = null;
});

function tireLoop() {
    if (active && (currentPhase === 10 || currentPhase === 13) && activeTireScrew !== null) {
        const sd = tireScrewsData[activeTireScrew];
        if (!sd.done) {
            sd.progress += 1.0; 
            
            const pushY = Math.sin(sd.progress * 0.5) * 6; 
            tireScrewdriver.style.transform = `translate(-50%, calc(-100% + ${pushY}px)) rotate(15deg)`;
            
            if (currentPhase === 10) {
                // Loosening
                sd.el.querySelector('.screw-head').style.transform = `rotate(-${sd.progress * 8}deg)`;
                sd.el.querySelector('.screw-progress').style.background = `conic-gradient(transparent ${100 - sd.progress}%, #d9772b ${100 - sd.progress}%)`;
            } else {
                // Tightening
                sd.el.querySelector('.screw-head').style.transform = `rotate(${sd.progress * 8}deg)`;
                sd.el.querySelector('.screw-progress').style.background = `conic-gradient(#d9772b ${sd.progress}%, transparent ${sd.progress}%)`;
            }
            
            if (sd.progress >= 100) {
                sd.progress = 100;
                sd.done = true;
                sd.el.classList.add('done');
                activeTireScrew = null;
                tireScrewdriver.style.transform = `translate(-50%, -100%) rotate(15deg)`;
                
                if (tireScrewsData.every(s => s.done)) {
                    if (currentPhase === 10) {
                        // Go to Phase 11: Remove Tire
                        currentPhase = 11;
                        document.getElementById('phase-tire-screws').style.display = 'none';
                        document.getElementById('phase-tire-remove').style.display = 'block';
                        instructionText.innerText = 'Ziehe den kaputten Reifen ab!';
                    } else if (currentPhase === 13) {
                        // Done
                        finishGame(true);
                    }
                }
            }
        }
    }
    requestAnimationFrame(tireLoop);
}
requestAnimationFrame(tireLoop);

// Tire Dragging
const oldTire = document.getElementById('old-tire');
const newTire = document.getElementById('new-tire');
let draggingTire = null;

[oldTire, newTire].forEach(tire => {
    tire.addEventListener('mousedown', (e) => {
        if (!active) return;
        if (tire === oldTire && currentPhase === 11) draggingTire = tire;
        if (tire === newTire && currentPhase === 12) draggingTire = tire;
        if (draggingTire) {
            startX = e.clientX;
            startY = e.clientY;
        }
    });
});

document.addEventListener('mousemove', (e) => {
    if (draggingTire) {
        const dx = e.clientX - startX;
        const dy = e.clientY - startY;
        draggingTire.style.transform = `translate(calc(-50% + ${dx}px), calc(-50% + ${dy}px))`;
        
        if (draggingTire === oldTire && (Math.abs(dx) > 150 || Math.abs(dy) > 150)) {
            draggingTire.style.display = 'none';
            draggingTire = null;
            currentPhase = 12;
            document.getElementById('phase-tire-remove').style.display = 'none';
            document.getElementById('phase-tire-place').style.display = 'block';
            instructionText.innerText = 'Montiere den neuen Reifen!';
        }
        
        if (draggingTire === newTire) {
            const rect = container.getBoundingClientRect();
            const targetX = rect.width / 2;
            const targetY = rect.height / 2;
            const myX = e.clientX - rect.left;
            const myY = e.clientY - rect.top;
            
            if (Math.abs(myX - targetX) < 50 && Math.abs(myY - targetY) < 50) {
                draggingTire.style.transform = `translate(-50%, -50%)`;
                draggingTire.style.top = '50%';
                draggingTire.style.left = '50%';
                draggingTire = null;
                
                setTimeout(() => {
                    currentPhase = 13;
                    document.getElementById('phase-tire-place').style.display = 'none';
                    document.getElementById('phase-tire-screws').style.display = 'block';
                    instructionText.innerText = 'Ziehe die Radmuttern fest!';
                    tireScrewsData.forEach(s => { s.progress = 0; s.done = false; s.el.classList.remove('done'); });
                }, 300);
            }
        }
    }
});

document.addEventListener('mouseup', () => {
    if (draggingTire) {
        draggingTire.style.transform = 'translate(-50%, -50%)'; // snap back
        draggingTire = null;
    }
});

function startTireGame(duration) {
    resetGame();
    active = true;
    minigameMode = 'tire';
    totalTime = duration || 45;
    timeRemaining = totalTime;
    container.style.display = 'block';
    
    document.getElementById('bg-layer').className = 'engine-bg tire-mode';
    currentPhase = 10;
    phaseCover.style.display = 'none';
    document.getElementById('phase-tire-screws').style.display = 'block';
    instructionText.innerText = 'Löse die Radmuttern!';
    
    timerInterval = setInterval(() => {
        timeRemaining -= 0.1;
        const pct = (timeRemaining / totalTime) * 100;
        timerFill.style.width = pct + '%';
        if (pct < 30) timerFill.style.background = '#ff4444';
        else if (pct < 60) timerFill.style.background = '#ffaa00';
        else timerFill.style.background = '#00ff88';
        
        if (timeRemaining <= 0) finishGame(false);
    }, 100);
}

// ---------------------------
// NUI Events
// ---------------------------
window.addEventListener('message', (event) => {
    if (event.data.action === 'startMinigame') {
        startGame(event.data.time || 60);
    } else if (event.data.action === 'startTireMinigame') {
        startTireGame(event.data.time || 45);
    }
});

document.addEventListener('keyup', (e) => {
    if (e.key === 'Escape' || e.key === 'Backspace') {
        if (active) finishGame(false);
    }
});
