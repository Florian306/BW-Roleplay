// ============================================================================

// ============================================================================



window.addEventListener('banking:showAccountCreation', function (e) {

    const isFromDashboard = e.detail && e.detail.fromDashboard;
    showAccountCreationModal(isFromDashboard);
});

function showAccountCreationModal(isFromDashboard = false) {


    if (window.currentCreationKeyHandler) {
        document.removeEventListener('keydown', window.currentCreationKeyHandler);
        window.currentCreationKeyHandler = null;
    }

    // Force show app but HIDE banking container
    const app = document.getElementById('app');
    const bankingContainer = document.getElementById('bankingContainer');
    const loadingScreen = document.getElementById('loadingScreen');

    if (app) app.style.display = 'flex';
    if (bankingContainer) bankingContainer.style.display = 'none';
    if (loadingScreen) loadingScreen.style.display = 'none';
    document.body.classList.add('active');

    let selectedType = 'personal';
    let currentCardIndex = 0;

    const accountTypes = [
        {
            value: 'personal',
            icon: 'fa-landmark',
            title: L('creation.types.personal.title'),
            subtitle: L('creation.types.personal.subtitle'),
            description: L('creation.types.personal.description'),
            gradient: 'linear-gradient(135deg, #667eea 0%, #764ba2 100%)',
            glowColor: 'rgba(102, 126, 234, 0.4)',
            badge: L('creation.types.personal.badge'),
            badgeColor: '#10b981',
            benefits: [
                L('creation.types.personal.benefits_1'),
                L('creation.types.personal.benefits_2'),
                L('creation.types.personal.benefits_3')
            ],
            limit: L('creation.types.personal.limit')
        },
        {
            value: 'savings',
            icon: 'fa-piggy-bank',
            title: L('creation.types.savings.title'),
            subtitle: L('creation.types.savings.subtitle'),
            description: L('creation.types.savings.description'),
            gradient: 'linear-gradient(135deg, #f093fb 0%, #f5576c 100%)',
            glowColor: 'rgba(240, 147, 251, 0.4)',
            badge: L('creation.types.savings.badge'),
            badgeColor: '#f59e0b',
            benefits: [
                L('creation.types.savings.benefits_1'),
                L('creation.types.savings.benefits_2'),
                L('creation.types.savings.benefits_3')
            ],
            limit: L('creation.types.savings.limit')
        },
        {
            value: 'business',
            icon: 'fa-building',
            title: L('creation.types.business.title'),
            subtitle: L('creation.types.business.subtitle'),
            description: L('creation.types.business.description'),
            gradient: 'linear-gradient(135deg, #4facfe 0%, #00f2fe 100%)',
            glowColor: 'rgba(79, 172, 254, 0.4)',
            badge: null,
            badgeColor: null,
            benefits: [
                L('creation.types.business.benefits_1'),
                L('creation.types.business.benefits_2'),
                L('creation.types.business.benefits_3')
            ],
            limit: L('creation.types.business.limit')
        }
    ];


    const personalAccount = accountTypes.find(t => t.value === 'personal');
    // selectedType is already declared above

    const customHTML = `
        <style>
            @keyframes fadeIn { from { opacity: 0; transform: translateY(20px); } to { opacity: 1; transform: translateY(0); } }
            @keyframes cardPulse { 0%, 100% { transform: scale(1); } 50% { transform: scale(1.02); } }
            @keyframes shimmer { 0% { background-position: -1000px 0; } 100% { background-position: 1000px 0; } }
            
            .account-creation-container { 
                padding: 20px 25px; 
                animation: fadeIn 0.6s cubic-bezier(0.34, 1.56, 0.64, 1); 
                color: white; 
                max-width: 600px;
                margin: 0 auto;
            }
            
            .account-creation-header { 
                text-align: center; 
                margin-bottom: 30px; 
                position: relative;
            }
            
            .account-creation-icon { 
                font-size: 72px; 
                margin-bottom: 20px; 
                background: linear-gradient(135deg, #6C5DD3 0%, #8B5CF6 100%);
                -webkit-background-clip: text;
                -webkit-text-fill-color: transparent;
                background-clip: text;
                filter: drop-shadow(0 0 20px rgba(108, 93, 211, 0.5));
                animation: cardPulse 3s ease-in-out infinite;
            }
            
            .account-creation-title { 
                font-size: 32px; 
                font-weight: 900; 
                margin-bottom: 12px;
                background: linear-gradient(135deg, #fff 0%, rgba(255, 255, 255, 0.8) 100%);
                -webkit-background-clip: text;
                -webkit-text-fill-color: transparent;
                background-clip: text;
                letter-spacing: -0.5px;
            }
            
            .account-creation-subtitle { 
                color: rgba(255, 255, 255, 0.6); 
                font-size: 15px; 
                margin-bottom: 0;
                font-weight: 500;
            }

            .card-type-selector {
                display: grid;
                grid-template-columns: repeat(3, 1fr);
                gap: 15px;
                margin-bottom: 30px;
            }

            .card-type-option {
                background: rgba(255, 255, 255, 0.03);
                border: 2px solid rgba(255, 255, 255, 0.1);
                border-radius: 16px;
                padding: 20px 15px;
                text-align: center;
                cursor: pointer;
                transition: all 0.3s cubic-bezier(0.34, 1.56, 0.64, 1);
                position: relative;
                overflow: hidden;
            }

            .card-type-option::before {
                content: '';
                position: absolute;
                top: 0;
                left: -100%;
                width: 100%;
                height: 100%;
                background: linear-gradient(90deg, transparent, rgba(255, 255, 255, 0.1), transparent);
                transition: left 0.5s;
            }

            .card-type-option:hover::before {
                left: 100%;
            }

            .card-type-option:hover {
                transform: translateY(-5px);
                border-color: rgba(108, 93, 211, 0.5);
                box-shadow: 0 10px 30px rgba(108, 93, 211, 0.3);
            }

            .card-type-option.selected {
                background: linear-gradient(135deg, rgba(108, 93, 211, 0.2) 0%, rgba(139, 92, 246, 0.1) 100%);
                border-color: #6C5DD3;
                box-shadow: 0 0 30px rgba(108, 93, 211, 0.5), inset 0 0 20px rgba(108, 93, 211, 0.1);
                transform: scale(1.05);
            }

            .card-type-option.selected .card-icon {
                color: #8B5CF6;
                transform: scale(1.1);
            }

            .card-icon {
                font-size: 32px;
                margin-bottom: 12px;
                color: rgba(255, 255, 255, 0.6);
                transition: all 0.3s;
            }

            .card-type-option.selected .card-icon {
                animation: cardPulse 1.5s ease-in-out infinite;
            }

            .card-label {
                font-size: 13px;
                font-weight: 700;
                color: rgba(255, 255, 255, 0.8);
                text-transform: uppercase;
                letter-spacing: 0.5px;
            }

            .card-type-option.selected .card-label {
                color: #fff;
            }
            
            .account-name-input-group {
                margin-bottom: 20px;
            }

            .account-name-input-group label {
                display: block;
                margin-bottom: 10px;
                font-size: 13px;
                color: rgba(255, 255, 255, 0.7);
                font-weight: 600;
                text-transform: uppercase;
                letter-spacing: 1px;
            }

            .account-name-input {
                width: 100%;
                padding: 16px 20px;
                background: rgba(255, 255, 255, 0.05);
                border: 2px solid rgba(255, 255, 255, 0.1);
                border-radius: 12px;
                color: white;
                font-size: 16px;
                font-weight: 500;
                transition: all 0.3s;
                box-sizing: border-box;
            }

            .account-name-input:focus {
                outline: none;
                border-color: #6C5DD3;
                background: rgba(108, 93, 211, 0.1);
                box-shadow: 0 0 20px rgba(108, 93, 211, 0.3);
            }

            .account-name-input.error {
                border-color: #EF4444;
                background: rgba(239, 68, 68, 0.1);
            }

            .input-hint {
                margin-top: 10px;
                font-size: 12px;
                color: rgba(255, 255, 255, 0.5);
                display: flex;
                align-items: center;
                gap: 8px;
                transition: all 0.3s;
            }

            .input-hint.success {
                color: #10B981;
            }

            .input-hint.success i {
                color: #10B981;
            }

            .input-hint.error {
                color: #EF4444;
            }

            .input-hint.error i {
                color: #EF4444;
            }
        </style>
        
        <div class="account-creation-container">
            <div class="account-creation-header">
                <div class="account-creation-icon"><i class="fas fa-university"></i></div>
                <h2 class="account-creation-title">${L('creation.title')}</h2>
                <p class="account-creation-subtitle">${L('creation.subtitle')}</p>
            </div>

            <div class="card-type-selector" style="grid-template-columns: 1fr; max-width: 300px; margin: 0 auto 30px;">
                <div class="card-type-option selected" data-type="personal" onclick="selectCardType('personal')">
                    <div class="card-icon"><i class="fas fa-wallet"></i></div>
                    <div class="card-label">${L('creation.types.personal.subtitle')}</div>
                </div>
            </div>

            <div class="account-name-input-group">
                <label>${L('creation.account_name_label')}</label>
                <input type="text" 
                       id="accountNameInput" 
                       class="account-name-input" 
                       placeholder="${L('creation.name_placeholder')}" 
                       value="${L('creation.types.personal.title')}"
                       maxlength="30"
                       autocomplete="off">
                <div class="input-hint" id="inputHint">
                    <i class="fas fa-info-circle"></i>
                    <span>${L('creation.hint_length')}</span>
                </div>
            </div>
        </div>
    `;

    const modal = document.getElementById('modalContainer');
    const modalTitle = document.getElementById('modalTitle');
    const modalBody = document.getElementById('modalBody');
    const primaryBtn = document.querySelector('#modalContainer .modal-btn-primary');
    const secondaryBtn = document.querySelector('#modalContainer .modal-btn-secondary');

    if (!modal) return;

    modalTitle.textContent = '';
    modalBody.innerHTML = customHTML;
    modal.classList.add('active');

    // Input validation
    const nameInput = document.getElementById('accountNameInput');
    const inputHint = document.getElementById('inputHint');

    if (nameInput && inputHint) {
        nameInput.addEventListener('input', (e) => {
            const value = e.target.value.trim();

            if (value.length === 0) {
                nameInput.classList.remove('error');
                inputHint.classList.remove('error', 'success');
                inputHint.innerHTML = `<i class="fas fa-info-circle"></i><span>${L('creation.hint_length')}</span>`;
            } else if (value.length < 3) {
                nameInput.classList.add('error');
                inputHint.classList.add('error');
                inputHint.classList.remove('success');
                inputHint.innerHTML = `<i class="fas fa-exclamation-circle"></i><span>${L('creation.validation.too_short')}</span>`;
            } else {
                nameInput.classList.remove('error');
                inputHint.classList.remove('error');
                inputHint.classList.add('success');
                inputHint.innerHTML = `<i class="fas fa-check-circle"></i><span>${L('creation.validation.valid')}</span>`;
            }
        });

        // Auto-update name based on selected account type
        nameInput.addEventListener('focus', () => {
            const personalTitle = L('creation.types.personal.title');
            const savingsTitle = L('creation.types.savings.title');
            const businessTitle = L('creation.types.business.title');

            if (nameInput.value === personalTitle || nameInput.value === savingsTitle || nameInput.value === businessTitle) {
                nameInput.select();
            }
        });
    }

    function handleKeyboardNavigation(e) {
        if (e.key === 'Enter' && !nameInput.matches(':focus')) {
            e.preventDefault();
            if (primaryBtn) primaryBtn.click();
        } else if (e.key === 'Escape') {
            e.preventDefault();
            if (secondaryBtn) secondaryBtn.click();
        }
    }

    // Store reference for cleanup
    window.currentCreationKeyHandler = handleKeyboardNavigation;
    document.addEventListener('keydown', handleKeyboardNavigation);

    if (primaryBtn) {
        primaryBtn.style.display = 'block';
        primaryBtn.textContent = L('creation.btn_create');
        primaryBtn.onclick = () => {
            if (window.isCreatingAccount) return;
            window.isCreatingAccount = true;

            const name = nameInput ? nameInput.value.trim() : '';

            if (!name || name.length < 3) {
                if (nameInput) nameInput.classList.add('error');
                if (inputHint) {
                    inputHint.classList.add('error');
                    inputHint.innerHTML = `<i class="fas fa-exclamation-circle"></i><span>${L('creation.validation.required')}</span>`;
                }
                if (nameInput) nameInput.focus();
                window.isCreatingAccount = false;
                return;
            }

            // Show loading state
            primaryBtn.disabled = true;
            primaryBtn.innerHTML = `<i class="fas fa-spinner fa-spin"></i> ${L('creation.btn_creating')}`;

            fetchNUI('createAccount', { accountType: selectedType, accountName: name }).then(data => {
                window.isCreatingAccount = false;
                if (data.success) {
                    // Success animation
                    primaryBtn.innerHTML = `<i class="fas fa-check"></i> ${L('creation.btn_success')}`;
                    primaryBtn.style.background = 'linear-gradient(135deg, #10b981 0%, #059669 100%)';

                    setTimeout(() => {
                        window.isAccountCreationActive = false;
                        playerData.hasAccount = true;
                        closeModal(true); // Keep focus!
                        if (window.currentCreationKeyHandler) {
                            document.removeEventListener('keydown', window.currentCreationKeyHandler);
                            window.currentCreationKeyHandler = null;
                        }

                        // Refresh account switcher listing
                        if (typeof initAccountSwitcher === 'function') {
                            initAccountSwitcher();
                        }

                        // Show banking container and proceed
                        if (bankingContainer) bankingContainer.style.removeProperty('display');
                        startLoadingSequence(() => {
                            updateBalances();
                            navigateTo('dashboard');
                        });
                    }, 1000);
                } else {
                    primaryBtn.disabled = false;
                    primaryBtn.innerHTML = L('creation.btn_create');
                    showNotification({ type: 'error', title: L('common.error'), description: L(data.error || 'errors.generic') });
                }
            }).catch(err => {
                window.isCreatingAccount = false;
                primaryBtn.disabled = false;
                primaryBtn.innerHTML = L('creation.btn_create');
                showNotification({ type: 'error', title: L('common.error'), description: L('creation.connection_failed') });
            });
        };
    }

    if (secondaryBtn) {
        secondaryBtn.style.display = 'block';
        secondaryBtn.textContent = L('common.cancel');
        secondaryBtn.onclick = () => {
            window.isAccountCreationActive = false;
            if (window.currentCreationKeyHandler) {
                document.removeEventListener('keydown', window.currentCreationKeyHandler);
                window.currentCreationKeyHandler = null;
            }

            // If from dashboard or has account, restore dashboard
            if (isFromDashboard || (window.playerData && window.playerData.hasAccount)) {

                closeModal(true); // Keep focus!
                const bankingContainer = document.getElementById('bankingContainer');
                if (bankingContainer) {
                    bankingContainer.style.removeProperty('display'); // Remove inline style to respect CSS
                    // Force active ensuring overlay
                    document.body.classList.add('active');
                }
            } else {

                closeModal(false);
                closeBanking();
            }
        };
    }

    // Add global function for card selection
    window.selectCardType = function (type) {
        selectedType = type;

        // Update all cards
        document.querySelectorAll('.card-type-option').forEach(card => {
            const cardType = card.getAttribute('data-type');
            if (cardType === type) {
                card.classList.add('selected');
            } else {
                card.classList.remove('selected');
            }
        });

        // Update input value with account type name
        const nameInput = document.getElementById('accountNameInput');
        if (nameInput) {
            const suggestions = {
                'personal': L('creation.types.personal.title'),
                'savings': L('creation.types.savings.title'),
                'business': L('creation.types.business.title')
            };
            nameInput.value = suggestions[type] || L('creation.types.personal.title');
            nameInput.select();
        }
    };
}
