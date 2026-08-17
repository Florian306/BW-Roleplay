// ============================================================================
// SOCIETY / BUSINESS Module (ESX AddonAccount Integration)
// ============================================================================

let currentBusinessAccount = null;

function loadBusiness() {
    const container = document.getElementById('businessList');
    if (!container) return;

    // Lade Spinner zeigen
    container.innerHTML = `
        <div style="display: flex; justify-content: center; padding: 40px;">
            <i class="fas fa-circle-notch fa-spin" style="font-size: 32px; color: #6C5DD3;"></i>
        </div>
    `;

    fetchNUI('getBusinessAccount').then(response => {
        if (!response || !response.success) {
            container.innerHTML = `<div class="empty-state">
                <i class="fas fa-lock" style="font-size: 48px; margin-bottom: 20px; color: rgba(255,255,255,0.1);"></i><br>
                ${safeL('business.no_access') || 'Kein Zugriff auf das Firmenkonto!'}
            </div>`;
            return;
        }

        currentBusinessAccount = response.account;
        displayBusiness(currentBusinessAccount);
    }).catch(err => {
        console.error('loadBusiness Error:', err);
        container.innerHTML = `<div class="empty-state">${safeL('error_generic')}</div>`;
    });
}

function displayBusiness(account) {
    const container = document.getElementById('businessList');
    if (!container) return;

    let txHtml = '';
    const perms = account.permissions || { deposit: false, withdraw: false, history: false, isBoss: false };

    if (perms.history) {
        if (account.transactions && account.transactions.length > 0) {
            txHtml = account.transactions.map(tx => {
                const isDeposit = tx.type === 'deposit';
                const iconClass = isDeposit ? 'fa-arrow-down' : 'fa-arrow-up';
                const amountClass = isDeposit ? 'text-success' : 'text-danger';
                const sign = isDeposit ? '+' : '-';

                return `
                <div style="display: flex; justify-content: space-between; align-items: center; padding: 12px 15px; background: rgba(255,255,255,0.02); border-radius: 8px; margin-bottom: 8px;">
                    <div style="display: flex; align-items: center; gap: 15px;">
                        <div style="width: 36px; height: 36px; border-radius: 50%; background: ${isDeposit ? 'rgba(16, 185, 129, 0.1)' : 'rgba(239, 68, 68, 0.1)'}; color: ${isDeposit ? '#10b981' : '#ef4444'}; display: flex; align-items: center; justify-content: center;">
                            <i class="fas ${iconClass}"></i>
                        </div>
                        <div>
                            <div style="color: #fff; font-weight: 600; font-size: 14px;">${tx.description || (isDeposit ? 'Einzahlung' : 'Auszahlung')}</div>
                            <div style="color: rgba(255,255,255,0.4); font-size: 11px;">${new Date(tx.timestamp || tx.created_at).toLocaleString()}</div>
                        </div>
                    </div>
                    <div class="${amountClass}" style="font-weight: 700;">
                        ${sign} ${formatMoney(Math.abs(tx.amount))}
                    </div>
                </div>`;
            }).join('');
        } else {
            txHtml = `<div style="text-align: center; color: rgba(255,255,255,0.3); padding: 20px;">Keine Transaktionen gefunden</div>`;
        }
    } else {
        txHtml = `
            <div style="text-align: center; color: rgba(255,255,255,0.3); padding: 30px; background: rgba(0,0,0,0.2); border-radius: 12px; border: 1px dashed rgba(255,255,255,0.1);">
                <i class="fas fa-eye-slash" style="font-size: 32px; margin-bottom: 15px; color: rgba(255,255,255,0.1);"></i><br>
                Du hast keine Berechtigung, die Fraktions-Historie einzusehen.
            </div>`;
    }

    let depositBtn = perms.deposit
        ? `<button class="btn-action" onclick="showBusinessDeposit()" style="background: linear-gradient(135deg, rgba(16, 185, 129, 0.1) 0%, rgba(16, 185, 129, 0.2) 100%); border: 1px solid rgba(16, 185, 129, 0.3); padding: 15px; border-radius: 12px; color: #10b981; font-weight: 700; font-size: 16px; cursor: pointer; transition: all 0.2s;">
            <i class="fas fa-arrow-down" style="margin-right: 8px;"></i> ${safeL('deposit')}
           </button>` : '';

    let withdrawBtn = perms.withdraw
        ? `<button class="btn-action" onclick="showBusinessWithdraw()" style="background: linear-gradient(135deg, rgba(239, 68, 68, 0.1) 0%, rgba(239, 68, 68, 0.2) 100%); border: 1px solid rgba(239, 68, 68, 0.3); padding: 15px; border-radius: 12px; color: #ef4444; font-weight: 700; font-size: 16px; cursor: pointer; transition: all 0.2s;">
            <i class="fas fa-arrow-up" style="margin-right: 8px;"></i> ${safeL('withdraw')}
           </button>` : '';

    let settingsBtn = perms.isBoss
        ? `<div onclick="showBusinessSettings()" style="background: rgba(255,255,255,0.05); border: 1px solid rgba(255,255,255,0.1); width: 36px; height: 36px; border-radius: 8px; display: flex; align-items: center; justify-content: center; cursor: pointer; transition: 0.2s; position: absolute; right: 20px; top: 20px; z-index: 2;" onmouseover="this.style.background='rgba(255,255,255,0.1)'" onmouseout="this.style.background='rgba(255,255,255,0.05)'" title="Rechteverwaltung">
               <i class="fas fa-cog" style="color: #a78bfa; font-size: 16px;"></i>
           </div>` : '';

    container.innerHTML = `
        <div class="business-card" style="background: linear-gradient(135deg, #1a1a2e 0%, #16213e 100%); border: 1px solid rgba(139, 92, 246, 0.3); border-radius: 16px; padding: 30px; position: relative; overflow: hidden; box-shadow: 0 10px 30px rgba(0,0,0,0.3);">
            
            <!-- Background Icon -->
            <div style="position: absolute; top: -20px; right: -20px; font-size: 120px; color: rgba(139, 92, 246, 0.05); transform: rotate(15deg); pointer-events: none;">
                <i class="fas fa-building"></i>
            </div>
            
            ${settingsBtn}
            
            <div class="business-header" style="display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 30px; position: relative; z-index: 1;">
                <div>
                    <div style="display: flex; align-items: center; gap: 10px; margin-bottom: 8px;">
                        <h3 class="business-name" style="font-size: 26px; font-weight: 800; color: #fff; margin: 0;">${account.label || 'Firmenkonto'}</h3>
                        <span style="background: rgba(139, 92, 246, 0.2); color: #8B5CF6; padding: 4px 10px; border-radius: 6px; font-size: 11px; text-transform: uppercase; letter-spacing: 1px; font-weight: 800;">FRAKTION</span>
                    </div>
                    <div class="business-iban" style="font-family: monospace; color: rgba(255,255,255,0.6); font-size: 14px; letter-spacing: 2px;">${(account.name || '').toUpperCase()}</div>
                </div>
            </div>

            <div class="business-stats" style="margin-bottom: 30px; position: relative; z-index: 1; padding: 20px; background: rgba(0,0,0,0.2); border-radius: 12px; border: 1px solid rgba(255,255,255,0.05);">
                 <div style="font-size: 13px; color: rgba(255,255,255,0.5); text-transform: uppercase; margin-bottom: 5px; font-weight: 600; letter-spacing: 1px;">Gesellschaftsvermögen</div>
                 <div style="font-size: 36px; font-weight: 800; color: #fff; text-shadow: 0 2px 10px rgba(139, 92, 246, 0.3);">${formatMoney(account.balance)} <span style="font-size: 20px; color: #8B5CF6;">${account.currency || '€'}</span></div>
            </div>

            ${(depositBtn || withdrawBtn) ? `
            <div class="business-actions" style="display: grid; grid-template-columns: ${depositBtn && withdrawBtn ? '1fr 1fr' : '1fr'}; gap: 15px; position: relative; z-index: 1;">
                ${depositBtn}
                ${withdrawBtn}
            </div>` : ''}
            
        </div>
        
        <div style="margin-top: 30px;">
            <h4 style="color: #fff; font-size: 18px; font-weight: 700; margin-bottom: 15px;">Kürzliche Fraktions-Transaktionen</h4>
            <div style="max-height: 300px; overflow-y: auto; padding-right: 10px;">
                ${txHtml}
            </div>
        </div>
    `;
}

