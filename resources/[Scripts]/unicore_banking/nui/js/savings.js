// ============================================================================
// SAVINGS Module
// ============================================================================

let myPersonalAccount = null;

function loadSavings() {
    fetchNUI('getAllAccounts').then(accounts => {
        if (!accounts || !Array.isArray(accounts)) {
            console.warn('loadSavings: Invalid accounts data received', accounts);
            displaySavings([]);
            return;
        }

        myPersonalAccount = accounts.find(acc => acc.account_type === 'personal');
        const savingsAccounts = accounts.filter(acc => acc.account_type === 'savings' || acc.account_type === 'fixed');
        displaySavings(savingsAccounts);

        // Auto-refresh Detail Modal if open
        if (currentDetailAccount) {
            const updatedAccount = accounts.find(a => a.account_number === currentDetailAccount.account_number);
            if (updatedAccount) {
                // Determine if we need to full refresh or just update values
                // For simplified logic, if balance or next payout changed, we reload the modal content
                // But full modal reload might kill input focus.
                // Let's just update the Live Timer header & Balance display if possible, or simple check.

                // If the modal is actually visible... we can check DOM
                if (document.getElementById('interest-timer-display')) {
                    // Update current reference
                    currentDetailAccount = updatedAccount;

                    // Restart timer if needed
                    if (updatedAccount.next_payout_in !== undefined) {
                        startLiveInterestTimer(updatedAccount.next_payout_in);
                    }

                    // Update Balance Display if element exists
                    // We need to target the balance div specifically. It doesn't have an ID in previous code, 
                    // relying on full innerHTML refresh or adding IDs.
                    // Ideally we close and reopen or use specific IDs.
                    // Let's just re-open the modal to be safe and consistent, 
                    // although it might be abrupt. Better: Add IDs to the modal HTML.

                    // Actually, simplest fix for "User thinks it's broken":
                    // If timer is at 0 or "Jetzt", and we got new data, refresh.
                    openDetailModal(updatedAccount);
                }
            }
        }
    }).catch(err => {
        console.error('loadSavings Error:', err);
        displaySavings([]);
    });
}

