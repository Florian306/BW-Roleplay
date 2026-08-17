// Cinematic Process Logic

function showProcessWindow(isBlocking, onComplete, mode = 'standard') { // mode: 'standard' | 'biometric' | 'identity_verification'

    const app = document.getElementById('app');
    if (app) app.classList.add('blurred-hidden');

    const isBiometric = mode === 'biometric';
    const isIdentity = mode === 'identity_verification';


    const oldOverlay = document.getElementById('processOverlay');
    if (oldOverlay) oldOverlay.remove();
    const oldCRT = document.getElementById('crtOverlay');
    if (oldCRT) oldCRT.remove();


    const overlay = document.createElement('div');
    overlay.id = 'processOverlay';
    overlay.className = 'freeze-overlay';
    Object.assign(overlay.style, {
        background: 'rgba(15, 15, 20, 0.95)',
        zIndex: '100000',
        pointerEvents: 'none',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        overflow: 'hidden'
    });



    let headerIcon = 'fas fa-cog';
    let headerTitle = L('security.process_title');
    let accentColor = '#6C5DD3';

    if (isBlocking) {
        headerIcon = 'fas fa-lock';
        headerTitle = L('security.block_title');
        accentColor = '#ef4444';
    } else if (isBiometric) {
        headerIcon = 'fas fa-fingerprint';
        headerTitle = L('security.biometric_title');
        accentColor = '#00f3ff';
    } else if (isIdentity) {
        headerIcon = 'fas fa-user-shield';
        headerTitle = L('security.identity_title');
        accentColor = '#10b981';
    }

    const canFail = !isBlocking && (isBiometric || isIdentity);
    const dramaRoll = Math.random();
    const hasDrama = canFail && dramaRoll < 0.20;
    const isHardFail = canFail && dramaRoll < 0.05;


    overlay.innerHTML = `
        <div id="processBox" style="
            width: 550px;
            background: rgba(15, 15, 20, 0.98);
            border: 1px solid rgba(255, 255, 255, 0.08);
            border-top: 3px solid ${accentColor};
            border-bottom: 3px solid ${accentColor};
            box-shadow: 0 0 100px rgba(0,0,0,0.8), 0 0 40px ${accentColor}20;
            position: relative;
            transform: translateY(0);
            animation: slideUp 0.3s cubic-bezier(0.175, 0.885, 0.32, 1.275);
            padding: 50px;
            z-index: 2;
            overflow: hidden !important;
            display: flex; flex-direction: column; align-items: center;
            border-radius: 8px;
        ">

            <div style="
                position: absolute; top: 0; left: 0; width: 100%; height: 8px;
                background: rgba(255, 255, 255, 0.15);
                box-shadow: 0 0 15px rgba(255, 255, 255, 0.3);
                animation: localScan 3s linear infinite;
                opacity: 0.4; pointerEvents: none; zIndex: 10;
            "></div>


            <div style="
                position: absolute; top: 0; left: 0; width: 100%; height: 100%;
                background: linear-gradient(rgba(18, 16, 16, 0) 50%, rgba(0, 0, 0, 0.25) 50%), linear-gradient(90deg, rgba(255, 0, 0, 0.06), rgba(0, 255, 0, 0.02), rgba(0, 0, 255, 0.06));
                background-size: 100% 3px, 3px 100%;
                pointer-events: none; z-index: 5; opacity: 0.6;
            "></div>


            <div class="hex-bg" style="position: absolute; top: 0; left: 0; width: 100%; height: 100%; opacity: 0.15;
                 background-image: radial-gradient(${accentColor} 1.5px, transparent 1.5px); background-size: 24px 24px; z-index: 0;"></div>


            <div style="position: relative; z-index: 20; width: 100%; display: flex; flex-direction: column; align-items: center;">
                

                <div style="position: relative; width: 130px; height: 130px; margin-bottom: 30px;">
                    <svg class="spinning-svg" viewBox="0 0 100 100" style="width: 100%; height: 100%; filter: drop-shadow(0 0 15px ${accentColor}60); pointer-events: none;">
                        <circle cx="50" cy="50" r="45" fill="none" stroke="rgba(255,255,255,0.05)" stroke-width="4" />
                        <circle id="processRing" cx="50" cy="50" r="45" fill="none" stroke="${accentColor}" stroke-width="4" stroke-dasharray="210" stroke-dashoffset="0" 
                            style="stroke-linecap: round; transition: stroke 0.3s;" />
                    </svg>
                    <div style="position: absolute; top: 50%; left: 50%; transform: translate(-50%, -50%); color: ${accentColor}; font-size: 44px; animation: iconPulse 2s infinite;">
                        <i id="processIcon" class="${headerIcon}"></i>
                    </div>
                </div>

                <h2 id="processTitle" style="
                    font-size: 32px; font-weight: 900; color: #fff; margin-bottom: 5px; 
                    letter-spacing: 3px; text-transform: uppercase; text-shadow: 0 0 25px ${accentColor}90;
                    font-family: 'Inter', sans-serif;
                ">${headerTitle}</h2>
                
                <p style="color: rgba(255,255,255,0.6); font-size: 14px; margin-bottom: 40px; text-transform: uppercase; letter-spacing: 2px; font-weight: 600; font-family: 'Courier New', monospace;">
                    <span id="processPercentage">0%</span> - <span id="processStateText">${L('process.state.init')}</span>
                </p>

                <!-- Log Container -->
                <div id="processLog" style="
                    width: 100%; text-align: left; display: flex; flex-direction: column; gap: 8px; 
                    min-height: 220px; max-height: 220px; overflow: hidden; font-family: 'Courier New', monospace;
                    padding: 15px; background: rgba(0,0,0,0.4); border-radius: 8px; border: 1px solid rgba(255,255,255,0.08);
                ">
                    <!-- Steps -->
                </div>
            </div>
            
            <style>
                @keyframes localScan { 0% { top: -20%; opacity: 0; } 50% { opacity: 0.5; } 100% { top: 120%; opacity: 0; } }
                @keyframes spin { 0% { transform: rotate(0deg); } 100% { transform: rotate(360deg); } }
                .spinning-svg { animation: spin 1.5s linear infinite; }
                @keyframes iconPulse { 0% { opacity: 0.8; transform: translate(-50%, -50%) scale(1); } 50% { opacity: 1; transform: translate(-50%, -50%) scale(1.15); filter: drop-shadow(0 0 25px ${accentColor}); } 100% { opacity: 0.8; transform: translate(-50%, -50%) scale(1); } }
                
                .process-step {
                    display: flex; align-items: center; gap: 15px; padding: 12px;
                    background: rgba(255,255,255,0.02); border-radius: 6px;
                    opacity: 0; transform: translateX(-15px);
                    animation: slideInStep 0.2s forwards;
                    border-left: 3px solid transparent;
                }
                .process-step.active {
                    background: linear-gradient(90deg, ${accentColor}15 0%, transparent 100%);
                    border-left: 3px solid ${accentColor};
                    box-shadow: inset 10px 0 20px -10px ${accentColor}20;
                }
                .process-step.error { border-left-color: #ef4444 !important; background: rgba(239, 68, 68, 0.1) !important; color: #ef4444; }
                .process-step.warn  { border-left-color: #f59e0b !important; background: rgba(245, 158, 11, 0.1) !important; color: #f59e0b; }
                .process-step.done { opacity: 0.5; border-left-color: #555; background: transparent; }
                
                .step-icon { width: 24px; text-align: center; }
                .step-text { font-weight: 600; font-size: 13px; color: #ddd; letter-spacing: 0.5px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }

                @keyframes slideInStep { to { opacity: 1; transform: translateX(0); } }
            </style>
        </div>
    `;

    document.body.appendChild(overlay);


    let steps = [];


    if (isBiometric) {
        steps = [
            { text: 'LINKING SAT_UPLINK [SECURE API]', icon: 'fa-satellite-dish', delay: 600 },
            { text: 'DECRYPTING BIOMETRIC HASH...', icon: 'fa-lock-open', delay: 1000 },
            { text: 'RETINAL PATTERN MATCHING...', icon: 'fa-eye', delay: 1200 },
            { text: 'VERIFYING ROOT PERMISSIONS...', icon: 'fa-shield-alt', delay: 1000 },
            { text: 'PERMISSION: ROOT [GRANTED]', icon: 'fa-check', delay: 800 }
        ];
    } else if (isIdentity) {
        steps = [
            { text: 'INIT_HANDSHAKE: GOVERNMENT_DB', icon: 'fa-globe', delay: 800 },
            { text: 'QUERY UID: 0x' + Math.floor(Math.random() * 999999).toString(16).toUpperCase(), icon: 'fa-database', delay: 1000 },
            { text: 'VALIDATING SECURE TOKEN...', icon: 'fa-key', delay: 1200 },
            { text: 'BYPASSING LOCAL FIREWALL...', icon: 'fa-terminal', delay: 1000 },
            { text: 'IDENTITY MATCH: CONFIRMED', icon: 'fa-id-badge', delay: 800 }
        ];
    } else if (mode === 'lockdown') {

        accentColor = '#ef4444';
        headerIcon = 'fas fa-ban';
        headerTitle = 'SYSTEM LOCKDOWN';

        steps = [
            { text: 'SECURITY BREACH DETECTED...', icon: 'fa-exclamation-triangle', delay: 800, type: 'warn' },
            { text: 'FLAGGING ACCOUNT ID: 0x' + Math.floor(Math.random() * 9999).toString(16).toUpperCase(), icon: 'fa-flag', delay: 1000, type: 'error' },
            { text: 'TERMINATING SESSION...', icon: 'fa-skull', delay: 1200, type: 'error', sound: 'QUIT' },
            { text: 'CONTACT BANK SUPPORT IMMEDIATELY', icon: 'fa-phone', delay: 1500, type: 'error' },
            { text: 'LOCKDOWN ACTIVE - ACCESS DENIED', icon: 'fa-lock', delay: 999999, type: 'error' } // Infinite Delay on last step
        ];
    } else {
        steps = [
            { text: 'MODULE_INIT: BANKING_CORE', icon: 'fa-microchip', delay: 800 },
            { text: 'SYNCING LEDGER DATA...', icon: 'fa-sync', delay: 1000 },
            { text: 'VERIFYING ASSETS...', icon: 'fa-search-dollar', delay: 800 },
            { text: 'OPERATION COMPLETE.', icon: 'fa-check-square', delay: 800 }
        ];
    }

    if (hasDrama) {
        const errorSteps = [
            { text: 'WARNING: PACKET LOSS [34%]', icon: 'fa-exclamation-triangle', delay: 600, type: 'warn' },
            { text: 'INTEGRITY CHECK: FAILED', icon: 'fa-bug', delay: 800, type: 'error', sound: 'QUIT' },
            { text: 'REROUTING VIA PROXY [NODE_7]...', icon: 'fa-random', delay: 1800, type: 'warn' },
            { text: 'BRUTE_FORCING AUTH LAYER...', icon: 'fa-hammer', delay: 1200, type: 'warn' }
        ];

        if (isHardFail) {
            const fatalSteps = [
                { text: 'FATAL EXCEPTION: ACCESS_DENIED', icon: 'fa-skull-crossbones', delay: 1000, type: 'error', sound: 'QUIT' },
                { text: 'SYSTEM LOCKDOWN INITIATED', icon: 'fa-lock', delay: 2000, type: 'error' }
            ];
            steps.splice(2, steps.length - 2, ...errorSteps.slice(0, 2), ...fatalSteps);
        } else {
            const recoverySteps = [
                { text: 'CONNECTION: RESTABLISHED [ENCRYPTED]', icon: 'fa-wifi', delay: 1000, sound: 'Hack_Success' },
                { text: 'RESUMING OPERATION...', icon: 'fa-play', delay: 800 }
            ];
            steps.splice(2, 0, ...errorSteps, ...recoverySteps);
        }
    }

    const logContainer = document.getElementById('processLog');
    const processBox = document.getElementById('processBox');
    const processRing = document.getElementById('processRing');
    const processTitle = document.getElementById('processTitle');
    const stateText = document.getElementById('processStateText');
    const processIcon = document.getElementById('processIcon').parentElement;
    const percentageEl = document.getElementById('processPercentage');

    let currentDelay = 0;
    const totalDuration = steps.reduce((acc, step) => acc + step.delay, 0);
    const startTime = Date.now();

    const progressInterval = setInterval(() => {
        if (!percentageEl) return;
        const realElapsed = Date.now() - startTime;
        let percent = Math.min(Math.floor((realElapsed / totalDuration) * 100), 100);
        if (isHardFail && percent > 65) percent = 65 + Math.floor(Math.random() * 5);
        percentageEl.textContent = percent + '%';
        if (realElapsed >= totalDuration) clearInterval(progressInterval);
    }, 30);


    const decodeText = (element, finalString) => {
        const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#$%^&*()';
        let iterations = 0;
        // Ensure element starts empty to avoid overlap
        element.innerText = '';

        const interval = setInterval(() => {
            const text = finalString.split('').map((letter, index) => {
                if (index < iterations) return finalString[index];
                return chars[Math.floor(Math.random() * chars.length)];
            }).join('');

            element.innerText = text;

            if (iterations >= finalString.length) clearInterval(interval);
            iterations += 1; // Faster reveal for cleaner look
        }, 30);
    };

    steps.forEach((step, index) => {
        setTimeout(() => {
            if (step.type === 'error') {
                processBox.style.borderColor = '#ef4444';
                processBox.style.boxShadow = '0 0 100px rgba(239, 68, 68, 0.5)';
                processRing.style.stroke = '#ef4444';
                processIcon.style.color = '#ef4444';
                processTitle.style.color = '#ef4444';
                processTitle.style.textShadow = '0 0 30px #ef4444';
                processTitle.innerText = 'SYSTEM FAILURE';
                stateText.innerText = 'CRITICAL_ERROR';
                stateText.style.color = "#ef4444";
                processBox.style.animation = 'shake 0.5s ease-in-out';
                if (typeof playSound === 'function') playSound('QUIT', 'HUD_FRONTEND_DEFAULT_SOUNDSET');
            } else if (step.type === 'warn') {
                processTitle.innerText = 'WARNING';
                processTitle.style.color = "#f59e0b";
                processRing.style.stroke = '#f59e0b';
                stateText.innerText = 'RECONNECTING...';
                stateText.style.color = "#f59e0b";
            } else {
                if (!isHardFail && index > 4) {
                    processBox.style.borderColor = accentColor;
                    processBox.style.boxShadow = `0 0 150px rgba(0,0,0,1), 0 0 60px ${accentColor}20, inset 0 0 100px rgba(0,0,0,0.8)`;
                    processRing.style.stroke = accentColor;
                    processIcon.style.color = accentColor;
                    processTitle.style.color = '#fff';
                    processTitle.innerText = headerTitle;
                    stateText.innerText = 'PROCESSING_DATA';
                    stateText.style.color = "rgba(255,255,255,0.6)";
                }
            }

            const item = document.createElement('div');
            item.className = `process-step active ${step.type || ''}`;
            item.innerHTML = `
                <div class="step-icon"><i class="fas ${step.icon}"></i></div>
                <div class="step-text"></div> 
            `;
            logContainer.appendChild(item);

            // Trigger Decoding
            decodeText(item.querySelector('.step-text'), step.text);

            requestAnimationFrame(() => {
                logContainer.scrollTop = logContainer.scrollHeight;
            });

            if (step.sound) {
                const set = step.sound === 'Hack_Success' ? 'DLC_HEIST_HACKING_SNAKE_SOUNDS' : 'HUD_FRONTEND_DEFAULT_SOUNDSET';
                if (typeof playSound === 'function') playSound(step.sound, set);
            } else {
                if (typeof playSound === 'function') playSound('NAV_UP_DOWN', 'HUD_FRONTEND_DEFAULT_SOUNDSET');
            }

            const prev = logContainer.children[logContainer.children.length - 2];
            if (prev) {
                prev.classList.remove('active');
                prev.classList.add('done');
                if (!prev.classList.contains('error')) {
                    prev.querySelector('.step-icon').innerHTML = `<i class="fas fa-check"></i>`;
                }
            }

            if (index === steps.length - 1) {
                setTimeout(() => {
                    if (isHardFail) {
                        showNotification({ type: 'error', title: 'SYSTEM ERROR', description: 'CONNECTION TERMINATED' });
                        closeProcessWindow();
                    } else {
                        // Call callback (if provided) then close
                        if (onComplete) onComplete();
                        closeProcessWindow();
                    }
                }, 1500);
            }

        }, currentDelay);
        currentDelay += step.delay;
    });
}
