// ============================================================================
// ACCOUNTS Module
// ============================================================================

function loadAccounts() {
    fetchNUI('getAccounts').then(data => {
        if (data.accounts) {
            displayAccounts(data.accounts);
        }
    });
}

function displayAccounts(accounts) {
    const container = document.getElementById('accountsList');
    if (!container) return;

    if (!accounts || accounts.length === 0) {
        container.innerHTML = '<div class="empty-state">Keine Konten gefunden</div>';
        return;
    }

    container.innerHTML = accounts.map(account => `
        <div class="account-card">
            <div class="account-header">
                <div class="account-name">${account.name}</div>
                <div class="account-type">${account.type}</div>
            </div>
            <div class="account-balance">${formatMoney(account.balance)}</div>
            <div class="account-number">IBAN: ${account.iban || 'N/A'}</div>
        </div>
    `).join('');
}