function displaySavings(savings) {
    const container = document.getElementById('savingsList');
    if (!container) return;

    if (!savings || savings.length === 0) {
        container.innerHTML = `
            <div class="empty-state-container" style="display: flex; flex-direction: column; align-items: center; justify-content: center; padding: 60px 20px; text-align: center;">
                <div style="font-size: 80px; margin-bottom: 24px; color: rgba(255,255,255,0.05); background: rgba(255,255,255,0.02); width: 160px; height: 160px; border-radius: 50%; display: flex; align-items: center; justify-content: center; border: 1px solid rgba(255,255,255,0.05);">
                    <i class="fas fa-piggy-bank"></i>
                </div>
                <h3 style="font-size: 24px; font-weight: 700; color: #fff; margin-bottom: 12px;">${safeL('no_savings')}</h3>
                <p style="font-size: 16px; color: rgba(255,255,255,0.5); max-width: 400px; line-height: 1.6; margin-bottom: 32px;">
                    ${safeL('no_savings_desc')}
                </p>
                <div style="display: flex; gap: 12px;">
                    <button onclick="showCreateSavingsModal()" class="btn-primary" style="padding: 14px 32px; font-size: 16px; font-weight: 600; border-radius: 12px; border: none; background: linear-gradient(135deg, #6C5DD3 0%, #8B5CF6 100%); color: white; cursor: pointer; box-shadow: 0 4px 15px rgba(108, 93, 211, 0.3); transition: transform 0.2s;">
                        <i class="fas fa-plus-circle" style="margin-right: 8px;"></i> ${safeL('create_savings_btn')}
                    </button>
                    ${(config && config.savings && config.savings.FixedDeposit && config.savings.FixedDeposit.enabled) ? `
                    <button onclick="showCreateFixedDepositModal()" style="padding: 14px 32px; font-size: 16px; font-weight: 600; border-radius: 12px; border: 1px solid rgba(255,255,255,0.1); background: rgba(255,255,255,0.05); color: white; cursor: pointer; transition: background 0.2s;">
                        <i class="fas fa-certificate" style="margin-right: 8px;"></i> ${safeL('fixed_deposit.create_btn')}
                    </button>
                    ` : ''}
                </div>
            </div>
        `;
        return;
    }

    const festgeldBtn = (config && config.savings && config.savings.FixedDeposit && config.savings.FixedDeposit.enabled) ? `
        <div style="margin-bottom: 20px; display: flex; justify-content: flex-end;">
            <button onclick="showCreateFixedDepositModal()" style="padding: 8px 16px; font-size: 13px; font-weight: 600; border-radius: 8px; border: 1px solid rgba(255,255,255,0.1); background: rgba(255,255,255,0.05); color: white; cursor: pointer; display: flex; align-items: center; gap: 6px;">
                 <i class="fas fa-certificate"></i> ${safeL('fixed_deposit.create_btn')}
            </button>
        </div>
    ` : '';

    container.innerHTML = festgeldBtn + savings.map(saving => {
        // Calculate Goal Progress
        const goal = saving.savings_goal || 0;
        const balance = saving.balance || 0;
        const progress = goal > 0 ? Math.min((balance / goal) * 100, 100) : 0;

        // Custom styling for Fixed Deposit accounts
        const isFixed = saving.account_type === 'fixed';
        const cardBg = isFixed
            ? 'linear-gradient(135deg, rgba(16, 185, 129, 0.1) 0%, rgba(6, 78, 59, 0.4) 100%)'
            : 'linear-gradient(135deg, rgba(30, 30, 40, 0.95) 0%, rgba(20, 20, 25, 0.98) 100%)';
        const borderColor = isFixed ? 'rgba(16, 185, 129, 0.3)' : 'rgba(255,255,255,0.08)';

        return `
        <div class="savings-card" onclick="${isFixed ? '' : `showSavingsDetail('${saving.account_number}')`}" style="
            background: ${cardBg}; 
            border: 1px solid ${borderColor}; 
            border-radius: 20px; 
            padding: 24px; 
            position: relative; 
            overflow: hidden; 
            box-shadow: 0 20px 50px rgba(0,0,0,0.3);
            transition: transform 0.2s ease, box-shadow 0.2s ease;
            cursor: pointer;
            margin-bottom: 15px; /* Added spacing */
        " onmouseover="this.style.transform='translateY(-5px)'; this.style.boxShadow='0 25px 60px rgba(0,0,0,0.4)';" 
           onmouseout="this.style.transform='translateY(0)'; this.style.boxShadow='0 20px 50px rgba(0,0,0,0.3)';">
            
            <!-- Background Decoration -->
            <div style="position: absolute; top: -30px; right: -30px; width: 200px; height: 200px; background: radial-gradient(circle, rgba(${isFixed ? '16, 185, 129' : '108, 93, 211'}, 0.15) 0%, transparent 70%); filter: blur(20px); pointer-events: none;"></div>
            <div style="position: absolute; top: 20px; right: 20px; font-size: 100px; color: rgba(255,255,255,0.02); transform: rotate(15deg); pointer-events: none;">
                <i class="fas fa-${isFixed ? 'certificate' : 'piggy-bank'}"></i>
            </div>
            
            <!-- Content -->
            <div style="position: relative; z-index: 2;">
                <div style="display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 20px;">
                    <div>
                        <h3 class="savings-name" style="font-size: 20px; font-weight: 700; color: #fff; margin-bottom: 4px;">${saving.account_name}</h3>
                        <div style="font-family: 'JetBrains Mono', monospace; color: rgba(255,255,255,0.4); font-size: 12px;">${saving.account_number}</div>
                    </div>
                     <div style="
                        background: rgba(16, 185, 129, 0.1); 
                        color: #10b981; 
                        padding: 4px 10px; 
                        border-radius: 8px; 
                        font-size: 12px; 
                        font-weight: 600; 
                        border: 1px solid rgba(16, 185, 129, 0.2);
                        display: flex; align-items: center; gap: 6px;
                    ">
                        <i class="fas fa-percentage"></i> ${(saving.interest_rate * 100).toFixed(1)}%
                    </div>
                </div>

                <div class="savings-balance" style="
                    font-size: 32px; 
                    font-weight: 800; 
                    color: #fff;
                    letter-spacing: -0.5px;
                    margin-bottom: 20px;
                ">${formatMoney(saving.balance)}</div>
                
                ${isFixed ? `
                     <div style="font-size: 12px; color: rgba(255,255,255,0.5); font-style: italic;">
                        ${safeL('fixed_deposit.locked_until')}: ${new Date(saving.last_interest * 1000).toLocaleDateString()}
                     </div>
                ` : (goal > 0 ? `
                <div style="margin-top: 15px;">
                    <div style="display: flex; justify-content: space-between; margin-bottom: 6px; font-size: 12px; font-weight: 500;">
                        <span style="color: rgba(255,255,255,0.6);">${safeL('savings.label_target')} ${formatMoney(goal)}</span>
                        <span style="color: #8B5CF6;">${progress.toFixed(0)}%</span>
                    </div>
                    <div style="height: 6px; background: rgba(255,255,255,0.1); border-radius: 3px; overflow: hidden;">
                        <div style="width: ${progress}%; height: 100%; background: linear-gradient(90deg, #6C5DD3, #8B5CF6); border-radius: 3px;"></div>
                    </div>
                </div>
                ` : `<div style="font-size: 12px; color: rgba(255,255,255,0.3); font-style: italic;">${safeL('savings.click_details_goals')}</div>`)}
            </div>
        </div>
    `}).join('');
}


