// ============================================================================
// TRANSACTIONS Module  
// ============================================================================

function loadTransactions() {
    fetchNUI('getTransactions').then(data => {
        // Handle both data structures: data.transactions (from object) or data (if direct array)
        let transactions = data.transactions || data;

        // Force to Array if it's an object (Lua tables sometimes serialize as Objects)
        if (!Array.isArray(transactions)) {
            if (transactions && typeof transactions === 'object') {
                transactions = Object.values(transactions);
            } else {
                transactions = [];
            }
        }

        displayTransactions(transactions);
    }).catch(err => {
        console.error('Failed to load transactions:', err);
        const container = document.getElementById('transactionHistory');
        if (container) {
            container.innerHTML = `<div class="empty-state">${L('transactions.error_loading')}</div>`;
        }
    });
}

function displayTransactions(transactions) {
    const container = document.getElementById('transactionHistory');
    if (!container) return;

    if (!transactions || transactions.length === 0) {
        container.innerHTML = `<div class="empty-state">${L('transactions.empty')}</div>`;
        return;
    }

    const txHtml = transactions.map((tx, index) => {
        const lowerDesc = (tx.description || '').toLowerCase();
        const isLoanPayout = lowerDesc.includes('loan approved') || lowerDesc.includes('kredit genehmigt') || tx.type === 'loan_payout';
        const isDeposit = tx.type === 'deposit' || tx.type === 'transfer_in' || tx.type === 'salary' || tx.type === 'investment_sell' || isLoanPayout;
        const iconClass = isDeposit ? 'fa-arrow-down' : 'fa-arrow-up';
        const amountClass = isDeposit ? 'text-success' : 'text-danger';
        const sign = isDeposit ? '+' : '-';

        const delay = Math.min(index * 0.05, 1.0);


        const dateObj = new Date(tx.created_at);
        const dateLocale = L('common.date_locale') !== 'common.date_locale' ? L('common.date_locale') : 'de-DE';
        const formattedDate = dateObj.toLocaleString(dateLocale, {
            day: '2-digit',
            month: '2-digit',
            year: 'numeric',
            hour: '2-digit',
            minute: '2-digit'
        });

        let title = tx.description;
        if (!title) {
            switch (tx.type) {
                case 'deposit': title = L('transactions.deposit'); break;
                case 'withdraw': title = L('transactions.withdraw'); break;
                case 'transfer_in': title = L('transactions.transfer_in'); break;
                case 'transfer_out': title = L('transactions.transfer_out'); break;
                case 'salary': title = L('transactions.salary'); break;
                case 'investment_buy': title = L('transactions.investment_buy'); break;
                case 'investment_sell': title = L('transactions.investment_sell'); break;
                default: title = L('transactions.unknown_description'); break;
            }
        } else {

            const lowerDesc = tx.description.toLowerCase();
            if (lowerDesc.includes('cash deposit')) title = L('transactions.cash_deposit');
            else if (lowerDesc.includes('cash withdrawal')) title = L('transactions.cash_withdrawal');
            else if (lowerDesc.includes('manual loan payment')) title = L('transactions.manual_loan_payment');
            else if (lowerDesc.includes('auto loan payment')) title = L('transactions.auto_loan_payment');
            else if (lowerDesc.includes('loan approved')) title = L('transactions.loan_approved');
            else if (lowerDesc.includes('transfer to')) title = L('transactions.transfer_to') + ' ' + tx.description.replace(/Transfer to /i, '');
            else if (lowerDesc.includes('transfer from')) title = L('transactions.transfer_from') + ' ' + tx.description.replace(/Transfer from /i, '');
        }

        const hasMetadata = tx.metadata && tx.metadata !== '{}' && tx.metadata !== JSON.stringify({});
        const clickAttr = hasMetadata ? `onclick="showTransactionDetails('${encodeURIComponent(JSON.stringify(tx))}')"` : '';
        const cursorStyle = hasMetadata ? 'cursor: pointer;' : '';

        return `
        <div class="transaction-row" style="opacity: 0; animation: slideInTx 0.4s ease-out forwards; animation-delay: ${delay}s; ${cursorStyle}" ${clickAttr}>
            <div class="tx-icon ${isDeposit ? 'deposit' : 'withdraw'}">
                <i class="fas ${iconClass}"></i>
            </div>
            <div class="tx-info">
                <div class="tx-title">${title}</div>
                <div class="tx-date">${formattedDate}</div>
            </div>
            <div class="tx-amount ${amountClass}">
                ${sign} ${formatMoney(Math.abs(tx.amount))}
            </div>
        </div>
        `;
    }).join('');

    container.innerHTML = txHtml;

    if (!document.getElementById('tx-full-animation-style')) {
        const style = document.createElement('style');
        style.id = 'tx-full-animation-style';
        style.innerHTML = `
            @keyframes slideInTx {
                from { opacity: 0; transform: translateY(10px); }
                to { opacity: 1; transform: translateY(0); }
            }
        `;
        document.head.appendChild(style);
    }
}


