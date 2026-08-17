// ============================================================================
// MARKET Module
// ============================================================================

function loadMarket() {
    fetchNUI('getMarket').then(data => {
        if (data.stocks) {
            displayMarket(data.stocks);
        }
    });
}

function displayMarket(stocks) {
    const container = document.getElementById('marketList');
    if (!container) return;

    if (!stocks || stocks.length === 0) {
        container.innerHTML = `<div class="empty-state">${L('investments.no_stocks')}</div>`;
        return;
    }

    container.innerHTML = stocks.map(stock => `
        <div class="stock-item">
            <div class="stock-symbol">${stock.symbol}</div>
            <div class="stock-name">${stock.name}</div>
            <div class="stock-price">${formatMoney(stock.price)}</div>
            <div class="stock-change ${stock.change >= 0 ? 'positive' : 'negative'}">
                ${stock.change >= 0 ? '+' : ''}${stock.change.toFixed(2)}%
            </div>
        </div>
    `).join('');
}


