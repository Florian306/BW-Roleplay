// ============================================================================
// UniCore Banking - Main Script
// ============================================================================
// This file contains additional functionality
// Core functions and globals are in core.js

// ============================================================================
// Dashboard
// ============================================================================

function loadDashboard() {
    try {
        updateBalances();
        loadRecentTransactions();

        const sidebar = document.querySelector('.sidebar');
        const atmInfo = document.getElementById('atmSessionInfo');
        const dashboardPage = document.getElementById('page-dashboard');

        // Safe selector for Quick Actions
        const quickActionsDiv = document.querySelector('.quick-actions');
        const quickActions = quickActionsDiv ? quickActionsDiv.closest('.section') : null;

        // Ensure Frozen Container Exists
        let frozenContainer = document.getElementById('frozen-account-container');
        if (!frozenContainer && dashboardPage) {
            frozenContainer = document.createElement('div');
            frozenContainer.id = 'frozen-account-container';
            frozenContainer.style.display = 'none'; // Hidden by default
            frozenContainer.style.textAlign = 'center';
            frozenContainer.style.marginTop = '50px';
            dashboardPage.appendChild(frozenContainer);
        }

        // Helper to toggle Dashboard Content (excluding frozen container)
        const toggleDashboardContent = (show) => {
            const children = dashboardPage.children;
            for (let i = 0; i < children.length; i++) {
                const child = children[i];
                if (child.id !== 'frozen-account-container') {
                    child.style.display = show ? '' : 'none';
                }
            }
        };

        // CHECK FROZEN STATUS
        if (playerData && playerData.accountStatus === 'frozen') {
            if (sidebar) sidebar.style.display = 'none';
            toggleDashboardContent(false);

            if (frozenContainer) {
                frozenContainer.style.display = 'block';
                // Check if at Pacific Bank
                if (isAtBank) {
                    frozenContainer.innerHTML = `
                        <div style="max-width: 600px; margin: 0 auto; padding: 60px 40px; text-align: center;">
                            <div class="freeze-icon" style="margin-bottom: 30px; position: relative; display: inline-block;">
                                <i class="fas fa-university" style="font-size: 100px; color: #6C5DD3; filter: drop-shadow(0 0 20px rgba(108, 93, 211, 0.6));"></i>
                                <i class="fas fa-lock" style="position: absolute; bottom: -10px; right: -10px; font-size: 50px; color: #ef4444; filter: drop-shadow(0 0 20px rgba(239, 68, 68, 0.8)); animation: pulse 2s ease-in-out infinite;"></i>
                            </div>
                            
                            <h2 class="glitch-text" data-text="${L('frozen.title')}" style="font-size: 42px; font-weight: 900; color: #ef4444; text-transform: uppercase; letter-spacing: 3px; margin-bottom: 20px; animation: glitch 0.5s infinite;">
                                ${L('frozen.title')}
                            </h2>
                            
                            <p style="font-size: 16px; color: rgba(255, 255, 255, 0.8); line-height: 1.8; margin-bottom: 30px;">
                                ⚠️ <strong>${L('frozen.security_alpha')}</strong> ⚠️<br><br>
                                ${L('frozen.too_many_attempts')}
                            </p>
                            
                            <div style="display: inline-flex; align-items: center; gap: 12px; padding: 20px 30px; background: rgba(16, 185, 129, 0.15); border: 1px solid rgba(16, 185, 129, 0.3); border-radius: 12px; margin-bottom: 30px;">
                                <i class="fas fa-check-circle" style="font-size: 24px; color: #10b981;"></i>
                                <span style="color: #10b981; font-weight: 600;">${L('frozen.in_branch')}</span>
                            </div>
                            
                            <button class="freeze-close-btn" onclick="showUnfreezeModal()" 
                                    style="padding: 18px 50px; background: linear-gradient(135deg, #10b981 0%, #059669 100%); border: none; border-radius: 12px; color: #fff; font-size: 18px; font-weight: 700; cursor: pointer; text-transform: uppercase; letter-spacing: 1px; transition: all 0.3s ease; box-shadow: 0 8px 24px rgba(16, 185, 129, 0.4);">
                                🔓 ${L('frozen.unlock_btn')}
                            </button>
                            
                            <style>
                                .freeze-close-btn:hover {
                                    transform: translateY(-4px);
                                    box-shadow: 0 12px 32px rgba(16, 185, 129, 0.6);
                                }
                            </style>
                        </div>
                    `;
                } else {
                    frozenContainer.innerHTML = `
                        <div style="max-width: 600px; margin: 0 auto; padding: 60px 40px; text-align: center;">
                            <div class="freeze-icon" style="margin-bottom: 30px; position: relative; display: inline-block;">
                                <i class="fas fa-university" style="font-size: 100px; color: #6C5DD3; filter: drop-shadow(0 0 20px rgba(108, 93, 211, 0.6));"></i>
                                <i class="fas fa-ban" style="position: absolute; top: 50%; left: 50%; transform: translate(-50%, -50%); font-size: 120px; color: #ef4444; filter: drop-shadow(0 0 30px rgba(239, 68, 68, 0.8)); animation: pulse 2s ease-in-out infinite;"></i>
                            </div>
                            
                            <h2 class="glitch-text" data-text="${L('frozen.title')}" style="font-size: 42px; font-weight: 900; color: #ef4444; text-transform: uppercase; letter-spacing: 3px; margin-bottom: 20px; position: relative;">
                                ${L('frozen.title')}
                            </h2>
                            
                            <p style="font-size: 16px; color: rgba(255, 255, 255, 0.8); line-height: 1.8; margin-bottom: 30px;">
                                ⚠️ <strong>${L('frozen.security_alpha')}</strong> ⚠️<br><br>
                                ${L('frozen.visit_bank')}
                            </p>
                            
                            <div style="display: inline-flex; align-items: center; gap: 12px; padding: 20px 30px; background: rgba(239, 68, 68, 0.15); border: 1px solid rgba(239, 68, 68, 0.3); border-radius: 12px;">
                                <i class="fas fa-map-marker-alt" style="font-size: 24px; color: #ef4444;"></i>
                                <span style="color: #fff; font-weight: 600;">${L('frozen.visit_bank')}</span>
                            </div>
                        </div>
                    `;
                }
            }
            return;
        } else {
            // NOT FROZEN: Restore View
            if (frozenContainer) frozenContainer.style.display = 'none';
            toggleDashboardContent(true);
        }

        if (isAtmMode) {
            // ATM MODE
            if (sidebar) sidebar.style.display = 'none';
            if (atmInfo) {
                if (typeof updateATMDashboard === 'function') {
                    updateATMDashboard();
                }
            }

            // Hide Quick Actions except Transfer (or hide all for pure ATM)
            // User requested ONLY Deposit/Withdraw.
            if (quickActions) quickActions.style.display = 'none';

        } else {
            // NORMAL BANKING MODE
            if (sidebar) sidebar.style.display = 'block';
            if (atmInfo) atmInfo.style.display = 'none';
            if (quickActions) quickActions.style.display = 'block';
        }
    } catch (e) {
        console.error('CRITICAL: loadDashboard failed:', e);
    }
}

