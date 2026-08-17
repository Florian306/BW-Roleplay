// ============================================================================
// UniCore Banking - Investments Module (Stocks & Crypto)
// ============================================================================

// Global state
let marketData = {
    stocks: [],
    crypto: []
};

let portfolioData = {
    holdings: [],
    totalValue: 0,
    totalInvested: 0,
    profitLoss: 0
};

let watchlist = [];
let currentTab = 'stocks';



window.loadInvestments = function () {
    loadMarketData();
    loadPortfolio();
    loadMarketData();
    loadPortfolio();
    loadWatchlist();
    checkMarketNews();
};



const investmentsState = {
    currentTab: 'stocks',
    isLoading: false
};

// Simple Confetti Implementation
function showSuccessConfetti() {
    const colors = ['#6C5DD3', '#8B5CF6', '#ffffff', '#FFD700'];
    const container = document.getElementById('bankingContainer');

    for (let i = 0; i < 50; i++) {
        const confetti = document.createElement('div');
        confetti.style.position = 'absolute';
        confetti.style.width = '8px';
        confetti.style.height = '8px';
        confetti.style.backgroundColor = colors[Math.floor(Math.random() * colors.length)];
        confetti.style.left = Math.random() * 100 + '%';
        confetti.style.top = '-10px';
        confetti.style.borderRadius = '2px';
        confetti.style.zIndex = '1000';
        confetti.style.opacity = '0.8';
        confetti.style.pointerEvents = 'none';

        // Random animation properties
        const duration = Math.random() * 2 + 1;
        const delay = Math.random() * 0.5;

        confetti.style.transition = `top ${duration}s ease-in, transform ${duration}s linear, opacity ${duration}s ease-out`;

        container.appendChild(confetti);

        // Trigger animation
        setTimeout(() => {
            confetti.style.top = (Math.random() * 50 + 50) + '%';
            confetti.style.transform = `rotate(${Math.random() * 360}deg) translateX(${Math.random() * 20}px)`;
            confetti.style.opacity = '0';
        }, delay * 1000);

        // Cleanup
        setTimeout(() => {
            confetti.remove();
        }, (duration + delay) * 1000);
    }
}

window.switchInvestmentTab = function (tab) {
    currentTab = tab;

    // Update tab buttons
    document.querySelectorAll('.inv-tab').forEach(btn => {
        btn.classList.remove('active');
        if (btn.dataset.tab === tab) {
            btn.classList.add('active');
        }
    });

    // Update tab content
    document.querySelectorAll('.inv-tab-content').forEach(content => {
        content.classList.remove('active');
    });
    document.getElementById(`${tab}-content`).classList.add('active');

    // Load appropriate data
    if (tab === 'stocks') {
        renderStocksGrid();
    } else if (tab === 'crypto') {
        renderCryptoGrid();
    } else if (tab === 'portfolio') {
        renderPortfolio();
    } else if (tab === 'watchlist') {
        renderWatchlist();
    }
};



// Chart History Cache
let priceHistoryCache = {};

function loadMarketData() {


    fetchNUI('banking:server:getMarketData').then(data => {


        if (data && data.success) {
            marketData.stocks = data.stocks || [];
            marketData.crypto = data.crypto || [];

            // Process Stocks History
            marketData.stocks.forEach(stock => {
                processServerHistory(stock);
                priceHistoryCache[stock.symbol] = stock.priceHistory;
            });

            // Process Crypto History
            marketData.crypto.forEach(crypto => {
                processServerHistory(crypto);
                priceHistoryCache[crypto.symbol] = crypto.priceHistory;
            });



            // Start global background simulation
            if (typeof startGlobalSimulation === 'function') {
                startGlobalSimulation();
            }

            // Render current tab
            if (currentTab === 'stocks') {
                renderStocksGrid();
            } else if (currentTab === 'crypto') {
                renderCryptoGrid();
            } else if (currentTab === 'portfolio') {
                renderPortfolio();
            }
        } else {
            // Error handling (keep existing)
            console.error('[Investments] Failed to load market data - success=false');
            showNotification({
                type: 'error',
                title: safeL('common.error'),
                description: safeL('investments.error_loading')
            });

            if (currentTab === 'stocks') renderStocksGrid();
            else if (currentTab === 'crypto') renderCryptoGrid();
        }
    }).catch(err => {
        // Error handling (keep existing)
        console.error('[Investments] Error loading market data:', err);
        showNotification({
            type: 'error',
            title: safeL('common.error'),
            description: safeL('investments.error_loading')
        });

        if (currentTab === 'stocks') renderStocksGrid();
        else if (currentTab === 'crypto') renderCryptoGrid();
    });
}

function renderStocksGrid() {
    const grid = document.getElementById('stocksGrid');

    if (!marketData.stocks || marketData.stocks.length === 0) {
        grid.innerHTML = `
            <div class="empty-state">
                <i class="fas fa-chart-line" style="font-size: 64px; color: rgba(108, 93, 211, 0.3); margin-bottom: 20px;"></i>
                <h3>${safeL('investments.no_stocks')}</h3>
                <p>${safeL('investments.no_stocks_desc')}</p>
            </div>
        `;
        return;
    }

    // Remove empty state if present
    if (grid.querySelector('.empty-state')) grid.innerHTML = '';

    marketData.stocks.forEach(stock => {
        let card = grid.querySelector(`.asset-card[data-symbol="${stock.symbol}"]`);
        if (card) {
            updateAssetCardDOM(card, stock);
        } else {
            grid.insertAdjacentHTML('beforeend', createAssetCard(stock, 'stock'));
        }
        // Redraw chart to match new history
        drawMiniChart(stock.symbol, stock.priceHistory || []);
    });
}

function renderCryptoGrid() {
    const grid = document.getElementById('cryptoGrid');

    if (!marketData.crypto || marketData.crypto.length === 0) {
        grid.innerHTML = `
            <div class="empty-state">
                <i class="fab fa-bitcoin" style="font-size: 64px; color: rgba(108, 93, 211, 0.3); margin-bottom: 20px;"></i>
                <h3>${safeL('investments.no_crypto')}</h3>
                <p>${safeL('investments.no_crypto_desc')}</p>
            </div>
        `;
        return;
    }

    // Remove empty state if present
    if (grid.querySelector('.empty-state')) grid.innerHTML = '';

    marketData.crypto.forEach(crypto => {
        let card = grid.querySelector(`.asset-card[data-symbol="${crypto.symbol}"]`);
        if (card) {
            updateAssetCardDOM(card, crypto);
        } else {
            grid.insertAdjacentHTML('beforeend', createAssetCard(crypto, 'crypto'));
        }
        // Redraw chart
        drawMiniChart(crypto.symbol, crypto.priceHistory || []);
    });
}

function updateAssetCardDOM(card, asset) {
    const changePercent = asset.change_percent || 0;
    const isPositive = changePercent >= 0;
    const changeColor = isPositive ? '#10b981' : '#ef4444';
    const changeIcon = isPositive ? 'fa-arrow-up' : 'fa-arrow-down';

    // Update Price
    const priceEl = card.querySelector('.price-main');
    if (priceEl) priceEl.innerText = '€' + formatNumber(asset.price);

    // Update Change
    const changeEl = card.querySelector('.price-change');
    if (changeEl) {
        changeEl.style.color = changeColor;
        changeEl.innerHTML = `<i class="fas ${changeIcon}"></i> ${Math.abs(changePercent).toFixed(2)}%`;
    }

    // Update Buy Modal Price attribute (if stored on button)
    const buyBtn = card.querySelector('.buy-btn');
    if (buyBtn) {
        buyBtn.setAttribute('onclick', `event.stopPropagation(); showBuyModal('${asset.symbol}', '${card.dataset.type}', ${asset.price})`);
    }
}

