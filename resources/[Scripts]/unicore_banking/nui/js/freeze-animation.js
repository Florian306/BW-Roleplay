// ============================================================================
// Freeze Animation System
// ============================================================================



/**
 * Show countdown animation (3...2...1...)
 * @param {number} count - Starting count
 * @param {function} callback - Called when countdown finishes
 */
window.showCountdown = function (count, callback) {
    const container = document.createElement('div');
    container.className = 'countdown-container';
    document.body.appendChild(container);

    let current = count;

    function displayNumber() {
        container.innerHTML = `
            <div class="countdown-number">${current}</div>
            <div class="countdown-text">${L('frozen.wrong_pin')}</div>
        `;

        // Play sound
        if (typeof playSound === 'function') {
            playSound('TIMER_STOP', 'HUD_MINI_GAME_SOUNDSET');
        }

        current--;

        if (current >= 0) {
            setTimeout(displayNumber, 1000);
        } else {
            // Countdown finished
            container.remove();
            if (callback) callback();
        }
    }

    displayNumber();
};

/**
 * Show freeze overlay with glitch effect
 */
window.showFreezeOverlay = function () {
    const overlay = document.createElement('div');
    overlay.className = 'freeze-overlay shake';
    overlay.innerHTML = `
        <div class="freeze-content">
            <div class="freeze-icon">
                <i class="fas fa-university"></i>
                <i class="fas fa-ban"></i>
            </div>
            <h2 class="glitch-text" data-text="${L('frozen.title')}">${L('frozen.title')}</h2>
            <p class="scary-text">
                ⚠️ ${L('frozen.security_alpha')} ⚠️<br><br>
                ${L('frozen.too_many_attempts')}<br>
                ${L('frozen.account_locked_reason')}
            </p>
            <div class="frozen-instruction">
                <i class="fas fa-map-marker-alt"></i>
                <span>${L('frozen.visit_bank_instruction')}</span>
            </div>
            <button class="freeze-close-btn" onclick="closeFreezeOverlay()">
                ${L('frozen.understood_btn')}
            </button>
        </div>
    `;

    document.body.appendChild(overlay);

    // Play alert sound
    if (typeof playSound === 'function') {
        playSound('Hack_Failed', 'DLC_HEIST_HACKING_SNAKE_SOUNDS');
    }

    // Auto-close after 10 seconds
    setTimeout(() => {
        if (overlay.parentNode) {
            closeFreezeOverlay();
        }
    }, 10000);
};

/**
 * Close freeze overlay
 */
window.closeFreezeOverlay = function () {
    const overlay = document.querySelector('.freeze-overlay');
    if (overlay) {
        overlay.style.opacity = '0';
        setTimeout(() => overlay.remove(), 300);
    }

    // Reload dashboard to show frozen state
    if (typeof loadDashboard === 'function') {
        loadDashboard();
    }

    // Close banking UI completely
    setTimeout(() => {
        if (typeof closeBanking === 'function') {
            closeBanking();
        }
    }, 500);
};

/**
 * Screen shake effect
 */
window.shakeScreen = function () {
    const app = document.getElementById('app');
    if (app) {
        app.classList.add('shake');
        setTimeout(() => app.classList.remove('shake'), 500);
    }
};

/**
 * Create red particles effect
 */
window.createRedParticles = function () {
    const particleCount = 30;

    for (let i = 0; i < particleCount; i++) {
        const particle = document.createElement('div');
        particle.className = 'red-particle';
        particle.style.left = Math.random() * 100 + 'vw';
        particle.style.top = '-10px';
        particle.style.animationDelay = Math.random() * 2 + 's';
        particle.style.animationDuration = (Math.random() * 2 + 2) + 's';

        document.body.appendChild(particle);

        setTimeout(() => particle.remove(), 5000);
    }
};

/**
 * Show frozen account screen (instead of account creation)
 */
window.showFrozenAccountScreen = function () {
    const app = document.getElementById('app');
    const bankingContainer = document.getElementById('bankingContainer');
    const loadingScreen = document.getElementById('loadingScreen');

    if (app) app.style.display = 'flex';
    if (bankingContainer) bankingContainer.style.display = 'none';
    if (loadingScreen) loadingScreen.style.display = 'none';
    document.body.classList.add('active');

    // Show freeze overlay directly
    showFreezeOverlay();
};

/**
 * Complete freeze animation sequence
 */
window.triggerAccountFreezeAnimation = function () {


    // CRITICAL: Update playerData immediately
    if (typeof playerData !== 'undefined' && playerData) {
        playerData.accountStatus = 'frozen';

    }

    // 1. Countdown
    showCountdown(3, () => {
        // 2. Shake screen
        shakeScreen();

        // 3. Create particles
        createRedParticles();

        // 4. Show freeze overlay
        setTimeout(() => {
            showFreezeOverlay();
        }, 500);
    });
};