function showUnfreezeModal() {
    // Premium Custom Overlay for Identity Check
    const overlay = document.createElement('div');
    overlay.className = 'freeze-overlay'; // Reuse fade-in animation base
    overlay.style.background = 'rgba(10, 10, 14, 0.95)';
    overlay.style.backdropFilter = 'blur(10px)';

    overlay.innerHTML = `
        <div style="
            width: 500px;
            background: linear-gradient(135deg, rgba(30, 30, 40, 0.95) 0%, rgba(20, 20, 25, 0.98) 100%);
            border: 1px solid rgba(108, 93, 211, 0.3);
            border-radius: 24px;
            padding: 40px;
            text-align: center;
            box-shadow: 0 20px 60px rgba(0,0,0,0.6), 0 0 30px rgba(108, 93, 211, 0.2);
            position: relative;
            transform: translateY(0);
            animation: slideUp 0.4s ease-out;
        ">
            <!-- Header Icon -->
            <div style="
                width: 80px; height: 80px;
                margin: 0 auto 25px;
                background: rgba(108, 93, 211, 0.15);
                border-radius: 50%;
                display: flex; align-items: center; justify-content: center;
                border: 1px solid rgba(108, 93, 211, 0.4);
                box-shadow: 0 0 20px rgba(108, 93, 211, 0.3);
            ">
                <i class="fas fa-user-shield" style="font-size: 36px; color: #6C5DD3;"></i>
            </div>

            <h2 style="font-size: 28px; font-weight: 800; color: #fff; margin-bottom: 10px; letter-spacing: 1px;">${L('frozen.unfreeze_modal_title')}</h2>
            <p style="color: rgba(255,255,255,0.5); font-size: 14px; margin-bottom: 30px;">
                ${L('frozen.unfreeze_modal_desc')}
            </p>

            <!-- Inputs -->
            <div style="text-align: left; display: flex; flex-direction: column; gap: 20px; margin-bottom: 30px;">
                <!-- First Name -->
                <div class="input-group-premium">
                    <label style="display: block; color: rgba(255,255,255,0.6); font-size: 12px; margin-bottom: 8px; text-transform: uppercase; letter-spacing: 1px; font-weight: 600;">${L('frozen.firstname')}</label>
                    <div style="position: relative;">
                        <i class="fas fa-user" style="position: absolute; left: 15px; top: 50%; transform: translateY(-50%); color: rgba(255,255,255,0.4);"></i>
                        <input type="text" id="unfreeze_firstName" placeholder="Max" style="
                            width: 100%; padding: 14px 14px 14px 45px;
                            background: rgba(255,255,255,0.03); border: 1px solid rgba(255,255,255,0.1); border-radius: 12px;
                            color: #fff; font-size: 16px; outline: none; transition: all 0.3s;
                        " onfocus="this.style.borderColor='#6C5DD3'; this.style.background='rgba(108, 93, 211, 0.05)'" onblur="this.style.borderColor='rgba(255,255,255,0.1)'; this.style.background='rgba(255,255,255,0.03)'">
                    </div>
                </div>

                <!-- Last Name -->
                <div class="input-group-premium">
                    <label style="display: block; color: rgba(255,255,255,0.6); font-size: 12px; margin-bottom: 8px; text-transform: uppercase; letter-spacing: 1px; font-weight: 600;">${L('frozen.lastname')}</label>
                    <div style="position: relative;">
                        <i class="fas fa-signature" style="position: absolute; left: 15px; top: 50%; transform: translateY(-50%); color: rgba(255,255,255,0.4);"></i>
                        <input type="text" id="unfreeze_lastName" placeholder="Mustermann" style="
                            width: 100%; padding: 14px 14px 14px 45px;
                            background: rgba(255,255,255,0.03); border: 1px solid rgba(255,255,255,0.1); border-radius: 12px;
                            color: #fff; font-size: 16px; outline: none; transition: all 0.3s;
                        " onfocus="this.style.borderColor='#6C5DD3'; this.style.background='rgba(108, 93, 211, 0.05)'" onblur="this.style.borderColor='rgba(255,255,255,0.1)'; this.style.background='rgba(255,255,255,0.03)'">
                    </div>
                </div>

                <!-- DOB -->
                <div class="input-group-premium">
                    <label style="display: block; color: rgba(255,255,255,0.6); font-size: 12px; margin-bottom: 8px; text-transform: uppercase; letter-spacing: 1px; font-weight: 600;">${L('frozen.dob')}</label>
                    <div style="position: relative;">
                        <i class="fas fa-calendar-alt" style="position: absolute; left: 15px; top: 50%; transform: translateY(-50%); color: rgba(255,255,255,0.4);"></i>
                        <input type="text" id="unfreeze_dob" placeholder="YYYY-MM-DD" style="
                            width: 100%; padding: 14px 14px 14px 45px;
                            background: rgba(255,255,255,0.03); border: 1px solid rgba(255,255,255,0.1); border-radius: 12px;
                            color: #fff; font-size: 16px; outline: none; transition: all 0.3s;
                        " onfocus="this.style.borderColor='#6C5DD3'; this.style.background='rgba(108, 93, 211, 0.05)'" onblur="this.style.borderColor='rgba(255,255,255,0.1)'; this.style.background='rgba(255,255,255,0.03)'">
                    </div>
                </div>
            </div>

            <!-- Actions -->
            <div style="display: flex; gap: 15px;">
                <button id="cancelUnfreeze" style="
                    flex: 1; padding: 16px; background: rgba(255,255,255,0.05); border: none; border-radius: 12px;
                    color: rgba(255,255,255,0.7); font-weight: 600; cursor: pointer; transition: all 0.2s;
                ">${L('common.cancel')}</button>
                
                <button id="confirmUnfreeze" style="
                    flex: 1; padding: 16px; 
                    background: linear-gradient(135deg, #6C5DD3 0%, #5b4cc4 100%);
                    box-shadow: 0 4px 15px rgba(108, 93, 211, 0.4);
                    border: none; border-radius: 12px;
                    color: white; font-weight: 700; cursor: pointer; transition: all 0.2s;
                    display: flex; align-items: center; justify-content: center; gap: 10px;
                ">
                    <span>${L('common.confirm')}</span>
                    <i class="fas fa-arrow-right"></i>
                </button>
            </div>
            
            <style>
                @keyframes slideUp { from { opacity: 0; transform: translateY(20px); } to { opacity: 1; transform: translateY(0); } }
                #confirmUnfreeze:hover { transform: translateY(-2px); box-shadow: 0 8px 25px rgba(108, 93, 211, 0.5); }
                #cancelUnfreeze:hover { background: rgba(255,255,255,0.1); color: #fff; }
            </style>
        </div>
    `;

    document.body.appendChild(overlay);

    // Event Listeners
    document.getElementById('cancelUnfreeze').onclick = () => {
        overlay.style.opacity = '0';
        setTimeout(() => overlay.remove(), 300);
    };

    document.getElementById('confirmUnfreeze').onclick = () => {
        const first = document.getElementById('unfreeze_firstName').value;
        const last = document.getElementById('unfreeze_lastName').value;
        const dob = document.getElementById('unfreeze_dob').value;

        if (!first || !last || !dob) {
            // Shake inputs on error
            const inputs = overlay.querySelectorAll('input');
            inputs.forEach(input => {
                input.style.borderColor = '#ef4444';
                input.style.animation = 'shake 0.3s';
                setTimeout(() => {
                    input.style.borderColor = 'rgba(255,255,255,0.1)';
                    input.style.animation = '';
                }, 300);
            });
            showNotification({ type: 'error', title: L('common.error'), description: L('frozen.fill_all_fields') });
            return;
        }

        // Close Overlay
        overlay.style.opacity = '0';
        setTimeout(() => overlay.remove(), 300);

        // High Tech Process Animation
        if (typeof showProcessWindow === 'function') {
            showProcessWindow(false, () => {
                fetchNUI('unfreezeAccount', { firstname: first, lastname: last, dob: dob }).then(data => {
                    if (data && data.success) {
                        setTimeout(() => {
                            closeProcessWindow();

                            // Success Sound
                            if (typeof playSound === 'function') playSound('Hack_Success', 'DLC_HEIST_HACKING_SNAKE_SOUNDS');

                            // Live Update
                            if (playerData) playerData.accountStatus = 'active';
                            loadCards(); // Refresh data
                            loadDashboard(); // Refresh UI (will switch to normal view)

                        }, 1000);

                    } else {
                        closeProcessWindow();
                        showNotification({ type: 'error', title: L('frozen.access_denied'), description: L(data.error || 'error_identity_mismatch') });
                    }
                });
            }, 'identity_verification');
        }
    };
}