let currentDetailAccount = null;

window.showSavingsDetail = function (accountNumber) {
    // 1. Fetch latest data for this specific account to ensure we have goal/balance up to date
    fetchNUI('getAccountDetails', { accountNumber: accountNumber }).then(account => {
        if (!account) {
            // Fallback to local search if callback fails or returns null
            fetchNUI('getAllAccounts').then(accounts => {
                const acc = accounts.find(a => a.account_number === accountNumber);
                if (acc) openDetailModal(acc);
            });
            return;
        }
        openDetailModal(account);
    });
};

function openDetailModal(account) {
    currentDetailAccount = account;
    const goal = account.savings_goal || 0;
    const progress = goal > 0 ? Math.min((account.balance / goal) * 100, 100) : 0;


    // Calculate Time String (Precise)
    let timeString = safeL('savings.timer_soon');
    if (account.next_payout_in !== undefined) {
        let minutes = Math.floor(account.next_payout_in / 60);
        if (minutes < 0) minutes = 0;

        if (minutes >= 60) {
            const hours = Math.floor(minutes / 60);
            const remainingMins = minutes % 60;
            timeString = remainingMins > 0
                ? safeL('savings.timer_format_hm').replace('{h}', hours).replace('{m}', remainingMins)
                : safeL('savings.timer_format_h').replace('{h}', hours);
        } else {
            timeString = safeL('savings.timer_format_m').replace('{m}', minutes);
        }
    }

    const content = `
        <div style="padding: 10px;">
            <!-- Header Editing -->
            <div style="display: flex; align-items: center; justify-content: space-between; margin-bottom: 25px;">
                <div style="flex: 1;">
                    <label style="font-size: 11px; text-transform: uppercase; color: rgba(255,255,255,0.4); font-weight: 600; letter-spacing: 1px;">${safeL('savings.label_account_name')}</label>
                    <div style="display: flex; align-items: center; gap: 10px;">
                        <input type="text" id="detailNameInput" value="${account.account_name}" 
                            style="background: transparent; border: none; border-bottom: 1px solid rgba(255,255,255,0.2); color: white; font-size: 24px; font-weight: 700; width: 100%; padding: 4px 0; transition: all 0.2s;"
                            onfocus="this.style.borderBottomColor='#8B5CF6'" onblur="this.style.borderBottomColor='rgba(255,255,255,0.2)'">
                        <i class="fas fa-pen" style="color: rgba(255,255,255,0.3); font-size: 14px;"></i>
                    </div>
                </div>
                 <!-- Interest INFO -->
                 <div style="text-align: right;">
                    <label style="font-size: 11px; text-transform: uppercase; color: rgba(255,255,255,0.4); font-weight: 600; letter-spacing: 1px;">${safeL('savings.label_next_interest')}</label>
                    <div style="font-size: 14px; font-weight: 600; color: #10B981; display: flex; align-items: center; justify-content: flex-end; gap: 6px;">
                         <i class="fas fa-clock"></i> <span id="interest-timer-display">${safeL('savings.timer_calculating')}</span>
                    </div>
                </div>
            </div>

            <!-- Big Balance -->
            <div style="background: rgba(255,255,255,0.03); border-radius: 16px; padding: 20px; border: 1px solid rgba(255,255,255,0.05); margin-bottom: 25px; text-align: center;">
                <div style="font-size: 13px; color: rgba(255,255,255,0.5); margin-bottom: 4px;">${safeL('savings.label_balance')}</div>
                <div style="font-size: 36px; font-weight: 800; color: #fff; letter-spacing: -1px; margin-bottom: 20px;">${formatMoney(account.balance)}</div>
                
                <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 12px;">
                     <button class="btn-action" onclick="showDepositSavingsModal('${account.account_number}')" style="justify-content: center; background: rgba(16, 185, 129, 0.15); color: #10b981; border: 1px solid rgba(16, 185, 129, 0.2);">
                        <i class="fas fa-arrow-down" style="margin-right: 8px;"></i> ${safeL('savings.deposit')}
                    </button>
                    <button class="btn-action" onclick="showWithdrawSavingsModal('${account.account_number}', ${account.balance})" style="justify-content: center; background: rgba(239, 68, 68, 0.15); color: #ef4444; border: 1px solid rgba(239, 68, 68, 0.2);">
                        <i class="fas fa-arrow-up" style="margin-right: 8px;"></i> ${safeL('savings.withdraw')}
                    </button>
                </div>
            </div>

            <!-- Goal Section -->
            <div style="background: rgba(139, 92, 246, 0.05); border-radius: 16px; padding: 20px; border: 1px solid rgba(139, 92, 246, 0.2); margin-bottom: 25px;">
                <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 15px;">
                    <div style="display: flex; align-items: center; gap: 10px;">
                        <div style="width: 32px; height: 32px; background: rgba(139, 92, 246, 0.2); border-radius: 50%; display: flex; align-items: center; justify-content: center;">
                            <i class="fas fa-bullseye" style="color: #8B5CF6;"></i>
                        </div>
                        <span style="font-weight: 600; color: #fff;">${safeL('savings.label_savings_goal')}</span>
                    </div>
                </div>

                <div style="margin-bottom: 15px;">
                     <label style="font-size: 11px; color: rgba(255,255,255,0.4);">${safeL('savings.label_goal_amount')}</label>
                     <input type="number" id="detailGoalInput" value="${goal > 0 ? goal : ''}" placeholder="0.00"
                            style="width: 100%; background: rgba(0,0,0,0.2); border: 1px solid rgba(255,255,255,0.1); border-radius: 8px; padding: 10px; color: white; font-weight: 600; font-family: 'JetBrains Mono'; margin-top: 4px;">
                </div>

                <div style="margin-top: 15px;">
                    <div style="display: flex; justify-content: space-between; margin-bottom: 6px; font-size: 12px;">
                        <span style="color: rgba(255,255,255,0.6);">${safeL('savings.label_progress')}</span>
                         <span style="color: #8B5CF6; font-weight: 700;">${progress.toFixed(1)}%</span>
                    </div>
                    <div style="height: 8px; background: rgba(0,0,0,0.3); border-radius: 4px; overflow: hidden;">
                        <div style="width: ${progress}%; height: 100%; background: linear-gradient(90deg, #6C5DD3, #8B5CF6); border-radius: 4px; transition: width 0.5s;"></div>
                    </div>
                </div>
            </div>
            
            <!-- Delete Section -->
            <!-- Delete Section -->
             <div style="display: flex; justify-content: center; margin-top: 25px; border-top: 1px solid rgba(255,255,255,0.05); padding-top: 20px;">
                <button onclick="showDeleteSavingsModal('${account.account_number}', ${account.balance})" style="
                    background: rgba(239, 68, 68, 0.1); 
                    color: #ef4444; 
                    border: 1px solid rgba(239, 68, 68, 0.2); 
                    font-size: 13px; 
                    font-weight: 600;
                    cursor: pointer; 
                    display: flex; align-items: center; gap: 8px; 
                    padding: 10px 24px;
                    border-radius: 8px;
                    transition: all 0.2s;
                " onmouseover="this.style.background='rgba(239, 68, 68, 0.2)'; this.style.borderColor='#ef4444'" onmouseout="this.style.background='rgba(239, 68, 68, 0.1)'; this.style.borderColor='rgba(239, 68, 68, 0.2)'">
                    <i class="fas fa-trash-alt"></i> ${safeL('savings.label_delete_account')}
                </button>
            </div>

        </div>
    `;

    showModal(safeL('savings.details_title'), content, () => {
        saveAccountDetails(account.account_number);
    }, safeL('common.save'), safeL('common.close'));

    // Live Timer Logic
    startLiveInterestTimer(account.next_payout_in || 0);
}

