// ============================================================================
// CARDS Module
// ============================================================================

function loadCards() {
    fetchNUI('getCards').then(data => {
        if (data.cards) {
            displayCards(data.cards);
        }
    });
}

function displayCards(cards) {
    const container = document.getElementById('cardsList');
    if (!container) return;

    if (!cards || cards.length === 0) {
        container.innerHTML = `<div class="empty-state">${L('no_cards')}</div>`;
        return;
    }

    // Check for pending cards to show timer
    const hasPending = cards.some(card => card.status === 'pending');
    if (hasPending && !window.cardStatusPolling) {
        startCardStatusPolling();
    } else if (!hasPending && window.cardStatusPolling) {
        stopCardStatusPolling(); // Stop if no pending cards
    }

    // Initialize status tracker if needed
    if (!window.cardStatuses) window.cardStatuses = {};

    // Check for status transitions (Pending -> Active)
    cards.forEach(card => {
        const oldStatus = window.cardStatuses[card.card_number];
        if (oldStatus === 'pending' && card.status === 'active') {
            // Card finished!
            showNotification({ type: 'success', title: safeL('common.success'), description: safeL('notif_card_created') });
            fetchNUI('playSound', { sound: 'Hack_Success', soundSet: 'DLC_HEIST_HACKING_SNAKE_SOUNDS' });
            createConfetti();
        }
        window.cardStatuses[card.card_number] = card.status;
    });

    container.innerHTML = cards.map(card => {
        const isPending = card.status === 'pending';
        const isBlocked = card.status === 'blocked';
        const isDisabled = isPending || isBlocked;

        let timerAttr = '';
        let initialTimerText = '--:--';

        if (isPending) {
            if (card.last_reset) {
                const config = window.bankingConfig || {};
                const cardsConfig = config.Cards || {};
                // Fallback types to ensure correct times even if config is slow
                const types = cardsConfig.Types || {
                    standard: { label: 'Standard', ConstructionTime: 2, withdrawLimit: 5000, fee: 0 },
                    gold: { label: 'Gold', ConstructionTime: 5, withdrawLimit: 25000, fee: 500 },
                    platinum: { label: 'Platinum', ConstructionTime: 10, withdrawLimit: 100000, fee: 2500 }
                };
                const typeData = types[card.card_type] || {};
                const minutes = typeData.ConstructionTime || 2; // Default to 2 if unknown type
                // Removed duplicate lines

                // Lua os.time is seconds, JS is ms
                const finishTime = (card.last_reset + (minutes * 60)) * 1000;
                timerAttr = `data-finish-time="${finishTime}"`;

                // Pre-calculate to prevent flickering
                const diff = finishTime - Date.now();
                if (diff > 0) {
                    const m = Math.floor(diff / 60000);
                    const s = Math.floor((diff % 60000) / 1000);
                    initialTimerText = `${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}`;
                } else {
                    initialTimerText = "INITIALIZING...";
                }
            }
        }

        return `
        <div class="card-item ${card.card_type} ${isBlocked ? 'blocked' : ''} ${isPending ? 'pending' : ''}" 
             onclick="${isPending ? 'return false;' : `toggleCardStatus('${card.card_number}', '${card.status}', ${card.failed_attempts || 0})`}"
             style="${isPending ? 'cursor: not-allowed; pointer-events: none;' : ''}; position: relative; overflow: hidden;">
            
            <!-- Standard Card Content -->
            <div class="card-chip"></div>
            <div class="card-number" style="opacity: ${isPending ? '0.1' : '1'}">${formatCardNumber(card.card_number)}</div>
            <div class="card-info" style="position: relative; opacity: ${isPending ? '0.1' : '1'}">
                <div class="card-holder">${playerData.name}</div>
                <div class="card-type">${card.card_type.toUpperCase()}</div>
                ${isBlocked ? `<div class="card-blocked-overlay"><i class="fas fa-lock"></i> ${safeL('cards.status_blocked')}</div>` : ''}
            </div>

            <!-- EXTREME Holographic Manufacturing Overlay -->
            ${isPending ? `
                <div style="
                    position: absolute;
                    top: 0;
                    left: 0;
                    right: 0;
                    bottom: 0;
                    background: #000;
                    z-index: 100;
                    display: flex;
                    flex-direction: column;
                    align-items: center;
                    justify-content: center;
                    overflow: hidden;
                    border-radius: 12px;
                ">
                    <!-- Timer Data Hidden -->
                    <div class="fabrication-timer-data" ${timerAttr} style="display:none;"></div>
                    
                    <!-- Digital Noise Overlay -->
                    <div style="
                        position: absolute;
                        inset: 0;
                        background: url('data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIyMDAiIGhlaWdodD0iMjAwIj48ZmlsdGVyIGlkPSJnoiPjxmZVR1cmJ1bGVuY2UgdHlwZT0iZnJhY3RhbE5vaXNlIiBiYXNlRnJlcXVlbmN5PSIwLjY1IiBudW1PY3RhdmVzPSIzIiBzdGl0Y2hUaWxlcz0ic3RpdGNoIi8+PC9maWx0ZXI+PHJlY3Qgd2lkdGg9IjEwMCUiIGhlaWdodD0iMTAwJSIgZmlsdGVyPSJ1cmwoI2cpIiBvcGFjaXR5PSIwLjA1Ii8+PC9zdmc+');
                        opacity: 0.15;
                        animation: noise 0.2s infinite;
                        pointer-events: none;
                        z-index: 5;
                    "></div>

                    <!-- Holographic Grid Floor (Perspective) -->
                    <div style="
                        position: absolute;
                        bottom: -50%;
                        left: -50%;
                        width: 200%;
                        height: 100%;
                        background: 
                            linear-gradient(transparent 0%, rgba(245, 158, 11, 0.1) 2%, transparent 3%),
                            linear-gradient(90deg, transparent 0%, rgba(245, 158, 11, 0.1) 2%, transparent 3%);
                        background-size: 40px 40px;
                        transform: perspective(500px) rotateX(60deg);
                        animation: gridMove 20s linear infinite;
                        z-index: 1;
                    "></div>

                    <!-- Central Hologram Ring -->
                    <div style="position: relative; width: 120px; height: 120px; display: flex; justify-content: center; align-items: center; z-index: 10;">
                        <!-- Outer Rotating Rings -->
                        <div style="position: absolute; inset: 0; border: 2px dashed rgba(245, 158, 11, 0.3); border-radius: 50%; animation: spin 10s linear infinite;"></div>
                        <div style="position: absolute; inset: 10px; border: 2px solid rgba(245, 158, 11, 0.5); border-radius: 50%; border-left-color: transparent; border-right-color: transparent; animation: spin 3s linear infinite reverse;"></div>
                        <div style="position: absolute; inset: 20px; border: 4px solid #f59e0b; border-radius: 50%; border-top-color: transparent; border-bottom-color: transparent; animation: spin 1.5s ease-in-out infinite;"></div>
                        
                        <!-- Core Chip Hologram -->
                        <i class="fas fa-microchip" style="
                            color: #fff; 
                            font-size: 32px; 
                            filter: drop-shadow(0 0 10px #f59e0b);
                            animation: hologramBlink 0.1s infinite alternate;
                        "></i>
                    </div>

                    <!-- Glitch Text Container -->
                    <div style="z-index: 10; margin-top: 20px; text-align: center;">
                        <div class="glitch-text" data-text="FABRICATING..." style="
                            color: #f59e0b;
                            font-size: 24px;
                            font-weight: 900;
                            letter-spacing: 4px;
                            text-transform: uppercase;
                            position: relative;
                            text-shadow: 2px 2px 0px #d97706;
                        ">
                            FABRICATING...
                        </div>
                        
                        <!-- Real-time Countdown -->
                        <div class="fabrication-countdown" style="
                            font-family: 'Courier New', monospace;
                            color: #fff;
                            font-size: 14px;
                            font-weight: bold;
                            margin-top: 4px;
                            text-shadow: 0 0 10px rgba(255, 255, 255, 0.5);
                        ">
                           ${initialTimerText}
                        </div>

                        <!-- Terminal Output (Simulated) -->
                        <div style="
                            font-family: 'Courier New', monospace;
                            color: rgba(245, 158, 11, 0.7);
                            font-size: 10px;
                            margin-top: 5px;
                            height: 14px;
                            overflow: hidden;
                        ">
                            <span style="animation: terminalType 4s steps(20) infinite;">>> ENCRYPTING SECURITY MODULE...</span>
                        </div>
                    </div>

                    <!-- Laser Scanner Beam -->
                    <div style="
                        position: absolute;
                        top: 0;
                        left: 0;
                        width: 100%;
                        height: 10px;
                        background: #f59e0b;
                        box-shadow: 0 0 30px 5px #f59e0b;
                        opacity: 0.8;
                        z-index: 20;
                        animation: scanLaser 2s ease-in-out infinite;
                    "></div>

                    <!-- Status Badge -->
                    <div style="
                        position: absolute;
                        top: 15px;
                        right: 15px;
                        background: #f59e0b;
                        color: #000;
                        padding: 4px 12px;
                        font-weight: 800;
                        font-size: 10px;
                        border-radius: 2px;
                        box-shadow: 0 0 15px #f59e0b;
                        z-index: 20;
                        animation: blink 0.5s step-end infinite alternate;
                    ">
                        SYSTEM BUSY
                    </div>
                </div>
            ` : ''}

            <div class="card-status ${card.status}" style="opacity: ${isPending ? '0' : '1'}">
                ${isPending ? safeL('card_creating') : safeL('cards.status_' + card.status)}
            </div>
            
            <div class="card-actions-wrapper" style="${isDisabled ? 'pointer-events: none; opacity: 0.3;' : ''}">
                <button class="btn-icon-small" onclick="event.stopPropagation(); ${isDisabled ? 'return false;' : `openChangePinModal('${card.card_number}')`}" title="${safeL('cards.change_pin_hint')}">
                    <i class="fas fa-key"></i>
                </button>
                ${window.hasOxInventory ? `
                <button class="btn-icon-small" onclick="event.stopPropagation(); ${isDisabled ? 'return false;' : `printCard('${card.card_number}')`}" title="Karte drucken">
                    <i class="fas fa-print"></i>
                </button>
                ` : ''}
                <button class="btn-icon-small delete-btn" onclick="event.stopPropagation(); ${isDisabled ? 'return false;' : `showDeleteCardModal('${card.card_number}')`}" title="${safeL('cards.delete_card.title')}">
                    <i class="fas fa-trash"></i>
                </button>
            </div>

            <div class="card-action-hint">${isDisabled ? '' : safeL('cards.toggle_status_hint')}</div>
        </div>
    `;
    }).join('');
}

// Live polling for pending cards
function startCardStatusPolling() {
    if (window.cardStatusPolling) return;

    // Card status polling started
    window.cardStatusPolling = setInterval(() => {
        // Fast update for countdown timers (without server fetch)
        document.querySelectorAll('.fabrication-timer-data').forEach(el => {
            const finishTime = parseInt(el.getAttribute('data-finish-time'));
            if (!finishTime) return;

            const now = Date.now();
            const diff = finishTime - now;

            // Find the countdown display sibling (it's in the same parent usually, but let's go up)
            // Structure: .fabrication-timer-data -> parent -> .glitch-text-container -> .fabrication-countdown
            const container = el.parentElement;
            const countdownEl = container.querySelector('.fabrication-countdown');

            if (countdownEl) {
                if (diff <= 0) {
                    countdownEl.innerHTML = "INITIALIZING...";
                    // Trigger reload if we just crossed zero?
                    // We let the server fetch below handle true completion
                } else {
                    const minutes = Math.floor(diff / 60000);
                    const seconds = Math.floor((diff % 60000) / 1000);
                    countdownEl.innerHTML = `${minutes.toString().padStart(2, '0')}:${seconds.toString().padStart(2, '0')}`;
                }
            }
        });

        // Periodic server sync (every 5 seconds instead of 2 to save resources)
        const now = Date.now();
        if (!window.lastCardFetch || (now - window.lastCardFetch > 5000)) {
            loadCards();
            window.lastCardFetch = now;
        }
    }, 1000); // Ticks every second for UI
}

function stopCardStatusPolling() {
    if (window.cardStatusPolling) {
        // Card status polling stopped
        clearInterval(window.cardStatusPolling);
        window.cardStatusPolling = null;
    }
}

// Add CSS animations for smooth card transitions
if (!document.getElementById('cardAnimationStyles')) {
    const style = document.createElement('style');
    style.id = 'cardAnimationStyles';
    style.textContent = `
        .card-item {
            transition: opacity 0.3s ease, transform 0.3s ease;
        }
        
        .card-item.pending {
            animation: cardGlow 3s ease-in-out infinite;
        }
        
        @keyframes cardGlow {
            0%, 100% {
                box-shadow: 0 4px 20px rgba(245, 158, 11, 0.3);
            }
            50% {
                box-shadow: 0 8px 35px rgba(245, 158, 11, 0.6);
            }
        }

        @keyframes float {
            0%, 100% { transform: translateY(0); }
            50% { transform: translateY(-10px); }
        }

        @keyframes pinDotFill {
            0% { transform: scale(0.5); opacity: 0; }
            100% { transform: scale(1); opacity: 1; }
        }
        
        @keyframes gridMove {
            0% { background-position: 0 0; }
            100% { background-position: 0 40px; }
        }

        @keyframes noise {
            0%, 100% { transform: translate(0, 0); }
            10% { transform: translate(-5%, -5%); }
            20% { transform: translate(-10%, 5%); }
            30% { transform: translate(5%, -10%); }
            40% { transform: translate(-5%, 15%); }
            50% { transform: translate(-10%, 5%); }
            60% { transform: translate(15%, 0); }
            70% { transform: translate(0, 10%); }
            80% { transform: translate(-15%, 0); }
            90% { transform: translate(10%, 5%); }
        }

        @keyframes hologramBlink {
            0% { opacity: 1; }
            50% { opacity: 0.7; }
            100% { opacity: 1; filter: drop-shadow(0 0 15px #f59e0b); }
        }
        
        @keyframes terminalType {
            0%, 100% { width: 0; }
            50% { width: 100%; }
        }

        @keyframes scanLaser {
            0% { top: -10%; opacity: 0; }
            10% { opacity: 1; }
            90% { opacity: 1; }
            100% { top: 110%; opacity: 0; }
        }

        .glitch-text::before,
        .glitch-text::after {
            content: attr(data-text);
            position: absolute;
            top: 0;
            left: 0;
            width: 100%;
            height: 100%;
            background: #000;
        }

        .glitch-text::before {
            left: 2px;
            text-shadow: -1px 0 #ff00c1;
            clip: rect(44px, 450px, 56px, 0);
            animation: glitch-anim 5s infinite linear alternate-reverse;
        }

        .glitch-text::after {
            left: -2px;
            text-shadow: -1px 0 #00fff9;
            clip: rect(44px, 450px, 56px, 0);
            animation: glitch-anim2 5s infinite linear alternate-reverse;
        }

        @keyframes glitch-anim {
            0% { clip: rect(31px, 9999px, 94px, 0); }
            20% { clip: rect(6px, 9999px, 83px, 0); }
            40% { clip: rect(80px, 9999px, 4px, 0); }
            60% { clip: rect(10px, 9999px, 62px, 0); }
            80% { clip: rect(49px, 9999px, 35px, 0); }
            100% { clip: rect(76px, 9999px, 90px, 0); }
        }

        @keyframes glitch-anim2 {
            0% { clip: rect(65px, 9999px, 100px, 0); }
            20% { clip: rect(56px, 9999px, 4px, 0); }
            40% { clip: rect(32px, 9999px, 65px, 0); }
            60% { clip: rect(98px, 9999px, 63px, 0); }
            80% { clip: rect(21px, 9999px, 96px, 0); }
            100% { clip: rect(0px, 9999px, 16px, 0); }
        }
        
        @keyframes borderPulse {
            0%, 100% {
                border-color: rgba(245, 158, 11, 0.5);
                box-shadow: inset 0 0 20px rgba(245, 158, 11, 0.2);
            }
            50% {
                border-color: rgba(245, 158, 11, 0.8);
                box-shadow: inset 0 0 40px rgba(245, 158, 11, 0.4);
            }
        }
        
        @keyframes pulse {
            0%, 100% { transform: scale(1); opacity: 1; }
            50% { transform: scale(1.1); opacity: 0.8; }
        }
        
        @keyframes progressIndeterminate {
            0% { transform: translateX(-100%) scaleX(0.2); }
            50% { transform: translateX(0%) scaleX(1); }
            100% { transform: translateX(100%) scaleX(0.2); }
        }
        
        @keyframes spin {
            from {
                transform: rotate(0deg);
            }
            to {
                transform: rotate(360deg);
            }
        }
        
        @keyframes overlayPulse {
            0%, 100% {
                opacity: 1;
            }
            50% {
                opacity: 0.8;
            }
        }
        
        @keyframes neonBorder {
            0% {
                background-position: 0% 50%;
            }
            50% {
                background-position: 100% 50%;
            }
            100% {
                background-position: 0% 50%;
            }
        }
        
        @keyframes badgeNeonPulse {
            0%, 100% {
                transform: scale(1);
                box-shadow: 
                    0 0 20px rgba(245, 158, 11, 0.6),
                    0 0 40px rgba(245, 158, 11, 0.3),
                    inset 0 0 10px rgba(255, 255, 255, 0.2);
            }
            50% {
                transform: scale(1.05);
                box-shadow: 
                    0 0 30px rgba(245, 158, 11, 0.8),
                    0 0 60px rgba(245, 158, 11, 0.5),
                    inset 0 0 15px rgba(255, 255, 255, 0.3);
            }
        }
        
        @keyframes blink {
            0%, 100% { opacity: 1; }
            50% { opacity: 0.3; }
        }
        
        @keyframes textGlow {
            0%, 100% {
                text-shadow: 
                    0 0 10px rgba(245, 158, 11, 0.8),
                    0 0 20px rgba(245, 158, 11, 0.4);
            }
            50% {
                text-shadow: 
                    0 0 20px rgba(245, 158, 11, 1),
                    0 0 40px rgba(245, 158, 11, 0.6);
            }
        }
        
        @keyframes progressFlow {
            0% {
                background-position: 200% 0;
            }
            100% {
                background-position: -200% 0;
            }
        }
        
        @keyframes shine {
            0% {
                left: -100%;
            }
            100% {
                left: 200%;
            }
        }
        
        @keyframes dot1 {
            0%, 20%, 100% { opacity: 0; }
            40% { opacity: 1; }
        }
        
        @keyframes dot2 {
            0%, 40%, 100% { opacity: 0; }
            60% { opacity: 1; }
        }
        
        @keyframes dot3 {
            0%, 60%, 100% { opacity: 0; }
            80% { opacity: 1; }
        }
    `;
    document.head.appendChild(style);
}

// function safeL(key) { ... } - Deprecated, use Core.js version

window.toggleCardStatus = function (cardNumber, currentStatus, failedAttempts) {
    const isBlocking = currentStatus === 'active';

    // Bei JEDER Entsperrung: Zuerst Bank-Check (Server ist die finale Instanz)
    if (!isBlocking) {
        fetchNUI('checkAtBank', {}).then(data => {
            if (data.success) {
                // An der Bank → Modal zeigen (Biometric wenn failed_attempts >= 3)
                const isBiometric = failedAttempts >= 3;
                showSecurityModal(cardNumber, isBlocking, isBiometric);
            } else {
                // Nicht an der Bank → Fehler direkt anzeigen
                showNotification({
                    type: 'error',
                    title: safeL('cards.security_lock_title') || safeL('error'),
                    description: safeL('error_must_visit_pacific_bank')
                });
            }
        });
        return;
    }

    // Sperren: Kein Bank-Check nötig, direkt Modal
    showSecurityModal(cardNumber, isBlocking, false);
};

window.showSecurityModal = function (cardNumber, isBlocking, isBiometric = false) {
    // Remove any existing modals first
    const existing = document.getElementById('securityModal');
    if (existing) existing.remove();

    // Show Confirmation
    const modalContent = `
        <div class="security-modal-container" id="securityModal">
            <div class="security-modal ${isBlocking ? 'danger' : 'success'}">
                <div class="security-icon-large">
                    <i class="fas ${isBlocking ? 'fa-lock' : 'fa-unlock-alt'}"></i>
                </div>
                <h2>${isBlocking ? safeL('security.block_confirm_title_block') : safeL('security.block_confirm_title_unblock')}</h2>
                <p>
                    ${isBlocking ? safeL('security.block_warning') : safeL('security.unblock_warning')}
                </p>
                <div class="security-actions">
                    <button class="btn-security btn-cancel" onclick="closeSecurityModal()">${safeL('common.cancel')}</button>
                    <button class="btn-security ${isBlocking ? 'btn-danger' : 'btn-success'}" 
                            style="${!isBlocking ? 'background: #10B981; color: white;' : ''}"
                            onclick="confirmCardStatusChange('${cardNumber}', ${isBlocking}, ${isBiometric})">
                        ${isBlocking ? safeL('security.btn_block') : (isBiometric ? safeL('security.btn_biometric') : safeL('security.btn_unblock'))}
                    </button>
                </div>
            </div>
        </div>
    `;

    const container = document.createElement('div');
    container.innerHTML = modalContent;
    document.body.appendChild(container.firstElementChild);
};

window.closeSecurityModal = function () {
    const modal = document.getElementById('securityModal');
    if (modal) modal.remove();
};

// Sound Helper
function playSound(soundName, soundSet) {
    fetchNUI('playSound', { sound: soundName, soundSet: soundSet });
}

window.confirmCardStatusChange = function (cardNumber, isBlocking, isBiometric = false) {
    closeSecurityModal();

    // Start the High-End Process Window
    showProcessWindow(isBlocking, () => {
        // ACTUAL Server Action happens AFTER visual process
        fetchNUI('blockCard', { cardNumber: cardNumber, block: isBlocking }).then(data => {
            if (data.success) {
                // Show Success State in Process Window
                const processBox = document.querySelector('.process-inner');
                if (processBox) {
                    playSound('Hack_Success', 'DLC_HEIST_HACKING_SNAKE_SOUNDS');

                    // If Biometric, use Cyan color
                    const colorVar = isBiometric ? '#00f3ff' : (isBlocking ? 'var(--danger)' : 'var(--success)');
                    // Logic: Locking = Red/Danger, Unlocking = Green/Success
                    const iconClass = isBlocking ? 'fa-lock' : 'fa-unlock';

                    const successHTML = `
                        <div class="process-success">
                            <i class="fas ${iconClass} success-icon-big" style="color: ${colorVar} !important; text-shadow: 0 0 20px ${colorVar};"></i>
                            <div class="process-title" style="color: ${colorVar}">
                                ${isBlocking ? safeL('security.card_locked') : (isBiometric ? safeL('security.identity_verified') : safeL('security.card_unlocked'))}
                            </div>
                        </div>
                    `;
                    processBox.innerHTML += successHTML;
                }

                // Wait 1.5s then close and reload
                setTimeout(() => {
                    closeProcessWindow();
                    loadCards(); // Reload UI
                }, 1500);

            } else {
                // Error handling
                playSound('Hack_Failed', 'DLC_HEIST_HACKING_SNAKE_SOUNDS');
                closeProcessWindow();
                showNotification({ type: 'error', title: safeL('common.error'), description: safeL(data.error || 'errors.generic') });
            }
        });
    }, isBiometric ? 'biometric' : 'standard');
};

function closeProcessWindow() {
    const overlay = document.getElementById('processOverlay');
    const crt = document.getElementById('crtOverlay');
    const app = document.getElementById('app');

    if (overlay) overlay.remove();
    if (crt) crt.remove();
    if (app) app.classList.remove('blurred-hidden');
}

function showProcessWindow(isBlocking, onComplete, mode = 'standard') { // mode: 'standard' | 'biometric' | 'identity_verification'
    // 1. Isolation
    const app = document.getElementById('app');
    if (app) app.classList.add('blurred-hidden');

    const isBiometric = mode === 'biometric';
    const isIdentity = mode === 'identity_verification';

    // Remove old overlays if any
    const oldOverlay = document.getElementById('processOverlay');
    if (oldOverlay) oldOverlay.remove();
    const oldCRT = document.getElementById('crtOverlay');
    if (oldCRT) oldCRT.remove();

    // Premium Overlay
    const overlay = document.createElement('div');
    overlay.id = 'processOverlay';
    overlay.className = 'freeze-overlay'; // Reuse fade-in
    overlay.style.background = 'transparent'; // Transparent background
    overlay.style.backdropFilter = 'none'; // No blur
    overlay.style.zIndex = '100000';
    overlay.style.pointerEvents = 'none'; // Allow clicks to pass through outside (optional, but good for "floating" feel)
    overlay.style.display = 'flex';
    overlay.style.alignItems = 'center';
    overlay.style.justifyContent = 'center';

    // Determine Icon and Title based on Mode
    let headerIcon = 'fas fa-cog';
    let headerTitle = safeL('security.process_title');
    let accentColor = '#6C5DD3'; // Default Purple

    if (isBlocking) {
        headerIcon = 'fas fa-lock';
        headerTitle = safeL('security.block_title');
        accentColor = '#ef4444'; // Red
    } else if (isBiometric) {
        headerIcon = 'fas fa-fingerprint';
        headerTitle = safeL('security.biometric_title');
        accentColor = '#00f3ff'; // Cyan
    } else if (isIdentity) {
        headerIcon = 'fas fa-user-shield';
        headerTitle = safeL('security.identity_title');
        accentColor = '#10b981'; // Green
    }

    overlay.innerHTML = `
        <div style="
            width: 450px;
            background: linear-gradient(135deg, rgba(30, 30, 40, 0.95) 0%, rgba(20, 20, 25, 0.98) 100%);
            border: 1px solid rgba(255, 255, 255, 0.1);
            border-top: 1px solid ${accentColor};
            border-radius: 20px;
            padding: 40px 30px;
            text-align: center;
            box-shadow: 0 30px 80px rgba(0,0,0,0.8), 0 0 40px ${accentColor}20;
            position: relative;
            transform: translateY(0);
            animation: slideUp 0.4s cubic-bezier(0.175, 0.885, 0.32, 1.275);
        ">
            <!-- Loading Spinner Ring -->
            <div style="position: relative; width: 100px; height: 100px; margin: 0 auto 30px;">
                <svg viewBox="0 0 100 100" style="width: 100%; height: 100%; transform: rotate(-90deg);">
                    <circle cx="50" cy="50" r="45" fill="none" stroke="rgba(255,255,255,0.05)" stroke-width="6" />
                    <circle cx="50" cy="50" r="45" fill="none" stroke="${accentColor}" stroke-width="6" stroke-dasharray="283" stroke-dashoffset="283" style="animation: dash 2s ease-in-out infinite;" />
                </svg>
                <div style="position: absolute; top: 50%; left: 50%; transform: translate(-50%, -50%); color: ${accentColor}; font-size: 32px;">
                    <i class="${headerIcon}"></i>
                </div>
            </div>

            <h2 style="font-size: 24px; font-weight: 700; color: #fff; margin-bottom: 5px; letter-spacing: 0.5px;">${headerTitle}</h2>
            <p style="color: rgba(255,255,255,0.5); font-size: 13px; margin-bottom: 30px; text-transform: uppercase; letter-spacing: 1px; font-weight: 600;">
                <span id="processPercentage">0%</span> - ${safeL('common.please_wait')}
            </p>

            <!-- Steps Container -->
            <div id="processLog" style="text-align: left; display: flex; flex-direction: column; gap: 12px; min-height: 180px;">
                <!-- Steps injected here -->
            </div>
            
            <style>
                @keyframes dash {
                    0% { stroke-dashoffset: 283; }
                    50% { stroke-dashoffset: 70; }
                    100% { stroke-dashoffset: 283; transform: rotate(360deg); }
                }
                .process-step {
                    display: flex; align-items: center; gap: 15px;
                    padding: 12px 15px;
                    background: rgba(255,255,255,0.03);
                    border-radius: 10px;
                    opacity: 0;
                    transform: translateX(-10px);
                    animation: fadeSlideIn 0.3s forwards;
                    border-left: 3px solid transparent;
                    transition: all 0.3s;
                }
                .process-step.active {
                    background: rgba(255,255,255,0.08);
                    border-left: 3px solid ${accentColor};
                }
                .process-step.done {
                    background: ${accentColor}15;
                    border-left: 3px solid ${accentColor};
                }
                .step-icon {
                    width: 24px; height: 24px; display: flex; align-items: center; justify-content: center;
                    border-radius: 50%; background: rgba(0,0,0,0.3); color: rgba(255,255,255,0.3);
                    font-size: 11px;
                }
                .process-step.done .step-icon {
                    background: ${accentColor}; color: #fff;
                }
                .process-step.active .step-icon {
                    color: ${accentColor}; background: rgba(255,255,255,0.1);
                    animation: pulse 1s infinite;
                }
                .step-text { font-size: 14px; color: rgba(255,255,255,0.7); font-weight: 500; }
                .process-step.done .step-text { color: #fff; }
                
                @keyframes fadeSlideIn { to { opacity: 1; transform: translateX(0); } }
            </style>
        </div>
    `;

    document.body.appendChild(overlay);

    // Sequence Logic
    let steps = [];

    if (isBiometric) {

        if (isAtmMode && (isIdentity === undefined)) {
            steps = [
                { text: L('security.process_step_1_atm'), icon: 'fa-eye', delay: 1500 }, // Retina
                { text: L('security.process_step_2_atm'), icon: 'fa-fingerprint', delay: 1500 }, // Biometric
                { text: L('security.process_step_3_atm'), icon: 'fa-shield-alt', delay: 1000 }, // Rights
                { text: L('security.process_step_4_atm'), icon: 'fa-check', delay: 800 } // Access granted
            ];
        } else if (isIdentity) {
            steps = [
                { text: L('security.process_step_1_id'), icon: 'fa-university', delay: 800 },
                { text: L('security.process_step_2_id'), icon: 'fa-database', delay: 1500 },
                { text: L('security.process_step_3_id'), icon: 'fa-id-card', delay: 1500 },
                { text: L('security.process_step_4_id'), icon: 'fa-unlock', delay: 1200 },
                { text: L('security.process_step_5_id'), icon: 'fa-check-circle', delay: 800 }
            ];
        } else if (isBlocking) {
            steps = [
                { text: L('security.process_step_1_block'), icon: 'fa-exclamation-triangle', delay: 800 },
                { text: L('security.process_step_2_block'), icon: 'fa-lock', delay: 1000 },
                { text: L('security.process_step_3_block'), icon: 'fa-snowflake', delay: 1200 },
                { text: L('security.process_step_4_block'), icon: 'fa-wifi', delay: 1000 },
                { text: L('security.process_step_5_block'), icon: 'fa-ban', delay: 800 }
            ];
        } else {
            // Standard
            steps = [
                { text: L('security.process_step_1'), icon: 'fa-cog', delay: 800 },
                { text: L('security.process_step_2'), icon: 'fa-search-dollar', delay: 1000 },
                { text: L('security.process_step_3'), icon: 'fa-shield-alt', delay: 1000 },
                { text: L('security.process_step_4'), icon: 'fa-check', delay: 800 }
            ];
        }

        if (!isBlocking) {

        }



        const logContainer = document.getElementById('processLog');
        let currentDelay = 0;

        // Total Duration for Percentage Calc
        const totalDuration = steps.reduce((acc, step) => acc + step.delay, 0);
        let elapsed = 0;
        const percentageEl = document.getElementById('processPercentage');

        // Percentage Animation Interval
        const progressInterval = setInterval(() => {
            elapsed += 50;
            let percent = Math.min(Math.floor((elapsed / totalDuration) * 100), 100);
            if (percentageEl) percentageEl.textContent = percent + '%';
            if (elapsed >= totalDuration) clearInterval(progressInterval);
        }, 50);

        steps.forEach((step, index) => {
            setTimeout(() => {
                // Create Step Element
                const stepEl = document.createElement('div');
                stepEl.className = 'process-step active';
                stepEl.innerHTML = `
                <div class="step-icon"><i class="fas fa-circle-notch fa-spin"></i></div>
                <div class="step-text">${step.text}</div>
            `;
                logContainer.appendChild(stepEl);

                // Mark previous as done
                const prev = logContainer.children[index - 1];
                if (prev) {
                    prev.classList.remove('active');
                    prev.classList.add('done');
                    prev.querySelector('.step-icon').innerHTML = `<i class="fas fa-check"></i>`;
                }

                // Play Sound
                if (typeof playSound === 'function') {
                    if (index === steps.length - 1) {
                        playSound('Hack_Success', 'DLC_HEIST_HACKING_SNAKE_SOUNDS');
                    } else {
                        playSound('SELECT', 'HUD_FRONTEND_DEFAULT_SOUNDSET');
                    }
                }

                // Handle Last Step Completion
                if (index === steps.length - 1) {
                    setTimeout(() => {
                        stepEl.classList.remove('active');
                        stepEl.classList.add('done');
                        stepEl.querySelector('.step-icon').innerHTML = `<i class="fas fa-check"></i>`;

                        setTimeout(() => {
                            closeProcessWindow();
                            if (onComplete) onComplete();
                        }, 800);
                    }, step.delay);
                }

            }, currentDelay);

            currentDelay += step.delay;
        });
    }


    function closeProcessWindow() {
        const overlay = document.getElementById('processOverlay');
        const app = document.getElementById('app');

        if (overlay) {
            overlay.style.opacity = '0';
            overlay.style.transform = 'scale(0.95)';
            overlay.style.transition = 'all 0.3s';
            setTimeout(() => overlay.remove(), 300);
        }

        if (app) app.classList.remove('blurred-hidden');
    }
}

function showCreateCardModal() {
    const content = `
        <style>
            .card-creation-container {
                text-align: center;
                background: linear-gradient(135deg, #0f172a 0%, #000 100%);
                padding: 40px;
                border-radius: 20px;
                border: 1px solid rgba(245, 158, 11, 0.2);
                box-shadow: 
                    0 20px 60px rgba(0,0,0,0.8),
                    inset 0 0 40px rgba(245, 158, 11, 0.05);
                position: relative;
                overflow: hidden;
            }

            .card-creation-container::before {
                content: '';
                position: absolute;
                top: 0;
                left: 0;
                width: 100%;
                height: 2px;
                background: linear-gradient(90deg, transparent, #f59e0b, transparent);
                animation: scanLaser 4s linear infinite;
            }

            .card-creation-header {
                margin-bottom: 30px;
                position: relative;
            }

            .card-creation-title {
                font-size: 24px;
                font-weight: 800;
                color: #fff;
                margin: 0;
                text-transform: uppercase;
                letter-spacing: 2px;
                text-shadow: 0 0 20px rgba(245, 158, 11, 0.4);
            }
            
            .card-creation-subtitle {
                color: #94a3b8;
                font-size: 13px;
                margin-top: 5px;
                letter-spacing: 1px;
            }

            .card-creation-icon {
                font-size: 40px;
                color: #f59e0b;
                margin-bottom: 15px;
                animation: float 3s ease-in-out infinite;
                filter: drop-shadow(0 0 15px rgba(245, 158, 11, 0.5));
            }

            .card-types-grid {
                display: flex;
                gap: 15px;
                justify-content: center;
                margin-bottom: 30px;
            }

            .card-type-option {
                flex: 1;
                background: rgba(30, 41, 59, 0.6);
                border: 1px solid rgba(255, 255, 255, 0.1);
                border-radius: 12px;
                padding: 20px 15px;
                cursor: pointer;
                transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
                position: relative;
                overflow: hidden;
            }

            .card-type-option:hover {
                background: rgba(245, 158, 11, 0.1);
                border-color: rgba(245, 158, 11, 0.4);
                transform: translateY(-5px);
            }

            .card-type-option.selected {
                background: rgba(245, 158, 11, 0.15);
                border-color: #f59e0b;
                box-shadow: 0 0 30px rgba(245, 158, 11, 0.2);
                transform: translateY(-5px) scale(1.02);
            }

            .card-type-option .card-icon {
                font-size: 28px;
                margin-bottom: 10px;
                transition: all 0.3s ease;
            }

            .card-type-option.selected .card-icon {
                transform: scale(1.1);
                filter: drop-shadow(0 0 10px rgba(245, 158, 11, 0.6));
            }

            .card-type-label {
                font-weight: 700;
                font-size: 14px;
                text-transform: uppercase;
                letter-spacing: 1px;
                margin-bottom: 5px;
            }

            .card-type-details {
                font-size: 11px;
                color: #94a3b8;
                line-height: 1.5;
            }
            
            .construction-time {
                font-size: 10px;
                color: #f59e0b;
                margin-top: 8px;
                font-weight: 600;
                padding-top: 8px;
                border-top: 1px solid rgba(255, 255, 255, 0.1);
            }

            .pin-input-group {
                background: rgba(0, 0, 0, 0.3);
                padding: 20px;
                border-radius: 15px;
                border: 1px solid rgba(255, 255, 255, 0.05);
                margin-bottom: 30px;
            }

            .pin-dots-container {
                display: flex;
                gap: 15px;
                justify-content: center;
                margin-bottom: 15px;
            }

            .pin-dot {
                width: 15px;
                height: 15px;
                border-radius: 50%;
                background: rgba(255, 255, 255, 0.1);
                border: 2px solid rgba(255, 255, 255, 0.2);
                transition: all 0.2s ease;
            }

            .pin-dot.filled {
                background: #f59e0b;
                border-color: #f59e0b;
                box-shadow: 0 0 10px rgba(245, 158, 11, 0.6);
            }

            .pin-input-field {
                opacity: 0;
                position: absolute;
                width: 1px; 
                height: 1px;
            }

            .create-card-btn {
                background: linear-gradient(135deg, #f59e0b 0%, #d97706 100%);
                color: white;
                border: none;
                padding: 18px 40px;
                border-radius: 12px;
                font-size: 16px;
                font-weight: 800;
                letter-spacing: 2px;
                text-transform: uppercase;
                width: 100%;
                cursor: pointer;
                transition: all 0.3s ease;
                box-shadow: 0 10px 30px rgba(245, 158, 11, 0.3);
                position: relative;
                overflow: hidden;
            }
            
            .create-card-btn::after {
                content: '';
                position: absolute;
                top: 0;
                left: -100%;
                width: 100%;
                height: 100%;
                background: linear-gradient(90deg, transparent, rgba(255,255,255,0.4), transparent);
                transition: 0.5s;
            }
            
            .create-card-btn:hover::after {
                left: 100%;
            }

            .create-card-btn:hover {
                transform: translateY(-2px);
                box-shadow: 0 15px 40px rgba(245, 158, 11, 0.5);
            }
            
            .create-card-btn:active {
                transform: scale(0.98);
            }
        </style>
        
        <div class="card-creation-container">
            <div class="card-creation-header">
                <div class="card-creation-icon"><i class="fas fa-microchip"></i></div>
                <h2 class="card-creation-title">${safeL('card_creation.title')}</h2>
                <p class="card-creation-subtitle">SECURE FABRICATION MODULE</p>
            </div>

            <div class="card-types-grid enhanced-selection">
                ${(function () {
            const config = window.bankingConfig || {};
            const cardsConfig = config.Cards || {};
            const types = cardsConfig.Types || {
                standard: { label: 'Standard', ConstructionTime: 2 },
                gold: { label: 'Gold', ConstructionTime: 5 },
                platinum: { label: 'Platinum', ConstructionTime: 10 }
            };

            let html = '';
            const order = ['standard', 'gold', 'platinum'];

            order.forEach(key => {
                const data = types[key];
                if (!data) return;

                // Icon mapping
                let icon = 'fa-credit-card';
                let color = '#fff';
                if (key === 'gold') { icon = 'fa-gem'; color = '#FFD700'; }
                if (key === 'platinum') { icon = 'fa-crown'; color = '#E5E4E2'; }
                // Prioritize Config, then hardcoded fallback
                // Config structure from Lua: Config.Cards.Types[key].limit, .fee, etc.
                const conf = (types[key] || {});

                // Read values safely
                const limitVal = (conf.withdrawLimit !== undefined) ? conf.withdrawLimit :
                    (conf.dailyLimit !== undefined) ? conf.dailyLimit :
                        (key === 'platinum' ? 100000 : (key === 'gold' ? 25000 : 5000));

                const feeVal = (conf.fee !== undefined) ? conf.fee :
                    (key === 'platinum' ? 2500 : (key === 'gold' ? 500 : 0));

                const timeVal = (conf.ConstructionTime !== undefined) ? conf.ConstructionTime :
                    (key === 'platinum' ? 10 : (key === 'gold' ? 5 : 2));

                html += `
                        <div class="card-type-option ${key === 'standard' ? 'selected' : ''}" data-type="${key}" data-fee="${feeVal}" onclick="selectCardTypeEnhanced(this, '${key}')">
                            <div class="card-icon" style="color: ${color};"><i class="fas ${icon}"></i></div>
                            <div class="card-type-label" style="color: ${color};">${data.label || key.toUpperCase()}</div>
                            <div class="card-type-details">
                                Limit: €${limitVal.toLocaleString()}<br>
                                Fee: €${feeVal.toLocaleString()}
                            </div>
                            <div class="construction-time">
                                <i class="fas fa-clock"></i> Dauer: ${timeVal} MIN
                            </div>
                        </div>
                        `;
            });

            return html;
        })()}
            </div>

            <div class="pin-input-group" onclick="document.getElementById('cardPinInput').focus()">
                <label style="color: #64748b; font-size: 11px; text-transform: uppercase; letter-spacing: 1px; display: block; margin-bottom: 10px;">Security PIN Configuration</label>
                <div class="pin-dots-container">
                    <div class="pin-dot" id="pinDot1"></div>
                    <div class="pin-dot" id="pinDot2"></div>
                    <div class="pin-dot" id="pinDot3"></div>
                    <div class="pin-dot" id="pinDot4"></div>
                </div>
                <input type="password" 
                       id="cardPinInput" 
                       class="pin-input-field" 
                       maxlength="4" 
                       placeholder=""
                       autocomplete="off"
                       oninput="updatePinDots(this.value)">
                <div style="font-size: 10px; color: #475569; margin-top: 5px;">CLICK to enter 4-digit PIN</div>
            </div>

            <button class="create-card-btn" onclick="submitCreateCard()">
                <i class="fas fa-rocket" style="margin-right: 10px;"></i>
                INITIATE PRODUCTION (€0)
            </button>
        </div>
    `;

    // Ensure updatePinDots is global or attached to window so oninput works
    window.updatePinDots = function (value) {
        if (!value) value = '';
        for (let i = 1; i <= 4; i++) {
            const dot = document.getElementById('pinDot' + i);
            if (dot) {
                if (value.length >= i) {
                    dot.classList.add('filled');
                } else {
                    dot.classList.remove('filled');
                }
            }
        }
    };

    window.selectedCardType = 'standard';

    window.submitCreateCard = function () {
        const type = window.selectedCardType;
        const pinInput = document.getElementById('cardPinInput');
        const pin = pinInput ? pinInput.value : '';

        if (!type || !pin || pin.length !== 4) {
            showNotification({ type: 'warning', title: safeL('creation.incomplete'), description: safeL('creation.enter_pin_error') });
            if (pinInput) {
                pinInput.style.borderColor = '#ef4444';
                pinInput.style.transform = 'translateX(5px)';
                setTimeout(() => { pinInput.style.transform = 'translateX(-5px)'; }, 50);
                setTimeout(() => { pinInput.style.transform = 'translateX(5px)'; }, 100);
                setTimeout(() => { pinInput.style.transform = 'translateX(0)'; pinInput.style.borderColor = ''; }, 150);
            }
            return;
        }

        // Close the creation modal first
        closeModal(true);

        // Create card immediately on server
        fetchNUI('createCard', { cardType: type, pin: pin }).then(data => {
            if (data.success) {
                // Immediately reload cards - the new card will have 'pending' status from server
                loadCards();

                // Show immediate feedback that process started
                showNotification({ type: 'info', title: safeL('common.success'), description: 'Produktion gestartet...' });

            } else {
                fetchNUI('playSound', { sound: 'Hack_Failed', soundSet: 'DLC_HEIST_HACKING_SNAKE_SOUNDS' });
                let errorMsg = L(data.error);
                if (errorMsg === data.error) errorMsg = L('error_generic');
                showNotification({ type: 'error', title: safeL('common.error'), description: errorMsg });
            }
        });
    };

    window.selectCardTypeEnhanced = function (el, type) {
        document.querySelectorAll('.card-type-option').forEach(card => {
            card.classList.remove('selected');
        });

        el.classList.add('selected');
        window.selectedCardType = type;

        // Update button fee
        const fee = el.getAttribute('data-fee');
        const btn = document.querySelector('.create-card-btn');
        if (btn && fee) {
            btn.innerHTML = `<i class="fas fa-rocket" style="margin-right: 10px;"></i> INITIATE PRODUCTION (€${parseInt(fee).toLocaleString()})`;
        }
    };

    window.createConfetti = function () {
        const colors = ['#6C5DD3', '#8B5CF6', '#10b981', '#f59e0b', '#ef4444', '#3b82f6'];
        const confettiCount = 50;

        for (let i = 0; i < confettiCount; i++) {
            const confetti = document.createElement('div');
            confetti.className = 'confetti-piece';
            confetti.style.left = Math.random() * 100 + 'vw';
            confetti.style.top = '-10px';
            confetti.style.backgroundColor = colors[Math.floor(Math.random() * colors.length)];
            confetti.style.animationDelay = Math.random() * 0.5 + 's';
            confetti.style.animationDuration = (Math.random() * 2 + 2) + 's';

            document.body.appendChild(confetti);

            setTimeout(() => {
                confetti.remove();
            }, 5000);
        }
    };

    showModal(L('create_card'), content, null, null, null, true); // Hide default buttons

    setTimeout(() => {
        const pinInput = document.getElementById('cardPinInput');
        if (pinInput) {
            pinInput.addEventListener('input', (e) => {
                const value = e.target.value;
                const dots = [
                    document.getElementById('pinDot1'),
                    document.getElementById('pinDot2'),
                    document.getElementById('pinDot3'),
                    document.getElementById('pinDot4')
                ];

                dots.forEach((dot, index) => {
                    if (index < value.length) {
                        dot.classList.add('filled');
                    } else {
                        dot.classList.remove('filled');
                    }
                });
            });
        }
    }, 100);
}

// Helper to handle visual selection
window.selectCardType = function (el, type) {
    document.querySelectorAll('.selection-card').forEach(c => c.classList.remove('active'));
    el.classList.add('active');
    window.selectedCardType = type;
};

// PIN Change Logic
window.openChangePinModal = function (cardNumber) {
    const content = `
        <div class="pin-change-form" style="text-align: left;">
            <div class="form-group mb-4">
                <label style="display: block; margin-bottom: 8px; font-size: 14px; color: var(--text-secondary);">${safeL('creation.current_pin')}</label>
                <input type="password" id="oldPinInput" class="modal-input" maxlength="4" placeholder="****" style="text-align: center; letter-spacing: 5px; font-size: 20px; width: 100%;">
            </div>
            
            <div class="form-group mb-4">
                <label style="display: block; margin-bottom: 8px; font-size: 14px; color: var(--text-secondary);">${safeL('creation.new_pin')}</label>
                <input type="password" id="newPinInput" class="modal-input" maxlength="4" placeholder="****" style="text-align: center; letter-spacing: 5px; font-size: 20px; width: 100%;">
            </div>

            <div style="text-align: center; margin-top: 15px; display: flex; justify-content: center; gap: 15px; align-items: center;">
                <a href="#" onclick="closeModal(true); return false;" style="color: var(--text-secondary); font-size: 13px; text-decoration: none;">${safeL('common.cancel')}</a>
                <span style="color: var(--text-secondary);">|</span>
                <a href="#" onclick="requestPinReset('${cardNumber}'); return false;" style="color: var(--primary); font-size: 13px; text-decoration: none; border-bottom: 1px dashed var(--primary);">${safeL('creation.forgot_pin')}</a>
            </div>
            
            <div class="security-note" style="margin-top: 20px; font-size: 12px; color: var(--danger); background: rgba(255, 71, 87, 0.1); padding: 10px; border-radius: 6px;">
                <i class="fas fa-exclamation-triangle"></i> <strong>${safeL('common.warning')}:</strong> ${safeL('security.warning_pin_limit')}
            </div>
        </div>
    `;

    showModal(safeL('creation.change_pin'), content, () => {
        const oldPin = document.getElementById('oldPinInput').value;
        const newPin = document.getElementById('newPinInput').value;

        if (!oldPin || oldPin.length !== 4 || !newPin || newPin.length !== 4) {
            showNotification({ type: 'warning', title: safeL('creation.incomplete'), description: safeL('creation.pin_format_error') });
            return;
        }

        if (oldPin === newPin) {
            showNotification({ type: 'warning', title: safeL('common.error'), description: safeL('creation.pin_mismatch') });

            // Reset fields and add shake animation
            const oldInput = document.getElementById('oldPinInput');
            const newInput = document.getElementById('newPinInput');

            if (oldInput) {
                oldInput.value = '';
                oldInput.classList.add('error-shake');
            }
            if (newInput) {
                newInput.value = '';
                newInput.classList.add('error-shake');
            }

            setTimeout(() => {
                if (oldInput) {
                    oldInput.classList.remove('error-shake');
                    oldInput.focus(); // Focus back to first field
                }
                if (newInput) newInput.classList.remove('error-shake');
            }, 500);

            // Unlock modal for retry
            if (typeof resetModalLoading === 'function') resetModalLoading();

            return;
        }

        // Callback Logic
        fetchNUI('changePin', { cardNumber: cardNumber, oldPin: oldPin, newPin: newPin }).then(data => {
            if (data.success) {
                showNotification({ type: 'success', title: safeL('common.success'), description: safeL('creation.pin_changed_success') });
                closeModal();
            } else {
                showNotification({ type: 'error', title: safeL('common.error'), description: safeL(data.error || 'errors.generic') });

                // Clear inputs on error and focus first field
                const oldInput = document.getElementById('oldPinInput');
                const newInput = document.getElementById('newPinInput');

                // Clear fields and add shake animation
                if (oldInput) {
                    oldInput.value = '';
                    oldInput.classList.add('error-shake');
                }
                if (newInput) {
                    newInput.value = '';
                    newInput.classList.add('error-shake');
                }

                setTimeout(() => {
                    if (oldInput) {
                        oldInput.classList.remove('error-shake');
                        oldInput.focus(); // Focus first field for retry
                    }
                    if (newInput) newInput.classList.remove('error-shake');
                }, 500);

                // IMPORTANT: Unlock the modal for retry
                if (typeof resetModalLoading === 'function') resetModalLoading();

                // CRITICAL: Account Frozen Logic
                if (data.accountFrozen) {
                    // Close modal after a brief delay to allow user to see the error
                    setTimeout(() => {
                        closeModal();

                        // Trigger Immediate Lockdown Visuals (Blocking Mode)
                        if (typeof showProcessWindow === 'function') {
                            showProcessWindow(true, () => {
                                // After lockdown animation: show frozen UI
                                const app = document.getElementById('app');
                                if (app) {
                                    app.style.opacity = '1'; // Make visible again
                                    app.classList.remove('blurred-hidden'); // Remove blur class
                                }

                                // Update player data status
                                if (typeof playerData !== 'undefined') {
                                    playerData.accountStatus = 'frozen';
                                }

                                // Ensure banking container is visible
                                const bankingContainer = document.getElementById('bankingContainer');
                                if (bankingContainer) {
                                    bankingContainer.style.display = 'flex';
                                }

                                // Navigate to dashboard page
                                if (typeof navigateTo === 'function') {
                                    navigateTo('dashboard');
                                }

                                // Force reload dashboard to show frozen state
                                if (typeof loadDashboard === 'function') {
                                    loadDashboard();
                                }
                            }, 'lockdown');
                        } else {
                            // Fallback if visual module missing
                            console.error('showProcessWindow missing, forcing reload');
                            window.location.reload();
                        }

                        // Play Critical Error Sound
                        if (typeof playSound === 'function') {
                            playSound('QUIT', 'HUD_FRONTEND_DEFAULT_SOUNDSET');
                        }
                    }, 800); // Give user time to see the shake animation

                    return;
                }
            }
        });
    }, safeL('common.confirm'), safeL('common.cancel'), false);
};

window.requestPinReset = function (cardNumber) {
    closeModal();
    // Check if at Pacific Bank
    fetchNUI('requestPinReset', { cardNumber: cardNumber }).then(data => {
        if (data.success) {
            // Allow setting NEW PIN without OLD PIN
            openForceResetModal(cardNumber);
        } else {
            showNotification({ type: 'error', title: safeL('pin_reset.denied'), description: data.error ? safeL(data.error) : safeL('pin_reset.visit_bank') });
        }
    });
};

window.openForceResetModal = function (cardNumber) {
    const content = `
        <div class="pin-change-form" style="text-align: left;">
            <div class="security-note success" style="margin-bottom: 20px; font-size: 12px; color: var(--success); background: rgba(75, 181, 67, 0.1); padding: 10px; border-radius: 6px;">
                <i class="fas fa-check-circle"></i> <strong>${safeL('pin_reset.verified')}</strong>
            </div>
            
            <div class="form-group mb-4">
                <label style="display: block; margin-bottom: 8px; font-size: 14px; color: var(--text-secondary);">${safeL('pin_reset.set_new')}</label>
                <input type="password" id="resetPinInput" class="modal-input" maxlength="4" placeholder="****" style="text-align: center; letter-spacing: 5px; font-size: 20px; width: 100%;">
            </div>
        </div>
    `;

    showModal(safeL('pin_reset.set_new'), content, () => {
        const newPin = document.getElementById('resetPinInput').value;
        if (!newPin || newPin.length !== 4) {
            showNotification({ type: 'warning', title: safeL('common.error'), description: safeL('creation.enter_pin_error') });
            return;
        }

        fetchNUI('resetPinConfirm', { cardNumber: cardNumber, newPin: newPin }).then(data => {
            if (data.success) {
                showNotification({ type: 'success', title: safeL('common.success'), description: safeL('pin_reset.success') });
                closeModal();
                loadCards();
            } else {
                showNotification({ type: 'error', title: safeL('common.error'), description: data.error });
            }
        });
    });
};

// Card Deletion Logic
window.showDeleteCardModal = function (cardNumber) {
    const content = `
        <div class="delete-card-confirm" style="text-align: center;">
            <div style="width: 60px; height: 60px; background: rgba(239, 68, 68, 0.1); border-radius: 50%; display: flex; align-items: center; justify-content: center; margin: 0 auto 20px;">
                <i class="fas fa-trash-alt" style="font-size: 28px; color: #EF4444;"></i>
            </div>
            <h3 style="margin-bottom: 10px; color: white;">${safeL('delete_card.title')}</h3>
            <p style="color: rgba(255,255,255,0.6); font-size: 14px; margin-bottom: 24px;">
                ${safeL('delete_card.description')}<br>
                Karte: <span style="font-family: monospace; color: white;">${formatCardNumber(cardNumber)}</span>
            </p>
            <div style="display: flex; gap: 10px; justify-content: center;">
                <button onclick="closeModal(true)" style="padding: 10px 20px; border-radius: 8px; border: 1px solid rgba(255,255,255,0.1); background: rgba(255,255,255,0.05); color: white; cursor: pointer;">${safeL('common.cancel')}</button>
                <button onclick="confirmDeleteCard('${cardNumber}')" style="padding: 10px 20px; border-radius: 8px; border: none; background: #EF4444; color: white; font-weight: 600; cursor: pointer;">${safeL('delete_card.confirm')}</button>
            </div>
        </div>
    `;

    showModal(safeL('delete_card.title'), content, null, null, null, true); // Hide default buttons
};

window.confirmDeleteCard = function (cardNumber) {
    fetchNUI('deleteCard', { cardNumber: cardNumber }).then(data => {
        if (data) { // data is boolean true/false from callback
            closeModal(true); // Keep focus
            showNotification({ type: 'success', title: safeL('common.success'), description: safeL('delete_card.success') });
            loadCards(); // Reload list
        } else {
            showNotification({ type: 'error', title: safeL('common.error'), description: safeL('delete_card.error') });
        }
    });
};

// Print Card Logic
window.printCard = function (cardNumber) {
    if (!cardNumber) return;

    fetchNUI('printCard', { cardNumber: cardNumber }).then(data => {
        if (data.success) {
            fetchNUI('playSound', { sound: 'Hack_Success', soundSet: 'DLC_HEIST_HACKING_SNAKE_SOUNDS' });
        }
    });
};