function loadRecentTransactions() {
    fetchNUI('getRecentTransactions').then(data => {
        if (data.transactions) {
            displayRecentTransactions(data.transactions);
        }
    });
}

function displayRecentTransactions(transactions) {
    const container = document.getElementById('recentTransactions');
    if (!container) return;

    if (!transactions || transactions.length === 0) {
        container.innerHTML = `<div class="empty-state">${L('transactions.empty')}</div>`;
        return;
    }

    // Helper for translation (Using unified L system)
    function getLocalizedTxTitle(tx) {
        if (!tx.description) {
            switch (tx.type) {
                case 'deposit': return L('transactions.deposit');
                case 'withdraw': return L('transactions.withdraw');
                case 'transfer_in': return L('transactions.transfer_in');
                case 'transfer_out': return L('transactions.transfer_out');
                case 'salary': return L('transactions.salary');
                default: return L('transactions.empty');
            }
        }
        const lowerDesc = tx.description.toLowerCase();
        if (lowerDesc.includes('cash deposit')) return L('transactions.cash_deposit');
        if (lowerDesc.includes('cash withdrawal')) return L('transactions.cash_withdrawal');
        if (lowerDesc.includes('manual loan payment')) return L('transactions.manual_loan_payment');
        if (lowerDesc.includes('auto loan payment')) return L('transactions.auto_loan_payment');
        if (lowerDesc.includes('loan approved')) return L('transactions.loan_approved');
        if (lowerDesc.includes('transfer to')) return L('transactions.transfer_to') + ' ' + tx.description.replace('Transfer to ', '');
        if (lowerDesc.includes('transfer from')) return L('transactions.transfer_from') + ' ' + tx.description.replace('Transfer from ', '');
        return tx.description;
    }

    const txHtml = transactions.slice(0, 5).map((tx, index) => {
        const lowerDesc = (tx.description || '').toLowerCase();
        const isLoanPayout = lowerDesc.includes('loan approved') || lowerDesc.includes('kredit genehmigt') || tx.type === 'loan_payout';
        const isDeposit = tx.type === 'deposit' || tx.type === 'transfer_in' || tx.type === 'salary' || isLoanPayout;
        const iconClass = isDeposit ? 'fa-arrow-down' : 'fa-arrow-up';
        const amountClass = isDeposit ? 'text-success' : 'text-danger';
        const sign = isDeposit ? '+' : '-';

        // Stagger animation delay
        const delay = index * 0.1;

        const title = getLocalizedTxTitle(tx);

        return `
        <div class="transaction-row" style="animation: slideInRight 0.4s ease-out forwards; animation-delay: ${delay}s; opacity: 0; transform: translateX(20px);">
            <div class="tx-icon ${isDeposit ? 'deposit' : 'withdraw'}">
                <i class="fas ${iconClass}"></i>
            </div>
            <div class="tx-info">
                <div class="tx-title">${title}</div>
                <div class="tx-date">${new Date(tx.created_at).toLocaleString(L('common.date_locale'), { day: '2-digit', month: '2-digit', hour: '2-digit', minute: '2-digit' })}</div>
            </div>
            <div class="tx-amount ${amountClass}">
                ${sign} ${formatMoney(Math.abs(tx.amount))}
            </div>
        </div>
    `}).join('');

    container.innerHTML = txHtml;

    // Add keyframe for animation if not exists
    if (!document.getElementById('tx-animation-style')) {
        const style = document.createElement('style');
        style.id = 'tx-animation-style';
        style.innerHTML = `
            @keyframes slideInRight {
                to { opacity: 1; transform: translateX(0); }
            }
        `;
        document.head.appendChild(style);
    }
}