// Global reference for timer to prevent multiple intervals
let interestInterval = null;

function startLiveInterestTimer(initialSeconds) {
    if (interestInterval) clearInterval(interestInterval);

    let secondsLeft = initialSeconds;

    const updateDisplay = () => {
        const display = document.getElementById('interest-timer-display');
        if (!display) {
            // Element gone (modal closed), kill interval
            clearInterval(interestInterval);
            return;
        }

        if (secondsLeft <= 0) {
            display.textContent = safeL('savings.timer_now');
            // Optional: You could reload here to show money update, 
            // but that might be annoying if user is typing
            return;
        }

        const minutes = Math.floor(secondsLeft / 60);
        const secs = Math.floor(secondsLeft % 60);

        let text = '';
        if (minutes >= 60) {
            const hours = Math.floor(minutes / 60);
            const mins = minutes % 60;
            text = mins > 0
                ? safeL('savings.timer_format_hm').replace('{h}', hours).replace('{m}', mins)
                : safeL('savings.timer_format_h').replace('{h}', hours);
        } else if (minutes > 0) {
            text = safeL('savings.timer_format_ms').replace('{m}', minutes).replace('{s}', secs);
        } else {
            text = safeL('savings.timer_format_s').replace('{s}', secs);
        }

        display.textContent = text;
        secondsLeft--;
    };

    // Run immediately then interval
    updateDisplay();
    interestInterval = setInterval(updateDisplay, 1000);
}