window.showBusinessDeposit = function () {
    const content = `
        <div class="form-group mb-4">
            <label style="display: block; margin-bottom: 8px; color: var(--text-secondary); font-weight: 600; text-transform: uppercase; font-size: 12px;">${safeL('amount')}</label>
            <div style="position: relative;">
                <i class="fas fa-euro-sign" style="position: absolute; left: 15px; top: 50%; transform: translateY(-50%); color: rgba(255,255,255,0.4);"></i>
                <input type="number" id="bizAmountInput" class="modal-input" placeholder="0.00" style="width: 100%; padding: 15px 15px 15px 45px; background: rgba(255,255,255,0.05); border: 1px solid rgba(16, 185, 129, 0.3); border-radius: 12px; color: #fff; font-size: 18px; font-weight: 600; outline: none; transition: all 0.2s;" onfocus="this.style.boxShadow='0 0 15px rgba(16, 185, 129, 0.2)'" onblur="this.style.boxShadow='none'">
            </div>
            <div style="text-align: right; margin-top: 8px; font-size: 12px; color: rgba(255,255,255,0.4);">
                Von privatem Bankkonto: <span style="color: #10B981; cursor: pointer;" onclick="document.getElementById('bizAmountInput').value = ${playerData.money.bank}">${formatMoney(playerData.money.bank)}</span>
            </div>
        </div>
    `;

    showModal(safeL('deposit'), content, () => {
        const amount = parseFloat(document.getElementById('bizAmountInput').value);
        if (!amount || amount <= 0) return;

        showProcessWindow(true);
        fetchNUI('businessDeposit', { amount: amount }).then(response => {
            closeProcessWindow();
            if (response.success) {
                closeModal();
                showNotification({ type: 'success', title: 'Erfolg', description: 'Einzahlung erfolgreich.' });
                // Refresh data
                fetchNUI('getPlayerData').then(data => { if (data) playerData = data; updateBalances(); });
                loadBusiness();
            } else {
                showNotification({ type: 'error', title: 'Fehler', description: safeL(response.error) || 'Einzahlung fehlgeschlagen.' });
            }
        }).catch(() => closeProcessWindow());
    }, safeL('deposit'));

    setTimeout(() => {
        const input = document.getElementById('bizAmountInput');
        if (input) input.focus();
    }, 100);
};

