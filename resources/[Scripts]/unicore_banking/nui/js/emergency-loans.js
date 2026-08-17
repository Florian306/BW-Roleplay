// ============================================================================
// Emergency Loans Module - Enhanced
// ============================================================================

let selectedEmergencyOption = null;

function showEmergencyLoanModal() {
    fetchNUI('getEmergencyLoan').then(data => {
        if (!data.available) {
            showNotification({
                title: L('loans.emergency.unavailable_title'),
                description: data.message || L('loans.emergency.default_unavailable'),
                type: 'error'
            });
            return;
        }

        const offer = data.offer;
        const cooldownText = data.cooldownDays > 0
            ? `<div style="color: #EF4444; font-size: 11px; margin-top: 6px; font-weight: 500;">⚠️ ${L('loans.emergency.cooldown').replace('{days}', data.cooldownDays)}</div>`
            : '';


        const options = [
            { amount: offer.minAmount, label: L('loans.emergency.options.start') },
            { amount: Math.floor((offer.minAmount + offer.maxAmount) / 2 / 100) * 100, label: L('loans.emergency.options.base') },
            { amount: offer.maxAmount, label: L('loans.emergency.options.max') }
        ];


        const uniqueOptions = [...new Map(options.map(item => [item.amount, item])).values()].sort((a, b) => a.amount - b.amount);
        selectedEmergencyOption = uniqueOptions[uniqueOptions.length - 1].amount; // Default to max

        const renderOptionCard = (opt) => {
            const isSelected = selectedEmergencyOption === opt.amount;
            const fee = opt.amount * 0.02;
            const payout = opt.amount - fee;
            const total = opt.amount * (1 + offer.interestRate);

            return `
            <div class="emergency-option-card ${isSelected ? 'selected' : ''}" onclick="selectEmergencyOption(${opt.amount}, this)">
                <div class="emergency-option-header">
                    <span class="emergency-label">${opt.label}</span>
                    <span class="emergency-amount">${formatMoney(opt.amount)}</span>
                </div>
                <div class="emergency-option-details">
                    <div class="detail-row">
                        <span>${L('loans.emergency.payout')}</span>
                        <span class="val-green">${formatMoney(payout)}</span>
                    </div>
                    <div class="detail-row">
                        <span>${L('loans.emergency.repayment')}</span>
                        <span class="val-purple">${formatMoney(total)}</span>
                    </div>
                </div>
                <div class="selection-indicator">
                    ${isSelected ? '<i class="fas fa-check-circle"></i>' : '<i class="far fa-circle"></i>'}
                </div>
            </div>`;
        };

        const modalHtml = `
            <div class="emergency-loan-container">

                <div class="emergency-header-card">
                    <div class="header-icon-box">
                        <i class="fas fa-bolt"></i>
                    </div>
                    <div class="header-info">
                        <div class="header-title">${L('loans.emergency.title')}</div>
                        <div class="header-subtitle">${L('loans.emergency.subtitle')}</div>
                    </div>
                </div>


                <div class="emergency-options-grid" id="emergencyOptionsGrid">
                    ${uniqueOptions.map(opt => renderOptionCard(opt)).join('')}
                </div>


                <div class="emergency-summary-card">
                    <div class="summary-title">${L('loans.emergency.conditions_title')}</div>
                    <div class="summary-grid">
                        <div class="summary-item">
                            <span class="label">${L('loans.modal.interest')}</span>
                            <span class="value orange">${(offer.interestRate * 100).toFixed(1)}%</span>
                        </div>
                        <div class="summary-item">

                        </div>
                        <div class="summary-item">
                            <span class="label">${L('loans.modal.fee')}</span>
                            <span class="value red">2%</span>
                        </div>
                    </div>
                    ${cooldownText}
                </div>


                <button class="emergency-action-btn" onclick="confirmEmergencyLoan()">
                    <i class="fas fa-paper-plane"></i> ${L('loans.emergency.btn_apply')}
                </button>
            </div>
            
            <style>
                .emergency-loan-container { padding: 10px; display: flex; flex-direction: column; height: 100%; }
                
                .emergency-header-card {
                    background: linear-gradient(135deg, rgba(239, 68, 68, 0.15), rgba(185, 28, 28, 0.25));
                    padding: 20px;
                    border-radius: 16px;
                    border: 1px solid rgba(239, 68, 68, 0.3);
                    margin-bottom: 24px;
                    display: flex;
                    align-items: center;
                    gap: 16px;
                    box-shadow: 0 8px 24px rgba(239, 68, 68, 0.12);
                }
                
                .header-icon-box {
                    width: 48px; height: 48px;
                    background: rgba(239, 68, 68, 0.2);
                    border-radius: 12px;
                    display: flex; align-items: center; justify-content: center;
                    font-size: 24px; color: #F87171;
                    box-shadow: 0 4px 12px rgba(239, 68, 68, 0.2);
                }
                
                .header-title { font-size: 22px; font-weight: 800; color: white; margin-bottom: 2px; text-transform: uppercase; letter-spacing: 0.5px; }
                .header-subtitle { font-size: 13px; color: rgba(255,255,255,0.7); }
                
                .emergency-options-grid {
                    display: grid;
                    grid-template-columns: repeat(3, 1fr);
                    gap: 12px;
                    margin-bottom: 24px;
                }
                
                .emergency-option-card {
                    background: rgba(255, 255, 255, 0.03);
                    border: 1px solid rgba(255, 255, 255, 0.1);
                    border-radius: 14px;
                    padding: 16px 12px;
                    cursor: pointer;
                    transition: all 0.3s ease;
                    position: relative;
                    display: flex; flex-direction: column; align-items: center; gap: 12px;
                }
                
                .emergency-option-card:hover { transform: translateY(-3px); background: rgba(255, 255, 255, 0.08); }
                
                .emergency-option-card.selected {
                    background: linear-gradient(135deg, rgba(239, 68, 68, 0.15), rgba(239, 68, 68, 0.05));
                    border-color: #EF4444;
                    box-shadow: 0 4px 16px rgba(239, 68, 68, 0.25);
                }
                
                .emergency-option-header { display: flex; flex-direction: column; align-items: center; gap: 4px; }
                .emergency-label { font-size: 11px; font-weight: 600; text-transform: uppercase; color: rgba(255,255,255,0.5); letter-spacing: 1px; }
                .emergency-amount { font-size: 20px; font-weight: 700; color: white; }
                
                .emergency-option-details { width: 100%; display: flex; flex-direction: column; gap: 6px; border-top: 1px solid rgba(255,255,255,0.1); padding-top: 10px; }
                .detail-row { display: flex; justify-content: space-between; font-size: 11px; }
                .detail-row span:first-child { color: rgba(255,255,255,0.6); }
                
                .val-green { color: #10B981; font-weight: 600; }
                .val-purple { color: #8B5CF6; font-weight: 600; }
                
                .selection-indicator { font-size: 18px; color: rgba(255,255,255,0.2); margin-top: 4px; transition: color 0.3s ease; }
                .emergency-option-card.selected .selection-indicator { color: #EF4444; }
                
                .emergency-summary-card {
                    background: rgba(15, 23, 42, 0.6);
                    border-radius: 12px;
                    padding: 16px;
                    border: 1px solid rgba(255,255,255,0.05);
                    margin-bottom: 20px;
                }
                
                .summary-title { font-size: 11px; font-weight: 700; color: rgba(255,255,255,0.4); margin-bottom: 12px; letter-spacing: 1px; }
                .summary-grid { display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 12px; }
                .summary-item { display: flex; flex-direction: column; gap: 4px; }
                .summary-item .label { font-size: 11px; color: rgba(255,255,255,0.5); }
                .summary-item .value { font-size: 14px; font-weight: 600; }
                .value.orange { color: #F59E0B; }
                .value.white { color: white; }
                .value.red { color: #EF4444; }
                
                .emergency-action-btn {
                    width: 100%;
                    padding: 16px;
                    background: linear-gradient(135deg, #EF4444 0%, #B91C1C 100%);
                    border: none;
                    border-radius: 12px;
                    color: white;
                    font-size: 16px;
                    font-weight: 700;
                    cursor: pointer;
                    display: flex;
                    align-items: center;
                    justify-content: center;
                    gap: 10px;
                    transition: all 0.3s ease;
                    box-shadow: 0 4px 12px rgba(239, 68, 68, 0.4);
                    margin-top: auto;
                }
                
                .emergency-action-btn:hover {
                    transform: translateY(-2px);
                    box-shadow: 0 6px 20px rgba(239, 68, 68, 0.6);
                }
                
                .emergency-action-btn:active {
                    transform: translateY(1px);
                }
            </style>
        `;

        showModal(L('loans.emergency.title').replace('Hilfe', 'Kredit beantragen'), modalHtml, null, null, null, true);
    });
}