function saveAccountDetails(accountNumber) {
    const newName = document.getElementById('detailNameInput').value;
    const newGoalVal = document.getElementById('detailGoalInput').value;
    const newGoal = newGoalVal === "" ? 0 : newGoalVal; // Send 0 if empty

    fetchNUI('updateAccountDetails', {
        accountNumber: accountNumber,
        newName: newName,
        goal: newGoal
    }).then(res => {
        if (res && res.success) {
            closeModal(true);
            currentDetailAccount = null; // Prevent re-opening
            showNotification({ type: 'success', title: safeL('savings.saved_title'), description: safeL('common.saved_success') });
            loadSavings(); // Reload list
        } else {
            // Show detailed error if available (e.g. database_error)
            const err = res ? (res.error || 'error_generic') : 'error_connection';
            showNotification({ type: 'error', title: safeL('common.error'), description: safeL(err) || err });
        }
    }).catch(e => {
        showNotification({ type: 'error', title: safeL('common.error'), description: safeL('common.connection_error').replace('{msg}', e.message) });
    });
}

window.showDeleteSavingsModal = function (accountNumber, balance) {
    // Logic remains mostly same but can close the detail modal first if needed, 
    // but showModal usually replaces content. 

    if (balance > 0.01) {
        showNotification({ type: 'error', title: safeL('common.error'), description: safeL('common.account_not_empty') });
        return;
    }

    const content = `
        <div style="text-align: center; padding: 20px 0;">
             <div style="width: 70px; height: 70px; background: rgba(239, 68, 68, 0.1); border-radius: 50%; display: flex; align-items: center; justify-content: center; margin: 0 auto 24px auto; box-shadow: 0 0 30px rgba(239, 68, 68, 0.2);">
                <i class="fas fa-trash-alt" style="font-size: 32px; color: #ef4444;"></i>
            </div>
            <p style="font-size: 18px; color: #fff; margin-bottom: 8px; font-weight: 600;">${safeL('savings.delete_account_confirm')}</p>
            <p style="font-size: 14px; color: rgba(255,255,255,0.5);">${safeL('savings.action_cannot_be_undone')}</p>
            <div style="margin-top: 16px; padding: 8px 16px; background: rgba(255,255,255,0.05); border-radius: 8px; font-family: 'JetBrains Mono', monospace; font-size: 12px; color: #aaa; display: inline-block;">
                ${accountNumber}
            </div>
        </div>
    `;

    showModal(safeL('savings.delete_account'), content, () => {
        fetchNUI('deleteAccount', { accountNumber: accountNumber }).then(response => {
            if (response.success) {
                closeModal(true);
                loadSavings();
                if (typeof loadAccounts === 'function') loadAccounts();
            } else {
                showNotification({ type: 'error', title: safeL('common.error'), description: safeL(response.error || 'error_generic') });
                // If failed, maybe go back to detail? For now just close.
                closeModal(true);
            }
        });
    }, safeL('savings.delete_account'), safeL('common.cancel'));
}