// ============================================================================
// Quick Actions
// ============================================================================

function showDepositModal() {
    const content = `
        <div style="padding: 10px;">
            <div class="input-group-premium">
                <label style="display: block; color: rgba(255,255,255,0.6); font-size: 12px; margin-bottom: 8px; text-transform: uppercase; letter-spacing: 1px; font-weight: 600;">${L('amount')}</label>
                <div style="position: relative;">
                    <i class="fas fa-euro-sign" style="position: absolute; left: 15px; top: 50%; transform: translateY(-50%); color: rgba(255,255,255,0.4);"></i>
                    <input type="number" id="depositAmountInput" placeholder="0.00" style="
                        width: 100%; padding: 14px 14px 14px 45px;
                        background: rgba(255,255,255,0.03); border: 1px solid rgba(255,255,255,0.1); border-radius: 12px;
                        color: #fff; font-size: 20px; outline: none; transition: all 0.3s; font-weight: 600;
                    " onfocus="this.style.borderColor='#10B981'; this.style.background='rgba(16, 185, 129, 0.05)'" onblur="this.style.borderColor='rgba(255,255,255,0.1)'; this.style.background='rgba(255,255,255,0.03)'">
                </div>
                <div style="text-align: right; margin-top: 8px; font-size: 12px; color: rgba(255,255,255,0.4);">
                    ${L('available')}: <span style="color: #10B981; cursor: pointer;" onclick="document.getElementById('depositAmountInput').value = ${playerData.money.cash}">€${formatMoney(playerData.money.cash)}</span>
                </div>
            </div>

            <div style="margin-top: 30px;">
                <button onclick="window.submitDeposit()" style="
                    width: 100%;
                    padding: 16px;
                    background: linear-gradient(135deg, #10B981 0%, #059669 100%);
                    border: none;
                    border-radius: 12px;
                    color: white;
                    font-size: 16px;
                    font-weight: 600;
                    cursor: pointer;
                    box-shadow: 0 10px 20px rgba(16, 185, 129, 0.3);
                    transition: transform 0.2s, box-shadow 0.2s;
                    display: flex; align-items: center; justify-content: center; gap: 10px;
                " onmouseover="this.style.transform='translateY(-2px)'; this.style.boxShadow='0 15px 30px rgba(16, 185, 129, 0.4)'" onmouseout="this.style.transform='translateY(0)'; this.style.boxShadow='0 10px 20px rgba(16, 185, 129, 0.3)'">
                    <span>${L('deposit')}</span>
                    <i class="fas fa-arrow-down"></i>
                </button>
            </div>
        </div>
    `;

    window.submitDeposit = function () {
        const input = document.getElementById('depositAmountInput');
        let val = input ? input.value.replace(',', '.') : '0';
        let amount = parseFloat(val);

        if (!amount || isNaN(amount) || amount <= 0 || amount > playerData.money.cash) {
            if (input) {
                input.style.borderColor = '#ef4444';
                setTimeout(() => input.style.borderColor = 'rgba(255,255,255,0.1)', 500);
                input.value = '';
            }
            showNotification({ type: 'error', title: L('common.error'), description: L('error_insufficient_funds') });
            return;
        }

        fetchNUI('deposit', { amount }).then(data => {
            if (data.success) {
                playerData.money.cash -= amount;
                playerData.money.bank += amount;
                updateBalances();
                loadRecentTransactions();
                closeModal();
                fetchNUI('playSound', { sound: 'Hack_Success', soundSet: 'DLC_HEIST_HACKING_SNAKE_SOUNDS' });
                showNotification({ type: 'success', title: L('common.success'), description: L('success_deposit') });
            } else {
                fetchNUI('playSound', { sound: 'Hack_Failed', soundSet: 'DLC_HEIST_HACKING_SNAKE_SOUNDS' });
                showNotification({ type: 'error', title: L('common.error'), description: L(data.error || 'error_generic') });
                if (input) input.value = '';
            }
        });
    };

    showModal(L('deposit'), content, null, null, null, true);

    setTimeout(() => {
        const input = document.getElementById('depositAmountInput');
        if (input) input.focus();
    }, 100);
}

