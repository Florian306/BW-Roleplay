// ============================================================================
// ATM Module
// ============================================================================



function showATMLogin() {
    const app = document.getElementById('app');
    if (app) app.style.display = 'flex';
    document.body.classList.add('active');

    document.getElementById('atmLogin').style.display = 'flex';
    document.getElementById('atmLogin').style.opacity = '1';
    document.getElementById('bankingContainer').style.display = 'none';
    showCardSelector();
}

function showCardSelector() {
    const list = document.getElementById('atmCardsList');
    if (!list) return;

    list.innerHTML = '';

    document.getElementById('cardSelector').style.display = 'block';
    document.getElementById('pinPad').style.display = 'none';

    atmCards.forEach(card => {
        // FILTER: Only show active, finished cards (No Pending, No Blocked)
        if (card.status !== 'active') return;

        const item = document.createElement('div');
        // Add 'premium-card-item' class for enhanced styling potential
        item.className = `atm-card-item ${card.card_type} premium-card-item`;

        // Icon mapping
        let icon = 'fa-credit-card';
        if (card.card_type === 'gold') icon = 'fa-gem';
        if (card.card_type === 'platinum') icon = 'fa-crown';

        const typeLabel = (L(card.card_type + '_card') || card.card_type).toUpperCase();

        item.innerHTML = `
            <div class="card-bg-glow"></div>
            <div class="card-content-wrapper">
                <div class="card-header">
                     <div class="card-chip-sim"></div>
                     <div class="card-contactless"><i class="fas fa-wifi"></i></div>
                </div>
                
                <div class="card-body">
                    <div class="card-number-fmt">${formatCardNumber(card.card_number)}</div>
                </div>
                
                <div class="card-footer">
                    <div class="card-holder-info">
                        <span class="label">HOLDER</span>
                        <span class="value">${card.card_name || 'VALUED MEMBER'}</span>
                    </div>
                    <div class="card-type-icon">
                        <i class="fas ${icon}"></i>
                        <span class="type-text">${typeLabel}</span>
                    </div>
                </div>
            </div>
        `;

        item.onclick = () => {
            selectCardForLogin(card);
        };
        list.appendChild(item);
    });
}

function selectCardForLogin(card) {
    if (card.status !== 'active') {
        showNotification({
            title: L('error'),
            description: L('error_card_blocked'),
            type: 'error'
        });
        return;
    }

    currentCard = card;
    enteredPin = "";
    updateAtmPinDots();

    document.getElementById('cardSelector').style.display = 'none';
    document.getElementById('pinPad').style.display = 'block';
    document.getElementById('selectedCardNumber').textContent = card.card_number;
}

function appendPin(num) {
    if (enteredPin.length >= 4) return;
    enteredPin += num;
    updateAtmPinDots();

    if (enteredPin.length === 4) {
        setTimeout(submitPin, 200);
    }
}

function clearPin() {
    enteredPin = "";
    updateAtmPinDots();
}

// Eigenständige ATM-Funktion (kein window.updatePinDots – vermeidet Konflikt mit cards.js)
function updateAtmPinDots() {
    // Selektiert nur die Dots innerhalb des #pinPad-Containers
    const pinPad = document.getElementById('pinPad');
    if (!pinPad) return;
    const dots = pinPad.querySelectorAll('.pin-dot');
    dots.forEach((dot, i) => {
        if (i < enteredPin.length) {
            dot.classList.add('active');
        } else {
            dot.classList.remove('active');
        }
    });
}