window.showCreateSavingsModal = function () {
    const content = `
        <div class="form-group">
            <label>${safeL('account_name')}</label>
            <input type="text" id="newSavingsName" placeholder="${safeL('account_name_placeholder')}" class="form-input">
            <small>${safeL('account_name_hint')}</small>
        </div>
        <div class="form-info">
            <p>${safeL('account_savings_desc')}</p>
        </div>
    `;

    showModal(safeL('create_savings'), content, () => {
        const nameInput = document.getElementById('newSavingsName');
        const name = nameInput ? nameInput.value.trim() : '';
        const submitBtn = document.querySelector('#modalContainer .modal-btn-primary');

        if (name.length < 3) {
            showNotification({ type: 'error', title: safeL('common.error'), description: safeL('account_name_too_short') });
            window.resetModalLoading();
            return;
        }

        if (submitBtn) submitBtn.disabled = true;

        fetchNUI('createAccountSECURE', {
            accountType: 'savings',
            accountName: name
        }).then(response => {
            if (submitBtn) submitBtn.disabled = false;

            if (response.success) {
                closeModal(true);
                showNotification({ type: 'success', title: safeL('common.success'), description: safeL('account_created') });
                loadSavings();
                updateBalances();
                if (typeof loadAccounts === 'function') loadAccounts();
            } else {
                showNotification({ type: 'error', title: safeL('common.error'), description: safeL(response.error || 'error_generic') });
            }
            window.resetModalLoading();
        }).catch(err => {
            if (submitBtn) submitBtn.disabled = false;
            showNotification({ type: 'error', title: safeL('common.error'), description: safeL('error_generic') });
            window.resetModalLoading();
        });
    }, safeL('create'), safeL('common.cancel'));
};

window.showDepositSavingsModal = function (accountNumber) {
    if (!myPersonalAccount) {
        showNotification({ type: 'error', title: safeL('common.error'), description: safeL('savings.error_no_personal_account') });
        return;
    }

    const content = `
        <div class="form-group mb-4">
            <label style="display: block; margin-bottom: 8px; color: var(--text-secondary);">${safeL('amount')}</label>
            <input type="number" id="savingsAmountInput" class="modal-input" placeholder="0.00" style="width: 100%; padding: 12px; background: rgba(255,255,255,0.05); border: 1px solid rgba(255,255,255,0.1); border-radius: 8px; color: #fff;">
        </div>
    `;

    showModal(safeL('deposit'), content, () => {
        const amount = parseFloat(document.getElementById('savingsAmountInput').value);
        if (!amount || amount <= 0) return;

        fetchNUI('internalTransfer', {
            amount: amount,
            fromAccount: myPersonalAccount.account_number,
            toAccount: accountNumber
        }).then(response => {
            if (response && response.success) {
                closeModal(true);
                loadSavings();
                updateBalances();
            } else {
                closeModal(true);
                const errorMsg = response ? (response.error || 'error_generic') : 'error_connection';
                showNotification({ type: 'error', title: safeL('common.error'), description: safeL(errorMsg) });
            }
        }).catch(e => {
            closeModal(true);
            showNotification({ type: 'error', title: safeL('common.error'), description: safeL('error_generic') });
        });
    }, safeL('deposit'));
};

