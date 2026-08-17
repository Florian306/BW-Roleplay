
// ============================================================================
// Core Module - Global Variables, Utils, Modal System
// ============================================================================



// Global State
let playerData = null;
let config = null;
let locales = {};

// ATM Login State
let currentCard = null;
let enteredPin = "";
let atmCards = [];
let isAtmMode = false;
let isAtBank = false;
let currentLoans = [];

// Modal state
let modalInputs = {};
let currentModalCallback = null;
let isSubmitting = false;

// ============================================================================
// UTILITY FUNCTIONS
// ============================================================================

function L(key) {
    if (!locales) return key;

    // 1. Check exact match (Flat keys like 'lockers.active')
    if (locales[key]) return locales[key];

    // 2. Check if key has dot notation for nested objects (JSON style)
    if (key.includes('.')) {
        const parts = key.split('.');
        let current = locales;
        let found = true;
        for (const part of parts) {
            if (current[part] === undefined) {
                found = false;
                break;
            }
            current = current[part];
        }
        if (found) return current;
    }

    // 3. Check in 'common' for flat key compatibility fallback
    if (locales.common && locales.common[key]) return locales.common[key];

    return key;
}

window.safeL = L;

function formatCardNumber(number) {
    if (!number) return '**** **** **** ****';
    // Split into groups of 4
    return number.match(/.{1,4}/g).join(' ');
}

function formatMoney(amount) {
    if (amount === undefined || amount === null) return '0,00 €';
    try {
        return new Intl.NumberFormat('de-DE', {
            style: 'currency',
            currency: 'EUR'
        }).format(amount);
    } catch (e) {
        console.error('Error formatting money:', e);
        return amount + ' €';
    }
}

// Resource Name validation
let resourceName = 'unicore_banking';