function createAssetCard(asset, type) {
    const changePercent = asset.change_percent || 0;
    const isPositive = changePercent >= 0;
    const changeColor = isPositive ? '#10b981' : '#ef4444';
    const changeIcon = isPositive ? 'fa-arrow-up' : 'fa-arrow-down';

    const isInWatchlist = watchlist.some(w => w.symbol === asset.symbol && w.type === type);
    const watchlistIcon = isInWatchlist ? 'fas fa-star' : 'far fa-star';
    const watchlistColor = isInWatchlist ? '#f59e0b' : 'rgba(255,255,255,0.3)';

    // Supply Display (All Assets)
    let supplyHtml = '';
    if (asset.available_shares !== undefined) {
        const percent = Math.round((asset.available_shares / asset.max_shares) * 100);
        let color = '#10B981';
        if (percent < 20) color = '#EF4444';
        else if (percent < 50) color = '#F59E0B';

        supplyHtml = `
            <div class="asset-supply-container" style="margin-bottom: 16px;">
                <div style="display: flex; justify-content: space-between; font-size: 10px; color: rgba(255,255,255,0.4); margin-bottom: 4px; text-transform: uppercase; letter-spacing: 0.5px;">
                    <span>${safeL('investments.available_supply')}</span>
                    <span style="color: ${color}; font-weight: 600;">${Math.round(percent)}%</span>
                </div>
                <div style="width: 100%; height: 4px; background: rgba(255,255,255,0.05); border-radius: 4px; overflow: hidden;">
                    <div style="width: ${percent}%; height: 100%; background: ${color}; border-radius: 4px; transition: width 0.5s;"></div>
                </div>
            </div>
        `;
    }

    return `
        <div class="asset-card" data-symbol="${asset.symbol}" data-type="${type}" onclick="showAssetDetail('${asset.symbol}', '${type}')" style="cursor: pointer;">
            <div class="asset-header">
                <div class="asset-info">
                    <div class="asset-symbol">${asset.symbol}</div>
                    <div class="asset-name">${asset.name}</div>
                </div>
                <button class="watchlist-btn" onclick="event.stopPropagation(); toggleWatchlist('${asset.symbol}', '${type}')" title="${safeL('investments.add_to_watchlist')}">
                    <i class="${watchlistIcon}" style="color: ${watchlistColor};"></i>
                </button>
            </div>
            
            <div class="asset-price">
                <div class="price-main">€${formatNumber(asset.price)}</div>
                <div class="price-change" style="color: ${changeColor};">
                    <i class="fas ${changeIcon}"></i>
                    ${Math.abs(changePercent).toFixed(2)}%
                </div>
            </div>
            
            <div class="chart-container" style="position: relative; height: 70px; width: 100%; margin: 10px 0;">
                <canvas class="asset-chart" id="chart-${asset.symbol}"></canvas>
            </div>

            ${supplyHtml}
            
            <div class="asset-actions">
                <button class="asset-btn buy-btn" onclick="event.stopPropagation(); showBuyModal('${asset.symbol}', '${type}', ${asset.price})">
                    <i class="fas fa-arrow-up"></i>
                    ${safeL('investments.buy')}
                </button>
                <button class="asset-btn sell-btn" onclick="event.stopPropagation(); showSellModal('${asset.symbol}', '${type}', ${asset.price})">
                    <i class="fas fa-arrow-down"></i>
                    ${safeL('investments.sell')}
                </button>
            </div>
        </div>
    `;
}



// Track chart instances to destroy old ones
let chartInstances = {};