window.showTransactionDetails = function (txJson) {
    try {
        const tx = JSON.parse(decodeURIComponent(txJson));
        let metadata = {};
        if (typeof tx.metadata === 'string') {
            metadata = JSON.parse(tx.metadata);
        } else {
            metadata = tx.metadata || {};
        }

        let detailsHtml = '';

        if (tx.type.includes('investment')) {
            detailsHtml = `
                <div class="modal-detail-row">
                    <span class="label">Asset:</span>
                    <span class="value">${metadata.symbol || '-'}</span>
                </div>
                 <div class="modal-detail-row">
                    <span class="label">Menge:</span>
                    <span class="value">${metadata.quantity || '-'}</span>
                </div>
                <div class="modal-detail-row">
                    <span class="label">Preis pro Stück:</span>
                    <span class="value">${formatMoney(metadata.price || 0)}</span>
                </div>
            `;
        } else if (metadata.fee) {
            detailsHtml = `
                <div class="modal-detail-row">
                    <span class="label">Gebühr:</span>
                    <span class="value">${formatMoney(metadata.fee)}</span>
                </div>
            `;
        }

        if (metadata.tax_details) {
            detailsHtml += `<div class="tax-details-section" style="margin-top: 10px; width: 100%;">`;
            for (const [key, val] of Object.entries(metadata.tax_details)) {
                detailsHtml += `
                    <div class="modal-detail-row" style="margin-bottom: 6px;">
                        <span class="label" style="opacity: 0.8;">${key}:</span>
                        <span class="value" style="font-weight: 500; color: #f8fafc;">${val}</span>
                    </div>
                `;
            }
            detailsHtml += `</div><div class="details-divider" style="margin: 16px 0;"></div>`;
        }


        detailsHtml += `
            <div class="modal-detail-row">
                <span class="label">${L('transactions.id_label')}:</span>
                <span class="value small">${tx.transaction_id || '-'}</span>
            </div>
             <div class="modal-detail-row">
                <span class="label">Datum:</span>
                <span class="value">${new Date(tx.created_at).toLocaleString()}</span>
            </div>
            
            <div style="margin-top: 24px; width: 100%;">
                <button onclick="closeModal()" style="width: 100%; padding: 12px; border-radius: 12px; background: rgba(255,255,255,0.1); color: white; border: 1px solid rgba(255,255,255,0.2); cursor: pointer; font-weight: 600; transition: all 0.2s;" onmouseover="this.style.background='rgba(255,255,255,0.2)'" onmouseout="this.style.background='rgba(255,255,255,0.1)'">
                    Schließen
                </button>
            </div>
        `;

        showModal(
            'Details',
            `<div class="transaction-details-modal">
                <div class="amount-large ${tx.type.includes('deposit') || tx.type === 'investment_sell' ? 'text-success' : 'text-danger'}">
                    ${formatMoney(Math.abs(tx.amount))}
                </div>
                <div class="description-large">${tx.description}</div>
                <div class="details-divider"></div>
                ${detailsHtml}
            </div>`,
            null, // No confirm callback
            null, // Primary btn text ignored
            null, // Secondary btn text ignored
            true // Hide Default Buttons
        );

    } catch (e) {
        console.error('Error showing details', e);
    }
};