window.selectEmergencyOption = function (amount, element) {
    selectedEmergencyOption = amount;


    document.querySelectorAll('.emergency-option-card').forEach(el => {
        el.classList.remove('selected');
        el.querySelector('.selection-indicator').innerHTML = '<i class="far fa-circle"></i>';
    });

    element.classList.add('selected');
    element.querySelector('.selection-indicator').innerHTML = '<i class="fas fa-check-circle"></i>';
}

window.confirmEmergencyLoan = function () {
    if (!selectedEmergencyOption) return;

    fetchNUI('applyEmergencyLoan', { amount: selectedEmergencyOption }).then(result => {
        if (result.success) {
            const fee = selectedEmergencyOption * 0.02;
            const payout = selectedEmergencyOption - fee;

            showNotification({
                title: L('loans.emergency.success_title'),
                description: L('loans.emergency.success_desc').replace('{amount}', formatMoney(selectedEmergencyOption)).replace('{payout}', formatMoney(payout)),
                type: 'success'
            });
            closeModal();
            if (typeof loadLoans === 'function') loadLoans();
            if (typeof updateBalances === 'function') updateBalances();
        } else {
            showNotification({
                title: L('loans.emergency.fail_title'),
                description: result.error ? L(result.error) : L('loans.emergency.fail_desc'),
                type: 'error'
            });
        }
    });
}

function updateEmergencyPreview() {

}