window.showWithdrawSavingsModal = function (accountNumber, maxBalance) {
    if (!myPersonalAccount) {
        showNotification({ type: 'error', title: safeL('common.error'), description: safeL('savings.error_no_personal_account') });
        return;
    }

    const content = `
        <div class="form-group mb-4">
            <label style="display: block; margin-bottom: 8px; color: var(--text-secondary);">${safeL('amount')}</label>
            <input type="number" id="savingsWithdrawInput" class="modal-input" placeholder="0.00" max="${maxBalance}" style="width: 100%; padding: 12px; background: rgba(255,255,255,0.05); border: 1px solid rgba(255,255,255,0.1); border-radius: 8px; color: #fff;">
        </div>
    `;

    showModal(safeL('withdraw'), content, () => {
        const amount = parseFloat(document.getElementById('savingsWithdrawInput').value);
        if (!amount || amount <= 0) return;

        fetchNUI('internalTransfer', {
            amount: amount,
            fromAccount: accountNumber,
            toAccount: myPersonalAccount.account_number
        }).then(response => {
            if (response && response.success) {
                closeModal(true);
                loadSavings();
                updateBalances();
            } else {
                closeModal(true);
                const errorMsg = response ? (response.error || 'error_generic') : 'error_connection';
                showNotification({ type: 'error', title: safeL('common.error'), description: safeL(errorMsg) });
            }
        }).catch(e => {
            closeModal(true);
            showNotification({ type: 'error', title: safeL('common.error'), description: safeL('error_generic') });
        });
    }, safeL('withdraw'));
};