window.showBusinessWithdraw = function () {
    if (!currentBusinessAccount) return;

    const content = `
        <div class="form-group mb-4">
            <label style="display: block; margin-bottom: 8px; color: var(--text-secondary); font-weight: 600; text-transform: uppercase; font-size: 12px;">${safeL('amount')}</label>
            <div style="position: relative;">
                <i class="fas fa-euro-sign" style="position: absolute; left: 15px; top: 50%; transform: translateY(-50%); color: rgba(255,255,255,0.4);"></i>
                <input type="number" id="bizAmountInput" class="modal-input" placeholder="0.00" style="width: 100%; padding: 15px 15px 15px 45px; background: rgba(255,255,255,0.05); border: 1px solid rgba(239, 68, 68, 0.3); border-radius: 12px; color: #fff; font-size: 18px; font-weight: 600; outline: none; transition: all 0.2s;" onfocus="this.style.boxShadow='0 0 15px rgba(239, 68, 68, 0.2)'" onblur="this.style.boxShadow='none'">
            </div>
            <div style="text-align: right; margin-top: 8px; font-size: 12px; color: rgba(255,255,255,0.4);">
                Verfügbar in Fraktionskasse: <span style="color: #ef4444; cursor: pointer;" onclick="document.getElementById('bizAmountInput').value = ${currentBusinessAccount.balance}">${formatMoney(currentBusinessAccount.balance)}</span>
            </div>
        </div>
    `;

    showModal(safeL('withdraw'), content, () => {
        const amount = parseFloat(document.getElementById('bizAmountInput').value);
        if (!amount || amount <= 0) return;

        showProcessWindow(true);
        fetchNUI('businessWithdraw', { amount: amount }).then(response => {
            closeProcessWindow();
            if (response.success) {
                closeModal();
                showNotification({ type: 'success', title: 'Erfolg', description: 'Auszahlung erfolgreich.' });
                // Refresh data
                fetchNUI('getPlayerData').then(data => { if (data) playerData = data; updateBalances(); });
                loadBusiness();
            } else {
                showNotification({ type: 'error', title: 'Fehler', description: safeL(response.error) || 'Auszahlung fehlgeschlagen.' });
            }
        }).catch(() => closeProcessWindow());
    }, safeL('withdraw'));

    setTimeout(() => {
        const input = document.getElementById('bizAmountInput');
        if (input) input.focus();
    }, 100);
};

// Veraltet: Ersetzen die Custom Business Creation
window.showCreateBusinessModal = function () {
    showNotification({ type: 'error', title: 'Deaktiviert', description: 'Dieses Feature ist serverseitig deaktiviert. Fraktionskonten sind an den Job geknüpft.' });
};

