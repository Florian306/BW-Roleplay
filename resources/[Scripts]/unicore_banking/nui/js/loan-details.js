window.showLoanDetails = function () {
    if (!selectedLoanOffer) {
        showNotification({
            type: 'warning',
            title: safeL('common.warning'),
            description: safeL('loans.select_loan_first')
        });
        return;
    }

    const offer = selectedLoanOffer;
    const monthlyPayment = (offer.amount * (1 + offer.interestRate)) / (offer.term / 30);
    const totalRepayment = offer.amount + (offer.amount * offer.interestRate) + offer.fee;
    const months = Math.ceil(offer.term / 30);

    // Generate repayment plan
    let repaymentPlan = '';
    let remaining = totalRepayment;

    for (let i = 1; i <= months; i++) {
        const payment = i === months ? remaining : monthlyPayment;
        remaining -= payment;
        repaymentPlan += `
                <tr>
                    <td>${i}</td>
                    <td>${formatMoney(payment)}</td>
                    <td>${formatMoney(Math.max(0, remaining))}</td>
                </tr>
            `;
    }

    const detailsHTML = `
            <div class="loan-details-container">
                <div class="loan-details-header">
                    <div class="loan-details-icon"><i class="fas fa-file-invoice-dollar"></i></div>
                    <div class="loan-details-title-section">
                        <div class="loan-details-type">${offer.label}</div>
                        <div class="loan-details-main-amount">${formatMoney(offer.amount)}</div>
                    </div>
                </div>

                <div class="loan-details-grid">
                    <div class="detail-item">
                        <span class="detail-label">${safeL('loans.loan_amount')}</span>
                        <span class="detail-value">${formatMoney(offer.amount)}</span>
                    </div>
                    <div class="detail-item">
                        <span class="detail-label">${safeL('loans.interest_rate')}</span>
                        <span class="detail-value orange">${(offer.interestRate * 100).toFixed(1)}%</span>
                    </div>
                    <div class="detail-item">
                        <span class="detail-label">${safeL('loans.fee')}</span>
                        <span class="detail-value red">${formatMoney(offer.fee)}</span>
                    </div>
                    <div class="detail-item">
                        <span class="detail-label">${safeL('loans.term_months')}</span>
                        <span class="detail-value">${months} ${safeL('loans.month')}</span>
                    </div>
                    <div class="detail-item highlight">
                        <span class="detail-label">${safeL('loans.monthly_payment')}</span>
                        <span class="detail-value purple">${formatMoney(monthlyPayment)}</span>
                    </div>
                    <div class="detail-item highlight">
                        <span class="detail-label">${safeL('loans.total_repayment')}</span>
                        <span class="detail-value purple">${formatMoney(totalRepayment)}</span>
                    </div>
                </div>

                <div class="repayment-plan-section">
                    <div class="repayment-plan-title">${safeL('loans.repayment_plan')}</div>
                    <table class="repayment-plan-table">
                        <thead>
                            <tr>
                                <th>${safeL('loans.month')}</th>
                                <th>${safeL('loans.payment')}</th>
                                <th>${safeL('loans.remaining')}</th>
                            </tr>
                        </thead>
                        <tbody>
                            ${repaymentPlan}
                        </tbody>
                    </table>
                </div>

                <div class="loan-details-actions">
                    <button class="loan-back-btn" onclick="showLoanApplicationModal()">
                        <i class="fas fa-arrow-left"></i> ${safeL('loans.back')}
                    </button>
                    <button class="loan-apply-btn" onclick="confirmLoanApplication()">
                        <i class="fas fa-check"></i> ${safeL('loans.apply_loan')}
                    </button>
                </div>
            </div>
            <style>
                .loan-details-container { padding: 20px; max-height: 70vh; overflow-y: auto; }
                .loan-details-header {
                    display: flex; align-items: center; gap: 16px;
                    background: linear-gradient(135deg, rgba(108, 93, 211, 0.15), rgba(139, 92, 246, 0.05));
                    padding: 20px; border-radius: 14px; margin-bottom: 24px;
                    border: 1px solid rgba(108, 93, 211, 0.3);
                }
                .loan-details-icon {
                    width: 56px; height: 56px;
                    background: rgba(108, 93, 211, 0.2);
                    border-radius: 12px;
                    display: flex; align-items: center; justify-content: center;
                    font-size: 28px; color: #8B5CF6;
                }
                .loan-details-type { font-size: 14px; color: rgba(255,255,255,0.6); margin-bottom: 4px; }
                .loan-details-main-amount { font-size: 32px; font-weight: 900; color: white; }
                .loan-details-grid {
                    display: grid; grid-template-columns: repeat(2, 1fr);
                    gap: 16px; margin-bottom: 24px;
                }
                .detail-item {
                    background: rgba(255,255,255,0.03);
                    padding: 16px; border-radius: 10px;
                    border: 1px solid rgba(255,255,255,0.05);
                }
                .detail-item.highlight {
                    background: rgba(108, 93, 211, 0.1);
                    border-color: rgba(108, 93, 211, 0.3);
                }
                .detail-label { display: block; font-size: 12px; color: rgba(255,255,255,0.5); margin-bottom: 6px; }
                .detail-value { display: block; font-size: 18px; font-weight: 700; color: white; }
                .detail-value.orange { color: #F59E0B; }
                .detail-value.red { color: #EF4444; }
                .detail-value.purple { color: #8B5CF6; }
                .repayment-plan-section {
                    background: rgba(15, 23, 42, 0.6);
                    padding: 20px; border-radius: 12px; margin-bottom: 20px;
                }
                .repayment-plan-title {
                    font-size: 14px; font-weight: 700;
                    color: rgba(255,255,255,0.7); margin-bottom: 16px;
                    text-transform: uppercase; letter-spacing: 1px;
                }
                .repayment-plan-table { width: 100%; border-collapse: collapse; }
                .repayment-plan-table th {
                    text-align: left; padding: 10px; font-size: 12px;
                    color: rgba(255,255,255,0.5);
                    border-bottom: 1px solid rgba(255,255,255,0.1);
                }
                .repayment-plan-table td {
                    padding: 10px; font-size: 13px; color: white;
                    border-bottom: 1px solid rgba(255,255,255,0.05);
                }
                .loan-details-actions { display: flex; gap: 12px; }
                .loan-back-btn, .loan-apply-btn {
                    flex: 1; padding: 16px; border: none;
                    border-radius: 12px; font-size: 15px; font-weight: 700;
                    cursor: pointer; display: flex; align-items: center;
                    justify-content: center; gap: 8px;
                    transition: all 0.3s ease;
                }
                .loan-back-btn {
                    background: rgba(255,255,255,0.05);
                    color: white; border: 1px solid rgba(255,255,255,0.1);
                }
                .loan-back-btn:hover { background: rgba(255,255,255,0.1); }
                .loan-apply-btn {
                    background: linear-gradient(135deg, #6C5DD3 0%, #8B5CF6 100%);
                    color: white; box-shadow: 0 4px 12px rgba(108, 93, 211, 0.4);
                }
                .loan-apply-btn:hover {
                    transform: translateY(-2px);
                    box-shadow: 0 6px 20px rgba(108, 93, 211, 0.6);
                }
            </style>
        `;

    showModal(safeL('loans.loan_details_title'), detailsHTML, null, null, null, true);
};

window.confirmLoanApplication = function () {
    if (!selectedLoanOffer) return;

    const offer = selectedLoanOffer;

    closeModal();

    fetchNUI('applyLoan', {
        amount: offer.amount,
        term: offer.term,
        type: offer.id
    }).then(res => {
        if (res.success) {
            showNotification({
                type: 'success',
                title: safeL('loans.approved'),
                description: safeL('loans.approved_desc')
            });

            selectedLoanOffer = null;

            window.loadLoans();
            if (window.updateBalances) window.updateBalances();
        } else {
            showNotification({
                type: 'error',
                title: safeL('loans.rejected'),
                description: res.error || safeL('loans.application_error')
            });
        }
    });
};