window.showCreateFixedDepositModal = function () {
    // Check config
    const fdConfig = (config && config.savings && config.savings.FixedDeposit)
        ? config.savings.FixedDeposit
        : null;

    if (!fdConfig || !fdConfig.enabled) {
        showNotification({ type: 'error', title: safeL('common.error'), description: safeL('fixed_deposit.disabled') });
        return;
    }

    if (!myPersonalAccount) {
        showNotification({ type: 'error', title: safeL('common.error'), description: safeL('savings.error_no_personal_account') });
        return;
    }

    const termsHTML = fdConfig.terms.map((term, index) => {
        const ratePercent = (term.rate * 100).toFixed(1);
        return `
            <div class="chk-term-option" onclick="selectTerm(this, ${index}, ${term.days}, ${term.rate})"
                 style="background: rgba(255,255,255,0.05); border: 1px solid rgba(255,255,255,0.1); border-radius: 12px; padding: 15px; cursor: pointer; transition: all 0.2s; margin-bottom: 10px;">
                <div style="display: flex; justify-content: space-between; align-items: center;">
                    <div>
                        <div style="color: #fff; font-weight: 700; font-size: 16px;">${term.days} ${safeL('fixed_deposit.days')}</div>
                        <div style="color: rgba(255,255,255,0.5); font-size: 12px;">${safeL('fixed_deposit.duration_label')}</div>
                    </div>
                    <div style="background: rgba(16, 185, 129, 0.15); color: #10B981; padding: 6px 12px; border-radius: 8px; font-weight: 700;">
                        ${ratePercent}%
                    </div>
                </div>
            </div>
        `;
    }).join('');

    const content = `
        <div style="padding: 10px;">
            <div style="margin-bottom: 24px;">
                <label style="display: block; color: rgba(255,255,255,0.5); font-size: 12px; text-transform: uppercase; margin-bottom: 8px;">${safeL('fixed_deposit.duration_label')}</label>
                <div id="term-options-container">
                    ${termsHTML}
                </div>
                <input type="hidden" id="selectedTermIndex">
            </div>

            <div style="margin-bottom: 24px;">
                <label style="display: block; color: rgba(255,255,255,0.5); font-size: 12px; text-transform: uppercase; margin-bottom: 8px;">${safeL('fixed_deposit.amount_label')}</label>
                <div style="position: relative;">
                    <input type="number" id="fdAmount" placeholder="0.00" oninput="calculateFdReturn()"
                        style="width: 100%; background: rgba(0,0,0,0.3); border: 1px solid rgba(255,255,255,0.1); padding: 16px; border-radius: 12px; color: white; font-size: 18px; font-weight: 600; font-family: 'JetBrains Mono';">
                    <div style="position: absolute; right: 16px; top: 50%; transform: translateY(-50%); color: rgba(255,255,255,0.3);">EUR</div>
                </div>
                <div style="display: flex; justify-content: space-between; margin-top: 8px; font-size: 12px;">
                    <span style="color: rgba(255,255,255,0.4);">${safeL('common.available')}: <span style="color: #fff; cursor: pointer;" onclick="document.getElementById('fdAmount').value='${myPersonalAccount.balance}'; calculateFdReturn();">${formatMoney(myPersonalAccount.balance)}</span></span>
                </div>
            </div>

            <div style="background: rgba(108, 93, 211, 0.1); border: 1px solid rgba(108, 93, 211, 0.2); border-radius: 12px; padding: 16px; display: none;" id="returnCalculation">
                <div style="display: flex; justify-content: space-between; margin-bottom: 8px; font-size: 13px;">
                    <span style="color: rgba(255,255,255,0.6);">${safeL('fixed_deposit.expected_return')}</span>
                    <span style="color: #fff; font-weight: 700;" id="calcTotal">0,00 €</span>
                </div>
                <div style="display: flex; justify-content: space-between; font-size: 13px;">
                    <span style="color: rgba(255,255,255,0.6);">${safeL('fixed_deposit.profit')}</span>
                    <span style="color: #10B981; font-weight: 700;" id="calcProfit">+0,00 €</span>
                </div>
            </div>
        </div>
    `;

    showModal(safeL('fixed_deposit.title'), content, () => {
        const amount = parseFloat(document.getElementById('fdAmount').value);
        const termIndex = document.getElementById('selectedTermIndex').value;

        if (!amount || amount <= 0) {
            showNotification({ type: 'error', title: safeL('common.error'), description: safeL('common.invalid_amount') });
            return;
        }
        if (!termIndex && termIndex !== '0') {
            showNotification({ type: 'error', title: safeL('common.error'), description: safeL('common.select_term') });
            return;
        }

        const selectedTerm = fdConfig.terms[parseInt(termIndex)];

        // Final Confirmation
        // In a real app we might show another modal, but let's trust the button
        fetchNUI('createFixedDeposit', {
            amount: amount,
            days: selectedTerm.days,
            rate: selectedTerm.rate
        }).then(res => {
            if (res && res.success) {
                closeModal(true);
                showNotification({
                    type: 'success',
                    title: safeL('fixed_deposit.success_title'),
                    description: safeL('fixed_deposit.success_desc')
                        .replace('{amount}', formatMoney(amount))
                        .replace('{days}', selectedTerm.days)
                        .replace('{rate}', (selectedTerm.rate * 100).toFixed(1))
                });
                loadSavings(); // Reload to show new account
                updateBalances();
            } else {
                closeModal(true);
                const errorMsg = res && res.error ? res.error : 'error_generic';
                showNotification({ type: 'error', title: safeL('common.error'), description: safeL(errorMsg) });
            }
        });

    }, safeL('fixed_deposit.create_btn'));

    // Inject styles and scripts for the modal interactions
    window.selectTerm = function (el, index, days, rate) {
        document.querySelectorAll('.chk-term-option').forEach(div => {
            div.style.borderColor = 'rgba(255,255,255,0.1)';
            div.style.background = 'rgba(255,255,255,0.05)';
        });
        el.style.borderColor = '#6C5DD3';
        el.style.background = 'rgba(108, 93, 211, 0.15)';

        document.getElementById('selectedTermIndex').value = index;

        // Store current rate for calc
        el.parentElement.setAttribute('data-current-rate', rate);
        calculateFdReturn();
    };

    window.calculateFdReturn = function () {
        const amount = parseFloat(document.getElementById('fdAmount').value) || 0;
        const container = document.getElementById('term-options-container');
        const rate = parseFloat(container.getAttribute('data-current-rate')) || 0;

        const calcBox = document.getElementById('returnCalculation');

        if (amount > 0 && rate > 0) {
            calcBox.style.display = 'block';
            const profit = amount * rate;
            const total = amount + profit;

            document.getElementById('calcTotal').textContent = formatMoney(total);
            document.getElementById('calcProfit').textContent = '+' + formatMoney(profit);
        } else {
            calcBox.style.display = 'none';
        }
    };
};