function submitPin() {
    if (enteredPin.length !== 4) return;

    // Check if this is a physical card (from inventory)
    if (currentCard.isPhysicalCard) {
        // Physical card authentication

        // Use physical card authentication
        fetchNUI('authenticatePhysicalCard', {
            cardNumber: currentCard.card_number,
            pin: enteredPin,
            isAtm: true
        }).then(data => {
            // Auth response received

            if (data.success) {
                // Set global physical card session
                window.physicalCardSession = {
                    isActive: true,
                    cardNumber: currentCard.card_number,
                    pin: enteredPin
                };

                const login = document.getElementById('atmLogin');
                login.style.transition = 'opacity 0.5s ease-out';
                login.style.opacity = '0';

                // Fetch owner data immediately to populate dashboard
                fetchNUI('getCardOwnerData', {
                    cardNumber: data.cardNumber,
                    pin: enteredPin
                }).then(ownerData => {
                    if (ownerData) {
                        playerData = ownerData; // Override global player data

                        // Update UI with owner name
                        const playerNameEl = document.getElementById('playerName');
                        if (playerNameEl) playerNameEl.textContent = ownerData.name;

                        updateBalances();
                    }

                    setTimeout(() => {
                        login.style.display = 'none';

                        // Use Shared Loading Sequence
                        if (typeof startLoadingSequence === 'function') {
                            startLoadingSequence(() => {
                                navigateTo('dashboard');
                            });
                        } else {
                            // Fallback
                            document.getElementById('bankingContainer').style.display = 'flex';
                            navigateTo('dashboard');
                        }
                    }, 500);
                });
            } else {
                clearPin();
                showNotification({
                    title: L('error'),
                    description: L(data.error || 'error_invalid_pin'),
                    type: 'error'
                });
            }
        });
    } else {
        // Normal card verification (player's own card)
        fetchNUI('verifyPin', {
            cardNumber: currentCard.card_number,
            pin: enteredPin
        }).then(data => {
            if (data.success) {
                currentCard = data.card;

                const login = document.getElementById('atmLogin');
                login.style.transition = 'opacity 0.5s ease-out';
                login.style.opacity = '0';

                setTimeout(() => {
                    login.style.display = 'none';

                    // Use Shared Loading Sequence
                    if (typeof startLoadingSequence === 'function') {
                        startLoadingSequence(() => {
                            navigateTo('dashboard');
                        });
                    } else {
                        // Fallback
                        document.getElementById('bankingContainer').style.display = 'flex';
                        navigateTo('dashboard');
                    }
                }, 500);
            } else {
                clearPin();
                showNotification({
                    title: L('error'),
                    description: L(data.error || 'error_invalid_pin'),
                    type: 'error'
                });
            }
        });
    }
}

function resetLogin() {
    currentCard = null;
    enteredPin = "";
    showCardSelector();
}


// ============================================================================
// ATM SESSION & HELPERS
// ============================================================================

function updateATMDashboard() {
    const atmInfo = document.getElementById('atmSessionInfo');
    if (!atmInfo) return;

    atmInfo.style.display = 'flex';

    // Update Card Info
    if (currentCard) {
        const typeLabel = L(currentCard.card_type + '_card').toUpperCase();
        document.getElementById('sessionCardType').textContent = typeLabel;
        document.getElementById('sessionCardNumber').textContent = formatCardNumber(currentCard.card_number);

        // Update Limits
        const dailyLimit = parseFloat(currentCard.daily_limit) || 0;
        const withdrawLimit = parseFloat(currentCard.withdraw_limit) || 1000; // Default fallback
        const spent = parseFloat(currentCard.daily_spent) || 0;

        const remainingDaily = Math.max(0, dailyLimit - spent);
        const effectiveLimit = Math.min(remainingDaily, withdrawLimit);



        document.getElementById('sessionDailyLimit').textContent = formatMoney(remainingDaily); // Show Remaining Daily
        document.getElementById('sessionWithdrawLimit').textContent = formatMoney(effectiveLimit); // Show Max Possible Now
    }
}

function validateATMLimit(amount) {
    if (!currentCard) return { valid: false, error: 'error_no_card' };

    const spent = currentCard.daily_spent || 0;
    const remaining = currentCard.daily_limit - spent;

    if (amount > remaining) {
        return {
            valid: false,
            error: `Tageslimit überschritten! Verfügbar: ${formatMoney(remaining)}`
        };
    }

    return { valid: true };
}