// Manager/Boss Einstellungen für die Fraktion (Rechtesystem)
window.showBusinessSettings = function () {
    showProcessWindow(true);
    fetchNUI('getSocietyPermissions').then(permissions => {
        closeProcessWindow();
        if (!permissions) {
            showNotification({ type: 'error', title: 'Fehler', description: 'Konnte Berechtigungen nicht laden.' });
            return;
        }

        let content = `<div class="custom-scroll" style="max-height: 400px; overflow-y: auto; overflow-x: hidden; padding-right: 15px;">
            <style>
                .custom-scroll::-webkit-scrollbar { width: 8px; }
                .custom-scroll::-webkit-scrollbar-track { background: rgba(0,0,0,0.2); border-radius: 4px; }
                .custom-scroll::-webkit-scrollbar-thumb { background: rgba(139, 92, 246, 0.5); border-radius: 4px; }
                .custom-scroll::-webkit-scrollbar-thumb:hover { background: rgba(139, 92, 246, 0.8); }
                
                .perm-checkbox {
                    appearance: none;
                    width: 18px;
                    height: 18px;
                    border: 2px solid rgba(255,255,255,0.2);
                    border-radius: 4px;
                    background: rgba(0,0,0,0.3);
                    cursor: pointer;
                    position: relative;
                    transition: all 0.2s;
                }
                .perm-checkbox:checked {
                    background: #10b981;
                    border-color: #10b981;
                }
                .perm-checkbox:checked::after {
                    content: '✓';
                    position: absolute;
                    color: white;
                    font-size: 12px;
                    font-weight: bold;
                    top: 50%;
                    left: 50%;
                    transform: translate(-50%, -50%);
                }
                .perm-card {
                    background: rgba(20, 20, 25, 0.95); 
                    border: 1px solid rgba(255,255,255,0.05); 
                    border-radius: 12px; 
                    padding: 16px; 
                    margin-bottom: 12px;
                    transition: all 0.2s;
                }
                .perm-card:hover {
                    box-shadow: 0 4px 15px rgba(0,0,0,0.3);
                    border-color: rgba(139, 92, 246, 0.3);
                }
            </style>`;

        if (permissions.length === 0) {
            content += `<div style="text-align: center; color: rgba(255,255,255,0.4); padding: 20px;">Keine Ränge gefunden.</div>`;
        } else {
            content += permissions.map(p => `
                <div class="perm-card">
                    <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 16px;">
                        <div style="font-weight: 800; color: #fff; font-size: 16px; letter-spacing: 0.5px;">
                            ${p.label} <span style="color: rgba(255,255,255,0.3); font-size: 12px; font-weight: normal; margin-left: 5px;">(Rang ${p.grade})</span>
                        </div>
                    </div>
                    
                    <div style="display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 15px; margin-left: 5px;">
                        <!-- Deposit -->
                        <label style="display: flex; align-items: center; gap: 10px; cursor: pointer; color: rgba(255,255,255,0.8); font-size: 13px; font-weight: 600;">
                            <input type="checkbox" id="perm_dep_${p.grade}" class="perm-checkbox" ${p.canDeposit ? 'checked' : ''}>
                            Einzahlen
                        </label>
                        <!-- Withdraw -->
                        <label style="display: flex; align-items: center; gap: 10px; cursor: pointer; color: rgba(255,255,255,0.8); font-size: 13px; font-weight: 600;">
                            <input type="checkbox" id="perm_wit_${p.grade}" class="perm-checkbox" ${p.canWithdraw ? 'checked' : ''}>
                            Auszahlen
                        </label>
                        <!-- History -->
                        <label style="display: flex; align-items: center; gap: 10px; cursor: pointer; color: rgba(255,255,255,0.8); font-size: 13px; font-weight: 600;">
                            <input type="checkbox" id="perm_his_${p.grade}" class="perm-checkbox" ${p.canHistory ? 'checked' : ''}>
                            Verlauf
                        </label>
                    </div>
                </div>
            `).join('');
        }

        content += `</div>`;

        const grades = permissions.map(p => p.grade);

        showModal('Rechteverwaltung', content, () => {
            showProcessWindow(true);
            const updates = grades.map(grade => fetchNUI('updateSocietyPermissions', {
                grade: grade,
                permissions: {
                    canDeposit: document.getElementById('perm_dep_' + grade).checked,
                    canWithdraw: document.getElementById('perm_wit_' + grade).checked,
                    canHistory: document.getElementById('perm_his_' + grade).checked
                }
            }));

            Promise.all(updates).then(() => {
                closeProcessWindow();
                showNotification({ type: 'success', title: 'Erfolg', description: 'Alle Berechtigungen gespeichert.' });
                closeModal();
                loadBusiness();
            }).catch(() => {
                closeProcessWindow();
                showNotification({ type: 'error', title: 'Fehler', description: 'Es gab ein Problem beim Speichern.' });
            });
        }, 'Speichern', false); // Zeigt "Speichern" und einen "Abbrechen" Button

    }).catch(() => {
        closeProcessWindow();
    });
};