function fetchNUI(eventName, data = {}) {
    // Debug: Check physical card session
    if (eventName === 'withdraw' || eventName === 'deposit') {
        // Debug logs removed for production
    }

    // Intercept API calls if authenticated with physical card
    if (window.physicalCardOwner && window.physicalCardNumber && window.physicalCardPin) {
        if (eventName === 'getAccounts' || eventName === 'getAllAccounts') {
            return fetch(`https://${resourceName}/getCardOwnerAccounts`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    cardNumber: window.physicalCardNumber,
                    pin: window.physicalCardPin
                })
            }).then(resp => resp.json()).catch(err => { });
        }

        if (eventName === 'getCards') {
            return fetch(`https://${resourceName}/getCardOwnerCards`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    cardNumber: window.physicalCardNumber,
                    pin: window.physicalCardPin
                })
            }).then(resp => resp.json()).catch(err => { });
        }

        if (eventName === 'getTransactions' || eventName === 'getRecentTransactions') {
            return fetch(`https://${resourceName}/getCardOwnerTransactions`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    cardNumber: window.physicalCardNumber,
                    pin: window.physicalCardPin,
                    limit: data.limit || (eventName === 'getRecentTransactions' ? 5 : 50)
                })
            }).then(resp => resp.json()).catch(err => { });
        }

        if (eventName === 'deposit') {
            return fetch(`https://${resourceName}/depositToCard`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    cardNumber: window.physicalCardNumber,
                    pin: window.physicalCardPin,
                    amount: data.amount
                })
            }).then(resp => resp.json()).catch(err => { });
        }

        if (eventName === 'withdraw') {
            return fetch(`https://${resourceName}/withdrawFromCard`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    cardNumber: window.physicalCardNumber,
                    pin: window.physicalCardPin,
                    amount: data.amount
                })
            }).then(resp => resp.json()).catch(err => { });
        }
    }

    return fetch(`https://${resourceName}/${eventName}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(data)
    }).then(resp => resp.json()).catch(err => {

    });
}

function showNotification(data) {
    const container = document.getElementById('notifications');
    if (!container) return;

    const notification = document.createElement('div');
    notification.className = `notification ${data.type || 'info'}`;
    notification.innerHTML = `
        <div class="notification-icon">
            <i class="fas fa-${data.type === 'success' ? 'check-circle' : data.type === 'error' ? 'exclamation-circle' : 'info-circle'}"></i>
        </div>
        <div class="notification-content">
            <div class="notification-title">${data.title || ''}</div>
            <div class="notification-description">${data.description || ''}</div>
        </div>
    `;

    container.appendChild(notification);
    setTimeout(() => notification.classList.add('show'), 10);

    setTimeout(() => {
        notification.classList.remove('show');
        setTimeout(() => notification.remove(), 300);
    }, data.duration || 5000);
}

// ============================================================================
// MODAL SYSTEM
// ============================================================================


function showModal(title, content, callback, primaryBtnText, secondaryBtnText, hideButtons) {
    const modal = document.getElementById('modalContainer');
    const modalOverlay = document.querySelector('.modal-overlay');
    const modalTitle = document.getElementById('modalTitle');
    const modalBody = document.getElementById('modalBody');
    const modalFooter = document.querySelector('#modalContainer .modal-footer');
    const btn = document.querySelector('#modalContainer .modal-btn-primary');
    const secondaryBtn = document.querySelector('#modalContainer .modal-btn-secondary');

    if (!modal) return;

    // Add special class for Locker PIN modal
    if (modalOverlay) {
        modalOverlay.classList.remove('locker-pin-modal');
        if (title && (title.toLowerCase().includes('pin') || title.toLowerCase().includes('ändern'))) {
            modalOverlay.classList.add('locker-pin-modal');
        }
    }

    modalTitle.textContent = title;
    modalBody.innerHTML = '';
    modalInputs = {};
    currentModalCallback = callback;
    isSubmitting = false;

    // Reset Footer Visibility
    if (modalFooter) {
        modalFooter.style.display = hideButtons ? 'none' : '';
    }

    // Update Primary Button (Confirm)
    if (btn) {
        btn.classList.remove('hidden');
        btn.style.display = hideButtons ? 'none' : '';
        btn.textContent = primaryBtnText || L('confirm');
    }

    // Update Secondary Button (Cancel)
    if (secondaryBtn) {
        secondaryBtn.classList.remove('hidden');
        secondaryBtn.style.display = hideButtons ? 'none' : '';
        secondaryBtn.textContent = secondaryBtnText || L('cancel');
        secondaryBtn.onclick = () => closeModal(); // Ensure generic close
    }

    if (Array.isArray(content)) {
        // LEGACY MODE (Input Array)
        content.forEach((input) => {
            const inputGroup = document.createElement('div');
            inputGroup.className = 'input-group';

            const label = document.createElement('label');
            label.textContent = input.label;
            inputGroup.appendChild(label);

            let inputElement;
            if (input.type === 'select') {
                inputElement = document.createElement('select');
                input.options.forEach(opt => {
                    const option = document.createElement('option');
                    option.value = opt.value;
                    option.textContent = opt.label;
                    inputElement.appendChild(option);
                });
            } else {
                inputElement = document.createElement('input');
                inputElement.type = input.type || 'text';
                if (input.placeholder) inputElement.placeholder = input.placeholder;
                if (input.value !== undefined) inputElement.value = input.value;
                if (input.min !== undefined) inputElement.min = input.min;
                if (input.max !== undefined) inputElement.max = input.max;
                if (input.step !== undefined) inputElement.step = input.step;
                if (input.minlength !== undefined) inputElement.minLength = input.minlength;
                if (input.maxlength !== undefined) inputElement.maxLength = input.maxlength;
            }

            inputElement.id = input.id;
            inputElement.className = 'modal-input';
            inputGroup.appendChild(inputElement);
            modalBody.appendChild(inputGroup);

            modalInputs[input.id] = inputElement.value;
            inputElement.addEventListener('input', (e) => {
                modalInputs[input.id] = e.target.value;
            });
        });
    } else {
        // HTML STRING MODE
        modalBody.innerHTML = content;
    }

    modal.classList.add('active');
}

function closeModal(keepFocus = false) {
    const modal = document.getElementById('modalContainer');
    if (modal) {
        modal.classList.remove('active');
        modalInputs = {};
        currentModalCallback = null;
        isSubmitting = false;


    }
}

function submitModal() {
    if (isSubmitting) return;
    if (currentModalCallback) {
        isSubmitting = true;
        currentModalCallback();
    }
}

window.resetModalLoading = function () {
    isSubmitting = false;
};

// ============================================================================
// MAIN BANKING FUNCTIONS
// ============================================================================


function startLoadingSequence(onComplete) {
    // Show Loading Screen
    const loadingScreen = document.getElementById('loadingScreen');
    const bankingContainer = document.getElementById('bankingContainer');

    // Hide content initially
    if (bankingContainer) bankingContainer.style.display = 'none';
    if (loadingScreen) loadingScreen.style.display = 'flex';
    // Ensure loading screen is visible
    if (loadingScreen) loadingScreen.style.opacity = '1';

    // Animate Loading Bar
    const loadingBar = document.getElementById('loadingBar');
    const loadingText = document.getElementById('loadingText');
    const loadingStatus = document.getElementById('loadingStatus');

    if (loadingBar) {
        loadingBar.style.width = '0%';
        // Force reflow
        void loadingBar.offsetWidth;
        setTimeout(() => {
            loadingBar.style.width = '100%';
        }, 100);
    }

    // Dynamic Text Animation (Slower & Cooler)
    const steps = [
        { progress: 0, text: L('loading_steps.step1_title'), status: L('loading_steps.step1_status') },
        { progress: 800, text: L('loading_steps.step2_title'), status: L('loading_steps.step2_status') },
        { progress: 1600, text: L('loading_steps.step3_title'), status: L('loading_steps.step3_status') },
        { progress: 2400, text: L('loading_steps.step4_title'), status: L('loading_steps.step4_status') },
        { progress: 3200, text: L('loading_steps.step5_title'), status: L('loading_steps.step5_status') }
    ];

    steps.forEach(step => {
        setTimeout(() => {
            if (loadingText) loadingText.textContent = step.text;
            if (loadingStatus) loadingStatus.textContent = step.status;
        }, step.progress);
    });

    // Simulate Loading (4.0s)
    setTimeout(() => {
        if (loadingScreen) {
            loadingScreen.style.transition = 'opacity 0.5s ease';
            loadingScreen.style.opacity = '0';
            setTimeout(() => {
                loadingScreen.style.display = 'none';
                loadingScreen.style.opacity = '1'; // Reset for next time
                if (loadingBar) loadingBar.style.width = '0%'; // Reset bar
            }, 500);
        }

        if (bankingContainer) {
            bankingContainer.style.display = 'flex';
            bankingContainer.style.animation = 'fadeIn 0.5s ease forwards';
        }

        if (onComplete) onComplete();

    }, 4000); // 4.0s loading time
}


function openBanking() {
    // Hide ATM Login immediately
    const atmLogin = document.getElementById('atmLogin');
    if (atmLogin) atmLogin.style.display = 'none';

    // Show Main App (so loading screen works)
    const app = document.getElementById('app');
    if (app) app.style.display = 'flex';
    document.body.classList.add('active');

    startLoadingSequence(() => {
        updateBalances();
        navigateTo('dashboard');

        // Initialize account switcher after banking is loaded
        window.dispatchEvent(new Event('banking:initialized'));
    });
}

function closeBanking() {
    const app = document.getElementById('app');
    if (app) app.style.display = 'none';

    document.body.classList.remove('active');
    closeModal();

    // Clear Physical Card Session
    window.physicalCardOwner = null;
    window.physicalCardNumber = null;
    window.physicalCardPin = null;

    // Stop card status polling if active
    if (typeof stopCardStatusPolling === 'function') {
        stopCardStatusPolling();
    }

    fetchNUI('close');
}

function updateBalances() {
    if (!playerData || !playerData.money) return;

    const cashEl = document.getElementById('cashBalance');
    const bankEl = document.getElementById('bankBalance');
    const totalEl = document.getElementById('totalBalance');

    const cash = playerData.money.cash || 0;
    const bank = playerData.money.bank || 0;
    const total = cash + bank;

    if (cashEl) cashEl.textContent = formatMoney(cash);
    if (bankEl) bankEl.textContent = formatMoney(bank);
    if (totalEl) totalEl.textContent = formatMoney(total);
}

function navigateTo(page) {
    if (!page) return;


    document.querySelectorAll('.page').forEach(p => p.classList.remove('active'));


    const pageEl = document.getElementById(`page-${page}`) || document.getElementById(`${page}Page`); // Try both ID formats
    if (pageEl) {
        pageEl.classList.add('active');
    } else {
        console.warn(`Page element not found: ${page}`);
    }

    // Update nav
    document.querySelectorAll('.nav-item').forEach(item => item.classList.remove('active'));
    const navItem = document.querySelector(`button[data-page="${page}"]`);
    if (navItem) navItem.classList.add('active');

    // Load page data
    switch (page) {
        case 'dashboard':
            if (typeof loadDashboard === 'function') loadDashboard();
            break;
        case 'accounts':
            if (typeof loadAccounts === 'function') loadAccounts();
            break;
        case 'transactions':
            if (typeof loadTransactions === 'function') loadTransactions();
            break;
        case 'cards':
            if (typeof loadCards === 'function') loadCards();
            break;
        case 'investments':
            if (typeof loadInvestments === 'function') loadInvestments();
            break;
        case 'market':
            if (typeof loadMarket === 'function') loadMarket();
            break;
        case 'loans':
            if (typeof loadLoans === 'function') loadLoans();
            break;
        case 'savings':
            if (typeof loadSavings === 'function') loadSavings();
            break;
        case 'business':
            if (typeof loadBusiness === 'function') loadBusiness();
            break;
        case 'savings':
            if (typeof loadSavings === 'function') loadSavings();
            break;
        case 'settings':
            if (typeof loadSettings === 'function') loadSettings();
            break;
    }
}

// ============================================================================
// MESSAGE HANDLER
// ============================================================================

function translateUI() {
    // Handle data-locale (Legacy) and data-i18n (New Standard)
    const elements = document.querySelectorAll('[data-locale], [data-i18n]');

    elements.forEach(el => {
        const key = el.getAttribute('data-locale') || el.getAttribute('data-i18n');
        const translation = L(key);

        if (translation && translation !== key) {
            // Keep icon if present
            if (el.children.length > 0 && (el.tagName === 'BUTTON' || el.classList.contains('nav-label'))) {

                const span = el.querySelector('span');
                if (span) {
                    span.textContent = translation;
                } else {

                }
            } else {
                // Check if element has child nodes (like icons) that we shouldn't overwrite
                if (el.children.length === 0) {
                    el.textContent = translation;
                } else {
                    // If it has children (like <i>), we only want to update the text part.
                    // Often wrapped in <span> so check that again
                    const span = el.querySelector('span');
                    if (span) span.textContent = translation;
                }
            }
        }
    });

    // Also translate placeholders
    document.querySelectorAll('input[data-locale], input[data-i18n]').forEach(el => {
        const key = el.getAttribute('data-locale') || el.getAttribute('data-i18n');
        const translation = L(key);
        if (translation && translation !== key) {
            el.placeholder = translation;
        }
    });

    // Translate Loading Text specifically
    const loadingText = document.getElementById('loadingText');
    const loadingStatus = document.getElementById('loadingStatus');
    if (loadingText) loadingText.textContent = L('connecting_server');
    if (loadingStatus) loadingStatus.textContent = L('secure_connection');
}

window.addEventListener('message', function (event) {
    const data = event.data;

    switch (data.action) {
        case 'open':
            playerData = data.data.player;
            config = data.data.config;
            window.bankingConfig = config; // Expose for other modules
            window.hasOxInventory = data.data.hasOxInventory;
            isAtmMode = data.data.isAtm || false;
            window.currentAtmId = data.data.atmId || null;
            isAtBank = data.data.isAtBank || false;

            // Load NUI-side Locales (JSON)
            // Default to 'de' if not specified, or use config.locale if sent
            const initApp = () => {
                // Apply Config Visibility
                if (config) {
                    applyConfigVisibility();
                }

                // Set resource name from Lua if provided
                if (data.data.resourceName) {
                    resourceName = data.data.resourceName;
                }

                // Update Player Name
                const playerNameEl = document.getElementById('playerName');
                if (playerNameEl && playerData) {
                    playerNameEl.textContent = playerData.name || 'Unknown Player';
                }

                if (isAtmMode) {
                    atmCards = data.data.cards || [];

                    // Check for physical cards in inventory (ox_inventory)
                    fetchNUI('getPhysicalCards').then(physicalData => {
                        if (physicalData && physicalData.cards && physicalData.cards.length > 0) {
                            // Physical cards found in inventory

                            // Get list of card numbers in inventory
                            const inventoryCardNumbers = physicalData.cards.map(pc => pc.cardNumber);

                            // Mark existing cards as physical if they're in inventory
                            atmCards = atmCards.map(card => {
                                if (inventoryCardNumbers.includes(card.card_number)) {
                                    // Marking card as physical
                                    return { ...card, isPhysicalCard: true };
                                }
                                return card;
                            });

                            // Add cards from inventory that aren't in database (stolen cards)
                            const existingNumbers = atmCards.map(c => c.card_number);

                            const newPhysicalCards = physicalData.cards.filter(pc => !existingNumbers.includes(pc.cardNumber)).map(pc => ({
                                card_number: pc.cardNumber,
                                card_type: pc.type || 'standard',
                                status: 'active',
                                isPhysicalCard: true,  // Flag to identify physical cards
                                card_name: 'Unknown Holder' // Better default than undefined
                            }));

                            atmCards = [...atmCards, ...newPhysicalCards];
                        }

                        if (typeof showATMLogin === 'function') {
                            showATMLogin();
                        } else {
                            console.error('showATMLogin function missing!');
                        }
                    }).catch(err => {
                        // Fallback if physical card check fails
                        console.warn('Physical card check failed:', err);
                        if (typeof showATMLogin === 'function') {
                            showATMLogin();
                        }
                    });
                } else {
                    // Check if account is frozen FIRST
                    if (playerData && playerData.accountStatus === 'frozen') {

                        openBanking();
                    }
                    // NEW: Account Creation Flow
                    else if (playerData && !playerData.hasAccount) {

                        window.dispatchEvent(new CustomEvent('banking:showAccountCreation'));
                    } else {

                        openBanking();
                    }
                }
            };

            // Load NUI-side Locales (JSON)
            const lang = (config && config.locale) ? config.locale : 'de';

            loadLocales(lang, () => {
                initApp();
            });
            break;

        case 'close':
            closeBanking();
            break;

        case 'refreshSavings':
            if (typeof loadSavings === 'function') {
                loadSavings(); // Reload list

                // If a savings detail modal is effectively open, show notification
                // We don't want to forcefully close it, but if the timer was stuck at "Now", 
                // the user should close and reopen to see new timer.
                // Or we could try to find the timer and update it.
                const timerDisplay = document.getElementById('interest-timer-display');
                if (timerDisplay) {
                    timerDisplay.textContent = 'Zinsen ausgezahlt!';
                    timerDisplay.style.color = '#10B981';

                    // Show notification
                    showNotification({
                        type: 'success',
                        title: 'Zinsen erhalten',
                        description: 'Sparguthaben wurde aktualisiert.'
                    });

                    // Close modal after 1.5s so they can reopen and see update?
                    // No, let them close it on their own.
                }
            }
            break;

        case 'refreshLoans':
            if (typeof loadLoans === 'function') {
                loadLoans();
            }
            break;

        case 'marketUpdate':
            if (typeof updateMarketData === 'function') {
                updateMarketData(data.data);
            }
            break;

        case 'openLockerAccess':
            // Custom UI for Physical Lockers
            const currentLang = (config && config.locale) ? config.locale : 'de';
            loadLocales(currentLang, () => {
                if (typeof openLockerAccessUI === 'function') {
                    openLockerAccessUI(data.data);
                }
            });
            break;
    }
});

// Helper to access nested keys (e.g. L('transactions.deposit'))
function L(key) {
    if (!locales) return key;

    // Check if key has dot notation
    if (key.includes('.')) {
        const parts = key.split('.');
        let current = locales;
        for (const part of parts) {
            if (current[part] === undefined) return key;
            current = current[part];
        }
        return current;
    }

    // Fallback for flat keys (compatibility)
    if (locales[key]) return locales[key];
    // Check in 'common' if not found
    if (locales.common && locales.common[key]) return locales.common[key];

    return key;
}

function safeL(key) {
    return L(key);
}

// ESC Key Handler - always close
document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
        const modal = document.getElementById('modalContainer');
        if (modal && modal.classList.contains('active')) {
            closeModal(true);
        }
        // Always close banking on ESC regardless of modal state
        closeBanking();
    }
});

// Sidebar Navigation Handlers
document.querySelectorAll('.nav-item').forEach(btn => {
    btn.onclick = () => {
        const page = btn.getAttribute('data-page');
        if (page) {
            navigateTo(page);
        }
    };
});

// ============================================================================
// BANK SERVER OFFLINE SCREEN
// ============================================================================

window.addEventListener('message', function (event) {
    if (event.data.action === 'showBigNotification') {
        showBigNotification(event.data.data);
    } else if (event.data.action === 'showServerOffline') {
        showServerOfflineScreen(event.data.data);
    }
});

function showBigNotification(data) {
    // console.log('[BigNotification] Received data:', data);

    // Create notification element
    const notification = document.createElement('div');
    notification.className = 'big-notification';
    notification.style.cssText = `
        position: fixed;
        top: 8%;
        left: 50%;
        transform: translate(-50%, 0) scale(0.8);
        background: linear-gradient(135deg, rgba(26, 26, 32, 0.98) 0%, rgba(20, 20, 25, 0.98) 100%);
        border: 2px solid ${data.color || '#EF4444'};
        border-radius: 16px;
        padding: 40px 60px;
        min-width: 500px;
        max-width: 700px;
        text-align: center;
        z-index: 99999;
        box-shadow: 0 20px 60px rgba(0, 0, 0, 0.5), 0 0 40px ${data.color || '#EF4444'}40;
        opacity: 0;
        animation: bigNotifyIn 0.4s cubic-bezier(0.34, 1.56, 0.64, 1) forwards;
    `;

    notification.innerHTML = `
        <div style="font-size: 64px; margin-bottom: 20px; animation: pulse 2s ease-in-out infinite;">${data.icon || '⚠️'}</div>
        <div style="font-size: 28px; font-weight: 800; color: ${data.color || '#EF4444'}; margin-bottom: 12px; text-transform: uppercase; letter-spacing: 1px;">${data.title || 'Benachrichtigung'}</div>
        <div style="font-size: 18px; color: rgba(255, 255, 255, 0.9); line-height: 1.6;">${data.description || ''}</div>
    `;

    document.body.appendChild(notification);

    // Auto-remove after duration
    setTimeout(() => {
        notification.style.animation = 'bigNotifyOut 0.3s ease-out forwards';
        setTimeout(() => {
            if (notification.parentNode) {
                notification.parentNode.removeChild(notification);
            }
        }, 300);
    }, data.duration || 8000);
}

function showServerOfflineScreen(serverStatus) {
    // Retry if locales not loaded
    // Retry if locales not loaded
    if (Object.keys(locales).length === 0) {
        // console.log('[Unicore] Locales not ready for offline screen, loading defaults...');
        loadLocales(serverStatus.locale || 'de', () => showServerOfflineScreen(serverStatus));
        return;
    }


    const reasonConfig = {
        hack: { icon: '🚨', label: L('offline.reasons.hack'), color: '#EF4444' },
        maintenance: { icon: '⚙️', label: L('offline.reasons.maintenance'), color: '#F59E0B' },
        power_outage: { icon: '⚡', label: L('offline.reasons.power_outage'), color: '#EF4444' },
        ddos: { icon: '💥', label: L('offline.reasons.ddos'), color: '#DC2626' },
        seized: { icon: '🚔', label: L('offline.reasons.seized'), color: '#DC2626' }
    };

    const reason = reasonConfig[serverStatus.reason] || { icon: '⚠️', label: L('offline.reasons.unknown'), color: '#EF4444' };

    let durationText = '';
    if (serverStatus.estimatedUptime && serverStatus.reason) {
        // Only show duration for auto-restore reasons
        const autoRestoreReasons = ['maintenance', 'power_outage', 'ddos'];
        if (autoRestoreReasons.includes(serverStatus.reason)) {
            const remaining = Math.ceil((serverStatus.estimatedUptime - Date.now() / 1000) / 60);
            durationText = `<div class="offline-duration">${L('offline.estimated_duration').replace('{min}', remaining)}</div>`;
        }
    }

    let dateLocale = L('common.date_locale');
    if (!dateLocale || dateLocale.includes('.')) dateLocale = 'en-US';
    const downSince = serverStatus.downSince ? new Date(serverStatus.downSince * 1000).toLocaleTimeString(dateLocale) : L('offline.reasons.unknown');

    const content = `
        <div class="server-offline-screen">
            <div class="offline-icon" style="color: ${reason.color}">
                <i class="fas fa-server" style="font-size: 64px;"></i>
            </div>
            <div class="offline-title" style="color: ${reason.color}">${reason.label}</div>
            <div class="offline-message">
                ${L('offline.message')}
            </div>
            <div class="offline-details">
                <div class="offline-reason">${L('offline.reason')}: ${reason.label}</div>
                <div class="offline-since">${L('offline.since')}: ${downSince}</div>
                ${durationText}
            </div>
        </div>
    `;

    // Use string-based showModal with close button
    showModal(`${reason.icon} ${L('offline.title')}`, content, () => {
        closeModal();
        fetchNUI('close'); // Explicitly tell client to close NUI/Focus
    }, L('offline.close'), null, false);
}

function applyConfigVisibility() {
    if (!config) return;

    // Helper to toggle element visibility
    const toggle = (selector, isEnabled) => {
        const els = document.querySelectorAll(selector);
        els.forEach(el => {
            el.style.display = isEnabled ? '' : 'none';
        });
    };

    // Robust check for both "Enabled" (Lua Config standard) and "enabled" (legacy/lowercase)
    const isModuleEnabled = (moduleConfig) => {
        if (!moduleConfig) return false;
        if (moduleConfig.Enabled !== undefined) return moduleConfig.Enabled === true;
        if (moduleConfig.enabled !== undefined) return moduleConfig.enabled === true;
        return false;
    };

    // Investments
    const investmentsEnabled = isModuleEnabled(config.investments);
    toggle('button[data-page="investments"]', investmentsEnabled);
    if (!investmentsEnabled && document.getElementById('page-investments').classList.contains('active')) {
        navigateTo('dashboard');
    }

    // Savings
    const savingsEnabled = isModuleEnabled(config.savings);
    toggle('button[data-page="savings"]', savingsEnabled);
    if (!savingsEnabled && document.getElementById('page-savings').classList.contains('active')) {
        navigateTo('dashboard');
    }

    // Business
    const businessEnabled = isModuleEnabled(config.business);
    toggle('button[data-page="business"]', businessEnabled);
    if (!businessEnabled && document.getElementById('page-business').classList.contains('active')) {
        navigateTo('dashboard');
    }

    // Loans
    const loansEnabled = config.loans ? isModuleEnabled(config.loans) : true; // Default to true if missing? Or false? Config usually has it.
    toggle('button[data-page="loans"]', loansEnabled);
    if (!loansEnabled && document.getElementById('page-loans').classList.contains('active')) {
        navigateTo('dashboard');
    }

    // Market News Ticker
    const newsEnabled = isModuleEnabled(config.marketNews);
    toggle('#newsTicker', newsEnabled);
}

function loadLocales(lang, callback) {
    // If lang is object (from old code), extract string or default
    const localeName = (typeof lang === 'string') ? lang : 'de';

    // console.log(`[Unicore] Loading locale: locales/${localeName}.json`);

    fetch(`locales/${localeName}.json?v=${Date.now()}`)
        .then(res => res.json())
        .then(json => {
            // console.log('[Unicore] Locale loaded successfully');
            locales = json;
            translateUI();
            if (callback) callback();
        })
        .catch(err => {
            console.error('[Unicore] Failed to load locale, using defaults/empty:', err);
            locales = {};
            translateUI();
            if (callback) callback();
        });
}
window.loadLocales = loadLocales;

// Preload default German locales immediately on page load
loadLocales('de');