function showWithdrawModal() {
    const content = `
        <div style="padding: 10px;">
            <div class="input-group-premium">
                <label style="display: block; color: rgba(255,255,255,0.6); font-size: 12px; margin-bottom: 8px; text-transform: uppercase; letter-spacing: 1px; font-weight: 600;">${L('amount')}</label>
                <div style="position: relative;">
                    <i class="fas fa-euro-sign" style="position: absolute; left: 15px; top: 50%; transform: translateY(-50%); color: rgba(255,255,255,0.4);"></i>
                    <input type="number" id="withdrawAmountInput" placeholder="0.00" style="
                        width: 100%; padding: 14px 14px 14px 45px;
                        background: rgba(255,255,255,0.03); border: 1px solid rgba(255,255,255,0.1); border-radius: 12px;
                        color: #fff; font-size: 20px; outline: none; transition: all 0.3s; font-weight: 600;
                    " onfocus="this.style.borderColor='#6C5DD3'; this.style.background='rgba(108, 93, 211, 0.05)'" onblur="this.style.borderColor='rgba(255,255,255,0.1)'; this.style.background='rgba(255,255,255,0.03)'">
                </div>
                 <div style="text-align: right; margin-top: 8px; font-size: 12px; color: rgba(255,255,255,0.4);">
                    ${L('available')}: <span style="color: #6C5DD3; cursor: pointer;" onclick="document.getElementById('withdrawAmountInput').value = ${playerData.money.bank}">€${formatMoney(playerData.money.bank)}</span>
                </div>
            </div>

            <div style="margin-top: 30px;">
                <button onclick="window.submitWithdraw()" style="
                    width: 100%;
                    padding: 16px;
                    background: linear-gradient(135deg, #6C5DD3 0%, #8B5CF6 100%);
                    border: none;
                    border-radius: 12px;
                    color: white;
                    font-size: 16px;
                    font-weight: 600;
                    cursor: pointer;
                    box-shadow: 0 10px 20px rgba(108, 93, 211, 0.3);
                    transition: transform 0.2s, box-shadow 0.2s;
                    display: flex; align-items: center; justify-content: center; gap: 10px;
                " onmouseover="this.style.transform='translateY(-2px)'; this.style.boxShadow='0 15px 30px rgba(108, 93, 211, 0.4)'" onmouseout="this.style.transform='translateY(0)'; this.style.boxShadow='0 10px 20px rgba(108, 93, 211, 0.3)'">
                    <span>${L('withdraw')}</span>
                    <i class="fas fa-arrow-up"></i>
                </button>
            </div>
        </div>
    `;

    window.submitWithdraw = function () {
        const input = document.getElementById('withdrawAmountInput');
        let val = input ? input.value.replace(',', '.') : '0';
        let amount = parseFloat(val);

        // Validation
        if (!amount || isNaN(amount) || amount <= 0 || amount > playerData.money.bank) {
            if (input) {
                input.style.borderColor = '#ef4444';
                setTimeout(() => input.style.borderColor = 'rgba(255,255,255,0.1)', 500);
                input.value = '';
            }
            showNotification({ type: 'error', title: L('common.error'), description: L('error_insufficient_funds') });
            return;
        }

        // ATM Limit Check
        if (isAtmMode && currentCard) {
            if (typeof validateATMLimit === 'function') {
                const check = validateATMLimit(amount);
                if (!check.valid) {
                    showNotification({ type: 'error', title: L('errors.limit_reached'), description: check.error });
                    if (input) input.value = ''; // Reset input
                    return;
                }
            }
        }

        const payload = {
            amount: amount,
            cardNumber: (isAtmMode && currentCard) ? currentCard.card_number : null,
            atmId: window.currentAtmId
        };

        fetchNUI('withdraw', payload).then(data => {
            if (data.success) {
                playerData.money.cash += amount;
                playerData.money.bank -= amount;

                // Update local card state if in ATM mode
                if (isAtmMode && currentCard) {
                    if (data.limit && data.limit.spent !== undefined) {
                        currentCard.daily_spent = data.limit.spent;
                    } else {
                        currentCard.daily_spent = (currentCard.daily_spent || 0) + amount;
                    }
                    loadDashboard(); // Refresh limits display
                }

                updateBalances();
                loadRecentTransactions();
                closeModal();
                fetchNUI('playSound', { sound: 'Hack_Success', soundSet: 'DLC_HEIST_HACKING_SNAKE_SOUNDS' });
                showNotification({ type: 'success', title: L('common.success'), description: L('success_withdraw') });
            } else {
                fetchNUI('playSound', { sound: 'Hack_Failed', soundSet: 'DLC_HEIST_HACKING_SNAKE_SOUNDS' });
                showNotification({ type: 'error', title: L('common.error'), description: L(data.error || 'error_generic') });
                if (input) input.value = ''; // Reset input
            }
        });
    };

    showModal(L('withdraw'), content, null, null, null, true);

    setTimeout(() => {
        const input = document.getElementById('withdrawAmountInput');
        if (input) input.focus();
    }, 100);
}