function drawMiniChart(symbol, priceHistory) {
    const canvas = document.getElementById(`chart-${symbol}`);
    if (!canvas) return;

    // Destroy existing chart if it exists
    if (chartInstances[symbol]) {
        chartInstances[symbol].destroy();
        delete chartInstances[symbol];
    }

    const ctx = canvas.getContext('2d');

    // Generate fake history if none provided
    if (!priceHistory || priceHistory.length === 0) {
        priceHistory = generateFakePriceHistory(20);
    }

    // Prepare data
    const labels = priceHistory.map((_, i) => i);
    const data = priceHistory.map(p => p.price);

    // Determine color based on trend
    const startPrice = priceHistory[0].price;
    const endPrice = priceHistory[priceHistory.length - 1].price;
    const isPositive = endPrice >= startPrice;
    const color = isPositive ? '#10b981' : '#ef4444';

    // Create new Chart
    chartInstances[symbol] = new Chart(ctx, {
        type: 'line',
        data: {
            labels: labels,
            datasets: [{
                data: data,
                borderColor: color,
                backgroundColor: (context) => {
                    const ctx = context.chart.ctx;
                    const gradient = ctx.createLinearGradient(0, 0, 0, ctx.canvas.height);
                    gradient.addColorStop(0, isPositive ? 'rgba(16, 185, 129, 0.2)' : 'rgba(239, 68, 68, 0.2)');
                    gradient.addColorStop(1, 'rgba(0, 0, 0, 0)');
                    return gradient;
                },
                borderWidth: 2,
                pointRadius: 0,
                pointHoverRadius: 4,
                fill: true,
                tension: 0.4 // Smooth curves
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            animation: {
                duration: 1000,
                easing: 'easeOutQuart'
            },
            plugins: {
                legend: { display: false },
                tooltip: {
                    enabled: true,
                    mode: 'index',
                    intersect: false,
                    backgroundColor: 'rgba(20, 20, 28, 0.9)',
                    titleColor: '#fff',
                    bodyColor: '#fff',
                    borderColor: 'rgba(255,255,255,0.1)',
                    borderWidth: 1,
                    padding: 8,
                    displayColors: false,
                    callbacks: {
                        title: () => '', // Hide title
                        label: (context) => '€' + formatNumber(context.raw)
                    }
                }
            },
            scales: {
                x: { display: false },
                y: { display: false, min: Math.min(...data) * 0.99, max: Math.max(...data) * 1.01 }
            },
            interaction: {
                mode: 'nearest',
                axis: 'x',
                intersect: false
            },
            layout: {
                padding: { top: 5, bottom: 5 } // Prevent clipping of thick lines
            }
        }
    });
}

function generateFakePriceHistory(points, currentPrice) {
    const history = [];
    currentPrice = currentPrice || 100;
    let price = currentPrice;

    // Generate backwards from current price
    for (let i = 0; i < points; i++) {
        history.unshift({ price: price });
        const change = (Math.random() - 0.5) * (currentPrice * 0.05); // 5% vol
        price -= change;
        price = Math.max(price, 0.1);
    }

    return history;
}



function loadPortfolio() {
    fetchNUI('banking:server:getPortfolio').then(data => {
        if (data && data.success) {
            portfolioData = data.portfolio || {
                holdings: [],
                totalValue: 0,
                totalInvested: 0,
                profitLoss: 0
            };

            if (currentTab === 'portfolio') {
                renderPortfolio();
            }
        }
    });
}

function renderPortfolio() {
    const summaryDiv = document.getElementById('portfolioSummary');
    const holdingsDiv = document.getElementById('portfolioHoldings');

    if (!portfolioData.holdings || portfolioData.holdings.length === 0) {
        summaryDiv.innerHTML = '';
        holdingsDiv.innerHTML = `
            <div class="empty-state">
                <i class="fas fa-briefcase" style="font-size: 48px; color: rgba(255,255,255,0.2); margin-bottom: 16px;"></i>
                <h3 data-i18n="investments.empty_portfolio_title">${safeL('investments.empty_portfolio_title')}</h3>
                <p data-i18n="investments.empty_portfolio_desc">${safeL('investments.empty_portfolio_desc')}</p>
                <button class="primary-btn" onclick="switchInvestmentTab('stocks')" style="margin-top: 20px;">
                    <i class="fas fa-chart-line"></i>
                    <span data-i18n="investments.start_investing">${safeL('investments.start_investing')}</span>
                </button>
            </div>
        `;
        return;
    }


    let liveTotalValue = 0;

    portfolioData.holdings.forEach(holding => {
        // Find current live price
        let liveAsset = null;
        if (holding.type === 'stock') {
            liveAsset = marketData.stocks.find(s => s.symbol === holding.symbol);
        } else {
            liveAsset = marketData.crypto.find(c => c.symbol === holding.symbol);
        }

        if (liveAsset) {
            // Update holding with live data
            holding.currentPrice = liveAsset.price;
            holding.currentValue = holding.quantity * liveAsset.price;
            const totalInvestedForHolding = holding.invested || (holding.buyPrice * holding.quantity) || 0;
            holding.profitLoss = holding.currentValue - totalInvestedForHolding;

            const oldTotalVal = holding.currentValue;

        }
        liveTotalValue += holding.currentValue;
    });


    portfolioData.totalValue = liveTotalValue;
    portfolioData.profitLoss = portfolioData.totalValue - portfolioData.totalInvested;


    const profitLossPercent = portfolioData.totalInvested > 0
        ? ((portfolioData.profitLoss / portfolioData.totalInvested) * 100).toFixed(2)
        : 0;
    const isProfitable = portfolioData.profitLoss >= 0;
    const plColor = isProfitable ? '#10b981' : '#ef4444';

    summaryDiv.innerHTML = `
        <div class="portfolio-stats">
            <div class="stat-card">
                <div class="stat-label" data-i18n="investments.total_value">${safeL('investments.total_value')}</div>
                <div class="stat-value">€${formatNumber(portfolioData.totalValue)}</div>
            </div>
            <div class="stat-card">
                <div class="stat-label" data-i18n="investments.total_invested">${safeL('investments.total_invested')}</div>
                <div class="stat-value">€${formatNumber(portfolioData.totalInvested)}</div>
            </div>
            <div class="stat-card">
                <div class="stat-label" data-i18n="investments.profit_loss">${safeL('investments.profit_loss')}</div>
                <div class="stat-value" style="color: ${plColor};">
                    ${isProfitable ? '+' : ''}€${formatNumber(portfolioData.profitLoss)}
                    <span style="font-size: 14px; margin-left: 8px;">(${isProfitable ? '+' : ''}${profitLossPercent}%)</span>
                </div>
            </div>
        </div>
    `;


    holdingsDiv.innerHTML = portfolioData.holdings.map(holding => `
        <div class="holding-card">
            <div class="holding-header">
                <div class="holding-symbol">${holding.symbol}</div>
                <div class="holding-type">${holding.type === 'stock' ? safeL('investments.stocks') : safeL('investments.crypto')}</div>
            </div>
            <div class="holding-details">
                <div class="detail-row">
                    <span data-i18n="investments.shares">${safeL('investments.shares')}:</span>
                    <strong>${formatNumber(holding.quantity)}</strong>
                </div>
                <div class="detail-row">
                    <span data-i18n="investments.price">${safeL('investments.price')}:</span>
                    <strong>€${formatNumber(holding.currentPrice)}</strong>
                </div>
                <div class="detail-row">
                    <span data-i18n="investments.current_value">${safeL('investments.current_value')}:</span>
                    <strong>€${formatNumber(holding.currentValue)}</strong>
                </div>
                <div class="detail-row">
                    <span data-i18n="investments.profit_loss">${safeL('investments.profit_loss')}:</span>
                    <strong style="color: ${holding.profitLoss >= 0 ? '#10b981' : '#ef4444'};">
                        ${holding.profitLoss >= 0 ? '+' : ''}€${formatNumber(holding.profitLoss)}
                    </strong>
                </div>
            </div>
            <button class="sell-btn-full" onclick="showSellModal('${holding.symbol}', '${holding.type}', ${parseFloat(holding.currentPrice)})">
                <i class="fas fa-arrow-down"></i>
                <span data-i18n="investments.sell">${safeL('investments.sell')}</span>
            </button>
        </div>
    `).join('');
}



function loadWatchlist() {
    fetchNUI('banking:server:getWatchlist').then(data => {
        if (data && data.success) {
            watchlist = data.watchlist || [];

            if (currentTab === 'watchlist') {
                renderWatchlist();
            }
        }
    });
}

function renderWatchlist() {
    const grid = document.getElementById('watchlistGrid');

    if (!watchlist || watchlist.length === 0) {
        grid.innerHTML = `
            <div class="empty-state">
                <i class="fas fa-star" style="font-size: 48px; color: rgba(255,255,255,0.2); margin-bottom: 16px;"></i>
                <p data-i18n="investments.no_watchlist">${safeL('investments.no_watchlist')}</p>
            </div>
        `;
        return;
    }


    const watchlistAssets = watchlist.map(w => {
        const assetList = w.type === 'stock' ? marketData.stocks : marketData.crypto;
        return assetList.find(a => a.symbol === w.symbol);
    }).filter(a => a !== undefined);

    grid.innerHTML = watchlistAssets.map(asset => {
        const type = watchlist.find(w => w.symbol === asset.symbol).type;
        return createAssetCard(asset, type);
    }).join('');

    // Draw charts
    setTimeout(() => {
        watchlistAssets.forEach(asset => drawMiniChart(asset.symbol, asset.priceHistory || []));
    }, 100);
}

window.toggleWatchlist = function (symbol, type) {
    const index = watchlist.findIndex(w => w.symbol === symbol && w.type === type);

    if (index >= 0) {
        // Remove from watchlist
        fetchNUI('banking:server:updateWatchlist', { symbol, type, action: 'remove' }).then(data => {
            if (data && data.success) {
                watchlist.splice(index, 1);
                showNotification({
                    type: 'success',
                    title: safeL('common.success'),
                    description: safeL('investments.success_watchlist_remove')
                });

                // Refresh current view
                if (currentTab === 'watchlist') {
                    renderWatchlist();
                } else if (currentTab === 'stocks') {
                    renderStocksGrid();
                } else if (currentTab === 'crypto') {
                    renderCryptoGrid();
                }
            }
        });
    } else {
        // Add to watchlist
        fetchNUI('banking:server:updateWatchlist', { symbol, type, action: 'add' }).then(data => {
            if (data && data.success) {
                watchlist.push({ symbol, type });
                showNotification({
                    type: 'success',
                    title: safeL('common.success'),
                    description: safeL('investments.success_watchlist_add')
                });

                // Refresh current view
                if (currentTab === 'stocks') {
                    renderStocksGrid();
                } else if (currentTab === 'crypto') {
                    renderCryptoGrid();
                }
            }
        });
    }
};



window.showBuyModal = function (symbol, type) {
    const assetList = type === 'stock' ? marketData.stocks : marketData.crypto;
    const asset = assetList.find(a => a.symbol === symbol);

    if (!asset) return;

    const fee = type === 'stock' ? 0.01 : 0.02; // 1% for stocks, 2% for crypto
    const feePercent = (fee * 100).toFixed(0);

    const content = `
        <div class="trade-modal">
            <div class="trade-asset-info">
                <div class="trade-symbol">${asset.symbol}</div>
                <div class="trade-name">${asset.name}</div>
                <div class="trade-price">€${formatNumber(asset.price)} <span data-i18n="investments.price_per_unit">${safeL('investments.price_per_unit')}</span></div>
            </div>
            
            <div class="trade-input-group">
                <label data-i18n="investments.amount">${safeL('investments.amount')}</label>
                <div class="input-with-max">
                    <input type="number" id="buyAmount" class="modal-input" min="1" step="1" placeholder="0">
                    <button class="max-btn" onclick="calculateMaxBuy('${symbol}', '${type}')">
                        <span data-i18n="investments.max">${safeL('investments.max')}</span>
                    </button>
                    ${asset.available_shares !== undefined ?
            `<div style="font-size: 10px; color: rgba(255,255,255,0.4); text-align: right; margin-top: 4px;">${safeL('investments.max_available')}: ${formatNumber(asset.available_shares)}</div>`
            : ''}
                </div>
            </div>
            
            <div class="trade-summary">
                <div class="summary-row">
                    <span data-i18n="investments.total">${safeL('investments.total')}:</span>
                    <strong id="buyTotal">€0.00</strong>
                </div>
                <div class="summary-row">
                    <span data-i18n="investments.fee">${safeL('investments.fee')} (${feePercent}%):</span>
                    <strong id="buyFee">€0.00</strong>
                </div>
                <div class="summary-row total-row">
                    <span data-i18n="investments.total_cost">${safeL('investments.total_cost')}:</span>
                    <strong id="buyTotalCost">€0.00</strong>
                </div>
            </div>
            
            <button class="trade-btn buy-btn-full" onclick="confirmBuy('${symbol}', '${type}')">
                <i class="fas fa-arrow-up"></i>
                <span data-i18n="investments.confirm_buy">${safeL('investments.confirm_buy')}</span>
            </button>
        </div>
    `;

    showModal(safeL('investments.buy_modal_title'), content, null, null, null, true);

    // Add input listener
    setTimeout(() => {
        const input = document.getElementById('buyAmount');
        if (input) {
            input.addEventListener('input', () => updateBuyCalculation(asset.price, fee));
            input.focus();
        }
    }, 100);
};

function updateBuyCalculation(price, feeRate) {
    const amount = parseFloat(document.getElementById('buyAmount').value) || 0;
    const subtotal = amount * price;
    const fee = subtotal * feeRate;
    const total = subtotal + fee;

    document.getElementById('buyTotal').textContent = `€${formatNumber(subtotal)}`;
    document.getElementById('buyFee').textContent = `€${formatNumber(fee)}`;
    document.getElementById('buyTotalCost').textContent = `€${formatNumber(total)}`;
}

window.calculateMaxBuy = function (symbol, type) {
    const assetList = type === 'stock' ? marketData.stocks : marketData.crypto;
    const asset = assetList.find(a => a.symbol === symbol);
    if (!asset) return;

    const fee = type === 'stock' ? 0.01 : 0.02;
    const availableBalance = (playerData && playerData.money && playerData.money.bank) ? playerData.money.bank : 0;

    // Calculate max shares: balance / (price * (1 + fee))
    let maxShares = Math.floor(availableBalance / (asset.price * (1 + fee)));

    // Check global supply limit
    if (asset.available_shares !== undefined) {
        if (maxShares > asset.available_shares) {
            maxShares = asset.available_shares;
        }
    }

    const input = document.getElementById('buyAmount');
    if (input) {
        input.value = maxShares;
        updateBuyCalculation(asset.price, fee);
    }
};

window.validateBuyAmount = function (amount, symbol, type) {
    const assetList = type === 'stock' ? marketData.stocks : marketData.crypto;
    const asset = assetList.find(a => a.symbol === symbol);
    if (asset && asset.available_shares !== undefined) {
        if (amount > asset.available_shares) {
            showNotification({ type: 'error', title: safeL('common.error'), description: safeL('investments.supply_limit_reached').replace('{amount}', asset.available_shares) });
            return false;
        }
    }
    return true;
};

window.confirmBuy = function (symbol, type) {
    const amount = parseFloat(document.getElementById('buyAmount').value);

    if (!amount || amount <= 0) {
        showNotification({
            type: 'warning',
            title: safeL('common.warning'),
            description: safeL('investments.error_invalid_amount')
        });
        return;
    }

    // Client-side supply check
    if (window.validateBuyAmount && !window.validateBuyAmount(amount, symbol, type)) {
        return;
    }

    fetchNUI('banking:server:buyInvestment', { symbol, type, amount }).then(data => {
        if (!data) {
            showNotification({ type: 'error', title: safeL('common.error'), description: safeL('common.server_not_responding') });

            return;
        }

        if (data.success) {
            showSuccessConfetti();
            showNotification({
                type: 'success',
                title: safeL('investments.success_buy_title'),
                description: safeL('investments.success_buy_desc').replace('{amount}', amount).replace('{symbol}', symbol)
            });

            closeTradeModal();
            loadMarketData();
            loadPortfolio();
            if (typeof updateBalances === 'function') updateBalances();
        } else {
            let errorMsg = data.error || 'investments.error_insufficient_funds';
            let title = safeL('common.error');

            // Check for debug info
            if (errorMsg && errorMsg.includes('|')) {
                const parts = errorMsg.split('|');
                // parts[0] is key, parts[1] is balance, parts[2] is cost
                const balance = formatNumber(parseFloat(parts[1]));
                const cost = formatNumber(parseFloat(parts[2]));

                errorMsg = safeL('investments.error_insufficient_funds_debug').replace('{balance}', balance).replace('{cost}', cost);
                title = safeL('common.debug_info');
            } else {
                errorMsg = safeL(errorMsg);
            }

            showNotification({
                type: 'error',
                title: title,
                description: errorMsg
            });
        }
    });
};

window.showSellModal = function (symbol, type, price) {
    // Find holding
    const holding = portfolioData.holdings.find(h => h.symbol === symbol && h.type === type);

    if (!holding) {
        showNotification({ type: 'error', title: safeL('common.error'), description: safeL('investments.error_no_ownership') });
        return;
    }

    const fee = type === 'stock' ? 0.01 : 0.02;
    const feePercent = (fee * 100).toFixed(0);
    const badgeClass = type === 'stock' ? 'stock' : 'crypto';
    const accentColor = '#ef4444'; // Red for sell

    const content = `
        <div class="asset-detail-modal" style="z-index: 10001;">
            <div class="asset-detail-content trade-modal-content" onclick="event.stopPropagation()">
                <button class="modal-close-btn" onclick="closeTradeModal(this)">
                    <i class="fas fa-times"></i>
                </button>
                
                <div class="detail-header">
                    <div class="detail-title">
                        <div class="title-with-badge">
                            <h2>${symbol}</h2>
                            <span class="asset-type-badge ${badgeClass} status-badge" style="border-color: ${accentColor}; color: ${accentColor};">${safeL('investments.sell').toUpperCase()}</span>
                        </div>
                        <p>${safeL('investments.sell_asset')}</p>
                    </div>
                    <div class="detail-price">
                        <div class="detail-price-main">€${formatNumber(price)}</div>
                        <p class="trade-subtitle">${safeL('investments.sell_price')}</p>
                    </div>
                </div>
                
                <div class="trade-grid">
                    <div class="trade-visualization">
                        <div class="vis-circle-container">
                             <svg class="vis-circle" viewBox="0 0 100 100">
                                <circle cx="50" cy="50" r="45" stroke="#333" stroke-width="6" fill="none" />
                                <circle id="vis-progress-sell" cx="50" cy="50" r="45" stroke="${accentColor}" stroke-width="6" fill="none" stroke-dasharray="283" stroke-dashoffset="283" transform="rotate(-90 50 50)" />
                             </svg>
                             <div class="vis-icon">
                                <i class="fas fa-arrow-down" style="color: ${accentColor}"></i>
                             </div>
                        </div>
                        <p class="vis-text" id="vis-text-sell">${safeL('investments.enter_amount')}</p>
                        <p class="trade-owned" style="margin-top: 8px; font-size: 12px; opacity: 0.7;">
                            ${safeL('investments.owned')}: ${formatNumber(holding.quantity)}
                        </p>
                    </div>
                    
                    <div class="trade-form">
                        <div class="input-group-premium">
                            <label>${safeL('investments.amount')}</label>
                            <div class="input-wrapper">
                                <input type="number" id="sellAmount" class="premium-input" min="1" max="${holding.quantity}" step="1" placeholder="0" oninput="updateSellPreview(${price}, ${fee}, ${holding.quantity})">
                                <span class="input-suffix">${safeL('investments.shares')}</span>
                                <button class="max-btn-premium" onclick="setMaxSell(${holding.quantity}, ${price}, ${fee})">${safeL('investments.max')}</button>
                            </div>
                        </div>
                        
                        <div class="trade-calculations">
                            <div class="calc-row">
                                <span>${safeL('investments.subtotal')}</span>
                                <span id="sellSubtotal" class="calc-value">€0.00</span>
                            </div>
                            <div class="calc-row">
                                <span>${safeL('investments.fees')} (${feePercent}%)</span>
                                <span id="sellFee" class="calc-value">€0.00</span>
                            </div>
                            <div class="calc-divider"></div>
                            <div class="calc-row total">
                                <span>${safeL('investments.payout')}</span>
                                <span id="sellTotal" class="calc-value total" style="color: ${accentColor}">€0.00</span>
                            </div>
                        </div>
                        
                        <button class="detail-btn sell-btn" style="width: 100%; margin-top: 20px;" onclick="confirmSell('${symbol}', '${type}', this)">
                            <i class="fas fa-check"></i>
                            <span>${safeL('investments.confirm_sell')}</span>
                            <div class="btn-glow"></div>
                        </button>
                    </div>
                </div>
            </div>
        </div>
    `;

    document.body.insertAdjacentHTML('beforeend', content);

    setTimeout(() => {
        document.getElementById('sellAmount').focus();
    }, 100);
};

window.setMaxSell = function (quantity, price, fee) {
    const input = document.getElementById('sellAmount');
    input.value = quantity;
    updateSellPreview(price, fee, quantity);
};

window.updateSellPreview = function (price, feeRate, maxQty) {
    const input = document.getElementById('sellAmount');
    let amount = parseFloat(input.value) || 0;

    if (amount > maxQty) {
        amount = maxQty;
        input.value = amount;
    }

    const subtotal = amount * price;
    const fee = subtotal * feeRate;
    const total = subtotal - fee;

    document.getElementById('sellSubtotal').textContent = `€${formatNumber(subtotal)}`;
    document.getElementById('sellFee').textContent = `€${formatNumber(fee)}`;
    document.getElementById('sellTotal').textContent = `€${formatNumber(total)}`;

    // Update visualization
    const progress = Math.min(amount, maxQty) / maxQty;
    const offset = 283 - (283 * progress);
    const circle = document.getElementById('vis-progress-sell');
    if (circle) circle.style.strokeDashoffset = offset;

    const textBase = document.getElementById('vis-text-sell');
    if (textBase) textBase.textContent = amount > 0 ? `${amount} ${safeL('investments.units')}` : safeL('investments.enter_amount');
};

window.confirmSell = function (symbol, type, btn) {
    const amount = parseFloat(document.getElementById('sellAmount').value);

    if (!amount || amount <= 0) {
        showNotification({ type: 'error', title: safeL('common.error'), description: safeL('investments.error_invalid_amount') });
        return;
    }

    // Visual Loading State
    const originalText = btn.innerHTML;
    btn.innerHTML = `<i class="fas fa-spinner fa-spin"></i><span>${safeL('investments.processing')}</span>`;
    btn.disabled = true;

    fetchNUI('banking:server:sellInvestment', { symbol, type, amount }).then(data => {
        if (data && data.success) {
            btn.innerHTML = `<i class="fas fa-check-circle"></i><span>${safeL('investments.sold')}</span>`;

            showSuccessConfetti();

            showNotification({
                type: 'success',
                title: safeL('investments.success_sell_title'),
                description: safeL('investments.success_sell_desc').replace('{amount}', amount).replace('{symbol}', symbol)
            });

            setTimeout(() => {
                closeTradeModal(btn);
                loadMarketData();
                loadInvestments();
                loadPortfolio();
                loadTransactions();
                updateBalances();
            }, 100);
        } else {
            btn.innerHTML = `<i class="fas fa-times"></i><span>${safeL('common.error')}</span>`;

            showNotification({
                type: 'error',
                title: safeL('investments.error_sell'), // Or generic error
                description: data.error || safeL('investments.error_sell')
            });

            setTimeout(() => {
                btn.innerHTML = originalText;
                btn.disabled = false;
            }, 2000);
        }
    });
};

// ============================================================================
// REFRESH
// ============================================================================

window.refreshMarketData = function () {
    const btn = document.querySelector('.refresh-btn i');
    if (btn) {
        btn.classList.add('fa-spin');
    }

    loadMarketData();
    loadPortfolio();

    setTimeout(() => {
        if (btn) {
            btn.classList.remove('fa-spin');
        }
    }, 1000);
};

// ============================================================================
// UTILITY
// ============================================================================

function formatNumber(num) {
    if (num === undefined || num === null) return '0.00';
    return parseFloat(num).toLocaleString('de-DE', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
}

// ============================================================================
// ASSET DETAIL MODAL WITH DYNAMIC CHARTS
// ============================================================================

let currentDetailInterval = null;
let currentDetailAsset = null;

window.showAssetDetail = function (symbol, type) {


    // Find asset data
    const assetList = type === 'stock' ? marketData.stocks : marketData.crypto;
    const asset = assetList.find(a => a.symbol === symbol);
    currentDetailAsset = asset;

    if (!asset) {
        console.error('[Investments] Asset not found:', symbol);
        return;
    }

    const changePercent = parseFloat(asset.change_percent) || 0;
    const isPositive = changePercent >= 0;
    const changeColor = isPositive ? '#10b981' : '#ef4444';
    const changeIcon = isPositive ? 'fa-arrow-up' : 'fa-arrow-down';

    const modalHTML = `
        <div class="asset-detail-modal" onclick="closeAssetDetail(event)">
            <div class="asset-detail-content" onclick="event.stopPropagation()">
                <button class="modal-close-btn" onclick="closeAssetDetail()">
                    <i class="fas fa-times"></i>
                </button>
                
                <div class="detail-header">
                    <div class="detail-title">
                        <div class="title-with-badge">
                            <h2>${asset.symbol}</h2>
                            <span class="asset-type-badge ${type}">${type === 'stock' ? safeL('investments.stock').toUpperCase() : safeL('investments.crypto').toUpperCase()}</span>
                        </div>
                        <p>${asset.name}</p>
                    </div>
                    <div class="detail-price">
                        <div class="detail-price-main" id="modalPrice">€${formatNumber(asset.price)}</div>
                        <div class="detail-price-change" id="modalChange" style="color: ${changeColor};">
                            <i class="fas ${changeIcon}"></i>
                            ${Math.abs(changePercent).toFixed(2)}%
                            <span class="change-label">24H</span>
                        </div>
                    </div>
                </div>
                
                <div class="timeframe-selector">
                    <button class="timeframe-btn" data-timeframe="1h" onclick="updateChartForTimeframe('1h')">1H</button>
                    <button class="timeframe-btn active" data-timeframe="24h" onclick="updateChartForTimeframe('24h')">24H</button>
                    <button class="timeframe-btn" data-timeframe="7d" onclick="updateChartForTimeframe('7d')">7D</button>
                    <button class="timeframe-btn" data-timeframe="30d" onclick="updateChartForTimeframe('30d')">30D</button>
                </div>
                
                <div class="detail-chart-container">
                    <div class="chart-overlay">
                        <div class="chart-high-marker">
                            <span class="marker-label">${safeL('investments.high')}</span>
                            <span class="marker-value" id="chartHigh">€${formatNumber(asset.price * 1.05)}</span>
                        </div>
                        <div class="chart-low-marker">
                            <span class="marker-label">${safeL('investments.low')}</span>
                            <span class="marker-value" id="chartLow">€${formatNumber(asset.price * 0.95)}</span>
                        </div>
                    </div>
                    <div style="position: relative; height: 350px; width: 100%;">
                        <canvas id="detailChart"></canvas>
                    </div>
                    <div class="volume-bars" id="volumeBars"></div>
                </div>
                
                <div class="detail-stats">
                    <div class="stat-item premium">
                        <i class="fas fa-arrow-trend-up stat-icon"></i>
                        <span class="stat-label">${safeL('investments.high_24h')}</span>
                        <span class="stat-value">€${formatNumber(asset.price * 1.05)}</span>
                        <span class="stat-change positive">+5.0%</span>
                    </div>
                    <div class="stat-item premium">
                        <i class="fas fa-arrow-trend-down stat-icon"></i>
                        <span class="stat-label">${safeL('investments.low_24h')}</span>
                        <span class="stat-value">€${formatNumber(asset.price * 0.95)}</span>
                        <span class="stat-change negative">-5.0%</span>
                    </div>
                    <div class="stat-item premium">
                        <i class="fas fa-chart-bar stat-icon"></i>
                        <span class="stat-label">${safeL('investments.volume')}</span>
                        <span class="stat-value">€${formatNumber(Math.random() * 1000000)}</span>
                        <span class="stat-change positive">+12.3%</span>
                    </div>
                    <div class="stat-item premium">
                        <i class="fas fa-coins stat-icon"></i>
                        <span class="stat-label">${safeL('investments.market_cap')}</span>
                        <span class="stat-value">€${formatNumber(asset.price * Math.random() * 10000000)}</span>
                        <span class="stat-change positive">+8.7%</span>
                    </div>
                </div>
                
                <div class="performance-metrics">
                    <h3><i class="fas fa-chart-line"></i> ${safeL('investments.performance')}</h3>
                    <div class="metrics-grid">
                        <div class="metric-row">
                            <span class="metric-label">${safeL('investments.timeframe_1h')}</span>
                            <div class="metric-bar">
                                <div class="metric-fill positive" style="width: ${Math.random() * 100}%"></div>
                            </div>
                            <span class="metric-value positive">+${(Math.random() * 5).toFixed(2)}%</span>
                        </div>
                        <div class="metric-row">
                            <span class="metric-label">${safeL('investments.timeframe_24h')}</span>
                            <div class="metric-bar">
                                <div class="metric-fill ${isPositive ? 'positive' : 'negative'}" style="width: ${Math.abs(changePercent) * 10}%"></div>
                            </div>
                            <span class="metric-value ${isPositive ? 'positive' : 'negative'}">${changePercent > 0 ? '+' : ''}${changePercent.toFixed(2)}%</span>
                        </div>
                        <div class="metric-row">
                            <span class="metric-label">${safeL('investments.timeframe_7d')}</span>
                            <div class="metric-bar">
                                <div class="metric-fill positive" style="width: ${Math.random() * 100}%"></div>
                            </div>
                            <span class="metric-value positive">+${(Math.random() * 20).toFixed(2)}%</span>
                        </div>
                        <div class="metric-row">
                            <span class="metric-label">${safeL('investments.timeframe_30d')}</span>
                            <div class="metric-bar">
                                <div class="metric-fill ${Math.random() > 0.5 ? 'positive' : 'negative'}" style="width: ${Math.random() * 100}%"></div>
                            </div>
                            <span class="metric-value ${Math.random() > 0.5 ? 'positive' : 'negative'}">${Math.random() > 0.5 ? '+' : '-'}${(Math.random() * 30).toFixed(2)}%</span>
                        </div>
                    </div>
                </div>
                
                <div class="detail-actions">
                    <button class="detail-btn buy-btn" onclick="closeAssetDetail(event); showBuyModal('${symbol}', '${type}', ${parseFloat(asset.price)})">
                        <i class="fas fa-arrow-up"></i>
                        <span>${safeL('investments.buy')}</span>
                        <div class="btn-glow"></div>
                    </button>
                    ${type === 'crypto' ? `
                    <button class="detail-btn" style="background: linear-gradient(135deg, #3B82F6 0%, #2563EB 100%); color: white; border: 2px solid rgba(59, 130, 246, 0.5);" onclick="closeAssetDetail(event); showTransferModal('${symbol}', '${type}', ${parseFloat(asset.price)})">
                        <i class="fas fa-paper-plane"></i>
                        <span>${safeL('investments.send')}</span>
                        <div class="btn-glow"></div>
                    </button>
                    ` : ''}
                    <button class="detail-btn sell-btn" onclick="closeAssetDetail(event); showSellModal('${symbol}', '${type}', ${parseFloat(asset.price)})">
                        <i class="fas fa-arrow-down"></i>
                        <span>${safeL('investments.sell')}</span>
                        <div class="btn-glow"></div>
                    </button>
                    <button class="detail-btn" style="background: rgba(255, 255, 255, 0.1); border: 1px solid rgba(255, 255, 255, 0.2);" onclick="closeAssetDetail(event); showPriceAlertModal('${symbol}', '${type}', ${parseFloat(asset.price)})">
                        <i class="fas fa-bell"></i>
                        <span style="display: none;">Alert</span>
                    </button>
                </div>
            </div>
        </div>
    `;

    // Add modal to DOM
    const existingModal = document.querySelector('.asset-detail-modal');
    if (existingModal) existingModal.remove();

    document.body.insertAdjacentHTML('beforeend', modalHTML);

    // Initial chart draw
    updateChartForTimeframe('24h');


    const handleAssetDetailESC = (e) => {
        if (e.key === 'Escape') {
            const assetModal = document.querySelector('.asset-detail-modal');
            if (assetModal) {
                e.stopPropagation();
                e.preventDefault();
                closeAssetDetail();
            }
        }
    };


    window.currentAssetDetailESCHandler = handleAssetDetailESC;


    document.addEventListener('keydown', handleAssetDetailESC);
};

window.closeAssetDetail = function (event) {
    if (event) event.stopPropagation();


    if (currentDetailInterval) {
        clearInterval(currentDetailInterval);
        currentDetailInterval = null;
    }
    currentDetailAsset = null;


    if (window.currentAssetDetailESCHandler) {
        document.removeEventListener('keydown', window.currentAssetDetailESCHandler);
        window.currentAssetDetailESCHandler = null;
    }

    const modal = document.querySelector('.asset-detail-modal');
    if (modal) {
        modal.style.opacity = '0';
        setTimeout(() => modal.remove(), 300);
    }
};

// ============================================================================
// PRICE ALERT MODAL
// ============================================================================

window.showPriceAlertModal = function (symbol, type, currentPrice) {
    const accentColor = '#8B5CF6'; // Purple

    const content = `
        <div class="asset-detail-modal" style="z-index: 10001;">
            <div class="asset-detail-content trade-modal-content" style="max-width: 400px;" onclick="event.stopPropagation()">
                <button class="modal-close-btn" onclick="closeTradeModal(this)">
                    <i class="fas fa-times"></i>
                </button>
                
                <div class="detail-header" style="margin-bottom: 20px;">
                    <div class="detail-title">
                        <div class="title-with-badge">
                            <h2>${symbol}</h2>
                            <span class="asset-type-badge status-badge" style="border-color: ${accentColor}; color: ${accentColor};">ALERT</span>
                        </div>
                        <p>${safeL('investments.alert_title')}</p>
                    </div>
                </div>
                
                <div class="trade-form">
                    <div class="input-group-premium">
                        <label>${safeL('investments.target_price')} (€)</label>
                        <div class="input-wrapper">
                            <input type="number" id="alertTargetPrice" class="premium-input" placeholder="0.00" value="${currentPrice}" style="color: ${accentColor}">
                            <span class="input-suffix">€</span>
                        </div>
                    </div>
                    
                    <div style="display: flex; gap: 10px; margin-top: 15px;">
                        <button class="detail-btn" id="btnAlertAbove" onclick="selectAlertType('above')" style="flex: 1; opacity: 0.5;">
                            <i class="fas fa-arrow-up"></i> ${safeL('investments.alert_above')}
                        </button>
                        <button class="detail-btn" id="btnAlertBelow" onclick="selectAlertType('below')" style="flex: 1; opacity: 0.5;">
                            <i class="fas fa-arrow-down"></i> ${safeL('investments.alert_below')}
                        </button>
                    </div>
                    
                    <button class="detail-btn" style="width: 100%; margin-top: 20px; background: linear-gradient(135deg, #8B5CF6 0%, #6C5DD3 100%); border: none;" onclick="confirmPriceAlert('${symbol}')">
                        <i class="fas fa-bell"></i>
                        <span>${safeL('investments.save_alert')}</span>
                        <div class="btn-glow"></div>
                    </button>
                </div>
            </div>
        </div>
    `;

    document.body.insertAdjacentHTML('beforeend', content);


    const input = document.getElementById('alertTargetPrice');
    input.addEventListener('input', () => {
        const val = parseFloat(input.value);
        if (val > currentPrice) selectAlertType('above');
        else selectAlertType('below');
    });
};

let selectedAlertType = 'above';

window.selectAlertType = function (type) {
    selectedAlertType = type;
    document.getElementById('btnAlertAbove').style.opacity = type === 'above' ? '1' : '0.5';
    document.getElementById('btnAlertBelow').style.opacity = type === 'below' ? '1' : '0.5';

    document.getElementById('btnAlertAbove').style.borderColor = type === 'above' ? '#8B5CF6' : 'rgba(255,255,255,0.1)';
    document.getElementById('btnAlertBelow').style.borderColor = type === 'below' ? '#8B5CF6' : 'rgba(255,255,255,0.1)';
};

window.confirmPriceAlert = function (symbol) {
    const targetPrice = document.getElementById('alertTargetPrice').value;

    if (!targetPrice || targetPrice <= 0) {
        showNotification({ type: 'error', title: safeL('common.error'), description: safeL('common.error_invalid_input') });
        return;
    }

    fetchNUI('banking:server:addPriceAlert', {
        symbol: symbol,
        targetPrice: targetPrice,
        type: selectedAlertType
    }).then(result => {
        if (result.success) {
            showNotification({ type: 'success', title: safeL('common.success'), description: safeL('investments.success_alert') });
            const modal = document.querySelector('.asset-detail-modal');
            if (modal) modal.remove();
        } else {
            showNotification({ type: 'error', title: safeL('common.error'), description: safeL('investments.error_alert') });
        }
    });
};

window.updateChartForTimeframe = function (timeframe) {
    if (!currentDetailAsset) return;


    document.querySelectorAll('.timeframe-btn').forEach(btn => btn.classList.remove('active'));
    const activeBtn = document.querySelector(`.timeframe-btn[data-timeframe="${timeframe}"]`);
    if (activeBtn) activeBtn.classList.add('active');

    const changePercent = parseFloat(currentDetailAsset.change_percent) || 0;


    let priceHistory = [];

    if (timeframe === '24h' && currentDetailAsset.priceHistory && currentDetailAsset.priceHistory.length > 0) {

        priceHistory = [...currentDetailAsset.priceHistory];


        if (priceHistory.length < 24) {
            const missing = 24 - priceHistory.length;
            const filler = generateDetailedPriceHistory(priceHistory[0].price, 0, '24h').slice(0, missing);
            priceHistory = [...filler, ...priceHistory];
        }
    } else {

        priceHistory = generateDetailedPriceHistory(currentDetailAsset.price, changePercent, timeframe);
    }


    const startPrice = priceHistory[0].price;
    const endPrice = priceHistory[priceHistory.length - 1].price;
    const isSuccess = endPrice >= startPrice;
    const color = isSuccess ? '#10b981' : '#ef4444';

    drawDetailChart(priceHistory, color);
    drawVolumeBars(24, color);

    // Update High/Low markers
    const prices = priceHistory.map(p => p.price);
    const maxVal = Math.max(...prices);
    const minVal = Math.min(...prices);

    const highEl = document.getElementById('chartHigh');
    const lowEl = document.getElementById('chartLow');

    if (highEl) highEl.textContent = '€' + formatNumber(maxVal);
    if (lowEl) lowEl.textContent = '€' + formatNumber(minVal);

    // Update main price display to match latest chart point
    const priceEl = document.getElementById('modalPrice');
    if (priceEl) priceEl.textContent = '€' + formatNumber(endPrice);

    // Update percentage display
    const percentChange = ((endPrice - startPrice) / startPrice) * 100;
    const changeEl = document.getElementById('modalChange');
    if (changeEl) {
        const icon = percentChange >= 0 ? 'fa-arrow-up' : 'fa-arrow-down';
        changeEl.innerHTML = `
            <i class="fas ${icon}"></i>
            ${Math.abs(percentChange).toFixed(2)}%
            <span class="change-label">${timeframe.toUpperCase()}</span>
        `;
        changeEl.style.color = color;
    }
};

function generateDetailedPriceHistory(currentPrice, changePercent, timeframe) {
    const history = [];
    let points = 24;
    let volatility = 0.02;
    let trendFactor = 1;

    // Adjust parameters based on timeframe
    switch (timeframe) {
        case '1h':
            points = 60; // Minutes
            volatility = 0.005; // Lower volatility
            trendFactor = 0.2; // Smaller trend
            break;
        case '24h':
            points = 24; // Hours
            volatility = 0.02;
            trendFactor = 1;
            break;
        case '7d':
            points = 28; // 6-hour intervals
            volatility = 0.05;
            trendFactor = 2;
            break;
        case '30d':
            points = 30; // Daily
            volatility = 0.1;
            trendFactor = 4;
            break;
    }



    let simulatedPrice = currentPrice / (1 + (changePercent / 100 * trendFactor));

    if (timeframe === '1h') simulatedPrice = currentPrice * 0.998; // Start slightly off for 1h

    for (let i = 0; i < points; i++) {
        const progress = i / (points - 1);

        // Random walk
        const randomMove = (Math.random() - 0.5) * volatility;
        const trendMove = (changePercent / 100 * trendFactor) / points;

        simulatedPrice = simulatedPrice * (1 + randomMove + trendMove);


        if (i > points - 5) {
            const correction = (currentPrice - simulatedPrice) * 0.2;
            simulatedPrice += correction;
        }

        history.push({
            time: i,
            price: simulatedPrice
        });
    }

    return history;
}

// ============================================================================
// NEWS TICKER
// ============================================================================

window.addEventListener('message', function (event) {
    if (event.data.action === 'updateNews') {
        const news = event.data.data;
        const ticker = document.getElementById('newsTicker');
        const scroller = document.getElementById('newsScroller');

        if (!ticker || !scroller) return;

        if (!news) {
            ticker.style.opacity = '0';
            setTimeout(() => ticker.style.display = 'none', 500);
            return;
        }

        ticker.style.display = 'flex';
        // Force reflow
        void ticker.offsetWidth;
        ticker.style.opacity = '1';

        const isCrash = news.type === 'crash';

        // Style based on type
        if (isCrash) {
            ticker.style.background = 'linear-gradient(90deg, rgba(239,68,68,0.2) 0%, rgba(239,68,68,0.5) 50%, rgba(239,68,68,0.2) 100%)';
            ticker.style.borderTop = '1px solid rgba(239,68,68,0.6)';
            // Repeat headline for continuous scroll
            const repeatedHeadline = `🚨 ${news.headline} 🚨`;
            scroller.innerHTML = `<span style="color: #EF4444; font-weight: 800; text-shadow: 0 0 10px rgba(239,68,68,0.5);">${repeatedHeadline} &nbsp;&nbsp;&nbsp; ${repeatedHeadline} &nbsp;&nbsp;&nbsp; ${repeatedHeadline}</span>`;

            // Add shake effect
            ticker.classList.add('shake-constant');
        } else {
            ticker.style.background = 'linear-gradient(90deg, rgba(16,185,129,0.1) 0%, rgba(16,185,129,0.2) 50%, rgba(16,185,129,0.1) 100%)';
            ticker.style.borderTop = '1px solid rgba(16,185,129,0.3)';
            // Repeat headline for continuous scroll
            scroller.innerHTML = `<span style="color: #fff;">${news.headline} &nbsp;&nbsp;&nbsp; ${news.headline} &nbsp;&nbsp;&nbsp; ${news.headline}</span>`;
            ticker.classList.remove('shake-constant');
        }
    }
});

// ============================================================================
// GLOBAL MARKET SIMULATION
// ============================================================================

let globalSimulationInterval = null;

function startGlobalSimulation() {
    if (globalSimulationInterval) clearInterval(globalSimulationInterval);

    globalSimulationInterval = setInterval(() => {
        // Run tick for both stocks and crypto
        if (marketData.stocks) simulationTick(marketData.stocks);
        if (marketData.crypto) simulationTick(marketData.crypto);

        // Live update portfolio totals if looking at it
        if (typeof currentTab !== 'undefined' && currentTab === 'portfolio') {
            renderPortfolio();
        }

    }, 3000); // Check for updates every 3 seconds
}

function simulationTick(assets) {
    if (!assets) return;

    // Pick 1-2 random assets to update each tick so it's not chaotic
    const numUpdates = Math.floor(Math.random() * 2) + 1;

    for (let i = 0; i < numUpdates; i++) {
        const randomIndex = Math.floor(Math.random() * assets.length);
        const asset = assets[randomIndex];
        if (!asset) continue;

        // Calculate small fluctuation
        // Volatility 0.3% max change per tick
        const tickPercent = (Math.random() - 0.5) * 0.003;
        const change = asset.price * tickPercent;

        asset.price += change;
        if (asset.price < 0.1) asset.price = 0.1;

        // Update percent change slightly too to match

        if (typeof asset.change_percent === 'undefined') asset.change_percent = 0;
        asset.change_percent += (tickPercent * 100);

        // Update History
        if (!asset.priceHistory) asset.priceHistory = [];
        asset.priceHistory.push({ price: asset.price });
        if (asset.priceHistory.length > 24) asset.priceHistory.shift();

        // Update cache
        priceHistoryCache[asset.symbol] = asset.priceHistory;

        // Update visual in MAIN GRID

        // Update visual in MAIN GRID
        const gridCard = document.querySelector(`.asset-card[data-symbol="${asset.symbol}"]`);
        if (gridCard) {
            updateAssetCardDOM(gridCard, asset);

            // Redraw mini chart with new history
            drawMiniChart(asset.symbol, asset.priceHistory);

            // Flash effect
            const mainPriceEl = gridCard.querySelector('.price-main');
            if (mainPriceEl) {
                const color = change >= 0 ? '#10b981' : '#ef4444';
                mainPriceEl.style.webkitTextFillColor = color;
                mainPriceEl.style.backgroundImage = 'none';
                setTimeout(() => {
                    if (mainPriceEl) {
                        mainPriceEl.style.webkitTextFillColor = 'transparent';
                        mainPriceEl.style.backgroundImage = '';
                    }
                }, 400);
            }
        }

        // Update detail modal if open for THIS asset
        if (currentDetailAsset && currentDetailAsset.symbol === asset.symbol) {
            const priceEl = document.getElementById('modalPrice');
            const changeEl = document.getElementById('modalChange');

            if (priceEl) {
                priceEl.textContent = '€' + formatNumber(asset.price);
                const color = change >= 0 ? '#10b981' : '#ef4444';
                priceEl.style.color = color;
                setTimeout(() => { if (priceEl) priceEl.style.color = '#fff'; }, 300);
            }

            if (changeEl) {
                // Update percentage text
                const icon = asset.change_percent >= 0 ? 'fa-arrow-up' : 'fa-arrow-down';
                const color = asset.change_percent >= 0 ? '#10b981' : '#ef4444';
                changeEl.style.color = color;
                changeEl.innerHTML = `
                    <i class="fas ${icon}"></i>
                    ${Math.abs(asset.change_percent).toFixed(2)}%
                    <span class="change-label">${safeL('investments.change_24h_label')}</span>
                 `;
            }
        }
    }
}

function drawDetailChart(priceHistory, color) {
    const canvas = document.getElementById('detailChart');
    if (!canvas) return;

    // Destroy existing chart if it exists
    if (chartInstances['detail-chart']) {
        chartInstances['detail-chart'].destroy();
        delete chartInstances['detail-chart'];
    }

    const ctx = canvas.getContext('2d');

    if (!priceHistory || priceHistory.length === 0) return;

    // Prepare data
    const labels = priceHistory.map((_, i) => i);
    const data = priceHistory.map(p => p.price);
    const minPrice = Math.min(...data);
    const maxPrice = Math.max(...data);

    // Create new Chart
    chartInstances['detail-chart'] = new Chart(ctx, {
        type: 'line',
        data: {
            labels: labels,
            datasets: [{
                label: 'Price',
                data: data,
                borderColor: color,
                backgroundColor: (context) => {
                    const ctx = context.chart.ctx;
                    const gradient = ctx.createLinearGradient(0, 0, 0, ctx.canvas.height);
                    gradient.addColorStop(0, color + '40'); // 25% opacity
                    gradient.addColorStop(1, color + '00'); // 0% opacity
                    return gradient;
                },
                borderWidth: 3,
                pointRadius: 0,
                pointHoverRadius: 6,
                pointHoverBackgroundColor: color,
                pointHoverBorderColor: '#fff',
                pointHoverBorderWidth: 2,
                fill: true,
                tension: 0.4
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            animation: {
                duration: 800,
                easing: 'easeOutQuart'
            },
            plugins: {
                legend: { display: false },
                tooltip: {
                    enabled: true,
                    mode: 'index',
                    intersect: false,
                    backgroundColor: 'rgba(26, 26, 32, 0.95)',
                    titleColor: 'rgba(255,255,255,0.5)',
                    bodyColor: '#fff',
                    borderColor: 'rgba(108, 93, 211, 0.3)',
                    borderWidth: 1,
                    padding: 12,
                    cornerRadius: 8,
                    displayColors: false,
                    callbacks: {
                        title: () => 'PRICE',
                        label: (context) => '€ ' + formatNumber(context.raw)
                    }
                }
            },
            scales: {
                x: {
                    display: false, // Hide X axis labels for cleaner look
                    grid: { display: false }
                },
                y: {
                    display: true,
                    position: 'right',
                    min: minPrice * 0.999,
                    max: maxPrice * 1.001,
                    grid: {
                        color: 'rgba(255, 255, 255, 0.05)',
                        drawBorder: false
                    },
                    ticks: {
                        color: 'rgba(255, 255, 255, 0.5)',
                        font: { family: 'Inter', size: 11 },
                        callback: function (value) {
                            return '€' + value.toFixed(2);
                        }
                    }
                }
            },
            interaction: {
                mode: 'nearest',
                axis: 'x',
                intersect: false
            },
            layout: {
                padding: { top: 10, bottom: 10, left: 0, right: 0 }
            }
        }
    });
}

function drawVolumeBars(count, color) {
    const container = document.getElementById('volumeBars');
    if (!container) return;

    container.innerHTML = '';

    for (let i = 0; i < count; i++) {
        const height = Math.random() * 100;
        const bar = document.createElement('div');
        bar.className = 'volume-bar';
        bar.style.height = height + '%';
        bar.style.background = `linear-gradient(to top, ${color}, ${color}80)`;
        bar.style.animationDelay = `${i * 0.05}s`;
        container.appendChild(bar);
    }
}



window.closeTradeModal = function (element) {
    // Try to find modal via element
    let modal = null;
    if (element) {
        modal = element.closest('.asset-detail-modal');
    }

    // Fallback: Remove any trade modal
    if (!modal) {
        const modals = document.querySelectorAll('.asset-detail-modal');
        modals.forEach(m => m.remove());
    } else {
        modal.remove();
    }
};

// ============================================================================
// TRANSFER MODAL
// ============================================================================

window.showTransferModal = function (symbol, type, price) {
    // Find holding
    const holding = portfolioData.holdings.find(h => h.symbol === symbol && h.type === type);

    if (!holding) {
        showNotification({ type: 'error', title: safeL('common.error'), description: safeL('investments.error_no_ownership') });
        return;
    }

    const accentColor = '#3B82F6'; // Blue for transfer

    const content = `
        <div class="asset-detail-modal" style="z-index: 10001;">
            <div class="asset-detail-content trade-modal-content" onclick="event.stopPropagation()">
                <button class="modal-close-btn" onclick="closeTradeModal(this)">
                    <i class="fas fa-times"></i>
                </button>
                
                <div class="detail-header">
                    <div class="detail-title">
                        <div class="title-with-badge">
                            <h2>${symbol}</h2>
                            <span class="asset-type-badge crypto status-badge" style="border-color: ${accentColor}; color: ${accentColor};">${safeL('investments.send_action')}</span>
                        </div>
                        <p>${safeL('investments.crypto_transfer')}</p>
                    </div>
                    <div class="detail-price">
                        <div class="detail-price-main">€${formatNumber(price)}</div>
                        <p class="trade-subtitle">${safeL('investments.current_value_label')}</p>
                    </div>
                </div>
                
                <div class="trade-grid">
                    <div class="trade-visualization">
                        <div class="vis-circle-container">
                             <svg class="vis-circle" viewBox="0 0 100 100">
                                 <circle cx="50" cy="50" r="45" stroke="#333" stroke-width="6" fill="none" />
                                 <circle id="vis-progress-transfer" cx="50" cy="50" r="45" stroke="${accentColor}" stroke-width="6" fill="none" stroke-dasharray="283" stroke-dashoffset="283" transform="rotate(-90 50 50)" />
                              </svg>
                              <div class="vis-icon">
                                 <i class="fas fa-paper-plane" style="color: ${accentColor}"></i>
                              </div>
                         </div>
                         <p class="vis-text" id="vis-text-transfer">${safeL('investments.recipient_and_amount')}</p>
                         <p class="trade-owned" style="margin-top: 8px; font-size: 12px; opacity: 0.7;">
                             ${safeL('common.available')}: ${formatNumber(holding.quantity)}
                         </p>
                    </div>
                    
                    <div class="trade-form">
                        
                        <div class="input-group-premium">
                            <label>${safeL('investments.recipient_id')}</label>
                            <div class="input-wrapper">
                                <input type="number" id="transferTarget" class="premium-input" placeholder="ID" style="color: ${accentColor}">
                                <span class="input-suffix"><i class="fas fa-user"></i></span>
                            </div>
                        </div>

                        <div class="input-group-premium">
                            <label>${safeL('investments.amount')}</label>
                            <div class="input-wrapper">
                                <input type="number" id="transferAmount" class="premium-input" min="0.000001" max="${holding.quantity}" step="any" placeholder="0.000000" oninput="updateTransferPreview(${price}, ${holding.quantity})">
                                <span class="input-suffix">${symbol}</span>
                                <button class="max-btn-premium" onclick="setMaxTransfer(${holding.quantity})">${safeL('investments.max')}</button>
                            </div>
                        </div>
                        
                        <div class="trade-calculations">
                            <div class="calc-row">
                                <span>${safeL('investments.send_value')}</span>
                                <span id="transferValue" class="calc-value">€0.00</span>
                            </div>
                            <div class="calc-divider"></div>
                             <div class="calc-row total">
                                <span>${safeL('investments.recipient_receives')}</span>
                                <span id="transferTotal" class="calc-value total" style="color: ${accentColor}">0.000000 ${symbol}</span>
                            </div>
                        </div>
                        
                        <button class="detail-btn" style="width: 100%; margin-top: 20px; background: linear-gradient(135deg, #3B82F6 0%, #2563EB 100%); border: none;" onclick="confirmTransfer('${symbol}', this)">
                            <i class="fas fa-paper-plane"></i>
                            <span>${safeL('investments.confirm_send')}</span>
                            <div class="btn-glow"></div>
                        </button>
                    </div>
                </div>
            </div>
        </div>
    `;

    document.body.insertAdjacentHTML('beforeend', content);
    setTimeout(() => document.getElementById('transferTarget').focus(), 100);
};

window.updateTransferPreview = function (price, maxQty) {
    const amountInput = document.getElementById('transferAmount');
    let amount = parseFloat(amountInput.value);

    if (isNaN(amount) || amount < 0) amount = 0;
    if (amount > maxQty) {
        amount = maxQty;

    }

    const value = amount * price;

    document.getElementById('transferValue').innerText = '€' + formatNumber(value);
    document.getElementById('transferTotal').innerText = amount.toFixed(6) + ' '; // Symbol appended in HTML

    // Circle progress
    const perimeter = 2 * Math.PI * 45;
    const progress = Math.min(amount / maxQty, 1);
    const offset = perimeter - (progress * perimeter);
    document.getElementById('vis-progress-transfer').style.strokeDashoffset = offset;

    if (amount > 0) {
        document.getElementById('vis-text-transfer').innerText = safeL('investments.sending');
    } else {
        document.getElementById('vis-text-transfer').innerText = safeL('investments.recipient_and_amount');
    }
};

window.setMaxTransfer = function (max) {
    document.getElementById('transferAmount').value = max;
    const event = new Event('input');
    const price = document.querySelector('.detail-price-main').innerText.replace('€', '').replace(',', '');
    document.getElementById('transferAmount').dispatchEvent(event);
};

window.confirmTransfer = function (symbol, btn) {
    const targetId = document.getElementById('transferTarget').value;
    const amount = document.getElementById('transferAmount').value;

    if (!targetId || !amount || amount <= 0) {
        showNotification({ type: 'error', title: safeL('common.error'), description: safeL('common.invalid_amount') });
        return;
    }

    const originalText = btn.innerHTML;
    btn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> <span>' + safeL('investments.sending') + '</span>';
    btn.disabled = true;

    fetchNUI('banking:server:transferCrypto', {
        targetId: targetId,
        symbol: symbol,
        amount: amount
    }).then(result => {
        if (result.success) {
            showNotification({ type: 'success', title: safeL('common.success'), description: safeL('investments.success_transfer_crypto') });
            closeTradeModal(btn);
            loadPortfolio(); // Refresh holdings
        } else {
            showNotification({ type: 'error', title: safeL('common.error'), description: result.error || safeL('investments.error_transfer_failed') });
            btn.innerHTML = originalText;
            btn.disabled = false;
        }
    });
};

// ============================================================================
// MARKET NEWS
// ============================================================================

window.checkMarketNews = function () {
    if (config && config.marketNews) {
        const isEnabled = config.marketNews.Enabled !== undefined ? config.marketNews.Enabled : config.marketNews.enabled;
        if (isEnabled === false) return;
    }

    fetchNUI('banking:server:getNews').then(data => {
        if (data && data.success && data.news) {
            updateNewsTicker(data.news);
        } else {
            // Show default "Stable" message if no news, but keep ticker visible
            const defaultNews = {
                headline: safeL('investments.news_stable_headline'),
                type: "general",
                impactMin: 0
            };
            updateNewsTicker(defaultNews);
        }
    });
};

function updateNewsTicker(news) {
    const ticker = document.getElementById('newsTicker');
    const scroller = document.getElementById('newsScroller');

    if (!news || !ticker || !scroller) return;

    let icon = 'fas fa-globe';
    if (news.type === 'crypto') icon = 'fab fa-bitcoin';
    if (news.type === 'stock') icon = 'fas fa-chart-line';
    if (news.type === 'general') icon = 'fas fa-newspaper';

    // Neutral handling
    let impactColor = '#3b82f6'; // Blue
    let impactIcon = 'fa-minus';
    let impactText = safeL('investments.market_stable').toUpperCase();

    if (news.impactMin > 0) {
        impactColor = '#10b981'; // Green
        impactIcon = 'fa-arrow-up';
        impactText = safeL('investments.market_impact').toUpperCase();
    } else if (news.impactMin < 0) { // Assuming impactMin can be negative or another prop indicates drop
        impactColor = '#ef4444'; // Red
        impactIcon = 'fa-arrow-down';
        impactText = safeL('investments.market_impact').toUpperCase();
    } else {
        // Neutral
        impactText = safeL('investments.market_stable').toUpperCase();
    }

    // Explicit override for the default message I added earlier
    if (news.impactMin === 0) {
        impactColor = '#3b82f6';
        impactIcon = 'fa-minus';
        impactText = safeL('investments.market_stable').toUpperCase();
    }

    const html = `
        <span class="news-item">
            <i class="${icon}" style="color: #6C5DD3; margin-right: 8px;"></i>
            ${news.headline}
            <span style="color: ${impactColor}; margin-left: 10px; font-weight: 800;">
                <i class="fas ${impactIcon}"></i> ${impactText}
            </span>
        </span>
        <span class="news-item" style="opacity: 0.7;">
            ++ ${safeL('investments.breaking_news')} ++ ${news.headline} ++ ${safeL('investments.breaking_news')} ++
        </span>
        <span class="news-item">
            <i class="fas fa-info-circle" style="color: ${impactColor}; margin-right: 8px;"></i>
            ${safeL('investments.prices_reacting')}
        </span>
    `;

    // Repeat content for smooth scrolling loop
    scroller.innerHTML = html + html + html;
    ticker.style.display = 'flex';
}

// Listen for updates
window.addEventListener('message', function (event) {
    if (event.data.action === 'newsUpdate') {
        const news = event.data.data;
        updateNewsTicker(news);

        // Also refresh market data to see new prices
        setTimeout(loadMarketData, 1000);
    } else if (event.data.action === 'marketUpdate') {
        // Sync visual prices with server truth
        loadMarketData();
    }
});

// ============================================================================
// MARKET HISTORY HELPERS
// ============================================================================

function processServerHistory(asset) {
    let realHistory = [];

    // 1. Parse Server History
    if (asset.price_history) {
        try {
            // If it's a string, parse it. If array, use it.
            const parsed = typeof asset.price_history === 'string' ? JSON.parse(asset.price_history) : asset.price_history;
            if (Array.isArray(parsed)) {
                // Convert {t, p} to {price} for UI (UI only needs price right now for simple charts)
                realHistory = parsed.map(entry => ({ price: parseFloat(entry.p) }));
            }
        } catch (e) {
            console.error('Error parsing price history for', asset.symbol, e);
        }
    }

    // 2. Determine needed points (e.g. 24 for 24h view)
    const neededPoints = 24;

    // 3. Backfill if needed
    if (realHistory.length > 0) {
        if (realHistory.length < neededPoints) {
            // We have SOME history, but not enough.
            // Generate simulated history ending at the FIRST real price
            const missingCount = neededPoints - realHistory.length;
            const startPrice = realHistory[0].price;

            // Generate "past" data that leads UP TO startPrice
            const filler = generateBackfillHistory(startPrice, missingCount);

            asset.priceHistory = [...filler, ...realHistory];
        } else {
            // We have enough history
            // Take the last 24 points
            asset.priceHistory = realHistory.slice(realHistory.length - neededPoints);
        }
    } else {
        // No real history at all? (New asset or DB empty) -> Full Simulation
        asset.priceHistory = generateFakePriceHistory(neededPoints, asset.price);
    }
}

function generateBackfillHistory(targetEndPrice, points) {
    const history = [];
    let current = targetEndPrice;

    // Generate backwards
    for (let i = 0; i < points; i++) {
        // Inverse volatility
        const change = (Math.random() - 0.5) * 0.05;
        current = current / (1 + change); // Divide to go "back" in time
        history.unshift({ price: current });
    }
    return history;
}