function transferMoney() {
    const targetId = parseInt($('#transfer-target').val());
    const amount = parseInt($('#transfer-amount').val());
    const reason = $('#transfer-reason').val() || '';

    if (!targetId || isNaN(targetId) || amount <= 0 || isNaN(amount)) {
        showNotification({ type: 'error', title: L('common.error'), description: L('frozen.fill_all_fields') });
        return;
    }

    if (amount > (playerData.money.bank || 0)) {
        showNotification({ type: 'error', title: L('common.error'), description: L('error_insufficient_funds') });
        return;
    }

    fetchNUI('transfer', { targetId, amount, reason }).then(data => {
        if (data.success) {
            // Update local state
            playerData.money.bank -= amount;
            updateBalances();

            // Clear inputs
            targetIdEl.value = '';
            amountEl.value = '';
            if (reasonEl) reasonEl.value = '';

            showNotification({ type: 'success', title: L('common.success'), description: `${L('success_transfer')}` });

            // Optional: Redirect to dashboard or transactions
            // navigateTo('dashboard'); 
        } else {
            showNotification({ type: 'error', title: L('common.error'), description: L(data.error || 'errors.generic') });
        }
    });
}

function showTransferModal() {
    // Legacy modal function, kept just in case, but specific page is preferred
    const inputs = [
        {
            label: L('transactions.recipient_id'),
            type: 'number',
            id: 'targetId',
            placeholder: '1'
        },
        {
            label: L('amount'),
            type: 'number',
            id: 'transferAmount',
            placeholder: '100',
            min: 1,
            max: playerData.money.bank
        },
        {
            label: L('transactions.reason'),
            type: 'text',
            id: 'transferReason',
            placeholder: L('common.optional')
        }
    ];

    showModal(L('transfer'), inputs, () => {
        const targetId = parseInt(modalInputs['targetId']);
        const amount = parseFloat(modalInputs['transferAmount']);
        const reason = modalInputs['transferReason'] || '';

        if (!targetId || amount <= 0 || amount > playerData.money.bank) {
            showNotification({ type: 'error', title: L('common.error'), description: L('common.error_invalid_input') });
            return;
        }

        fetchNUI('transfer', { targetId, amount, reason }).then(data => {
            if (data.success) {
                playerData.money.bank -= amount;
                updateBalances();
                loadRecentTransactions();
                closeModal();
                showNotification({ type: 'success', title: L('common.success'), description: L('success_transfer') });
            } else {
                showNotification({ type: 'error', title: L('common.error'), description: L(data.error || 'error_generic') });
            }
        });
    });
}



// ============================================================================
// Initialization
// ============================================================================

console.log('✅ UniCore Banking NUI Initialized');
