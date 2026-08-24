// Tab Switching Logic
document.querySelectorAll('.tab-btn').forEach(btn => {
    btn.addEventListener('click', () => {
        // Remove active class from all buttons and panes
        document.querySelectorAll('.tab-btn').forEach(b => b.classList.remove('active'));
        document.querySelectorAll('.tab-pane').forEach(p => p.classList.remove('active'));
        
        // Add active class to clicked button and target pane
        btn.classList.add('active');
        const targetId = btn.getAttribute('data-target');
        document.getElementById(targetId).classList.add('active');
    });
});

// Close Tablet
document.getElementById('closeBtn').addEventListener('click', () => {
    document.getElementById('app').style.display = 'none';
    fetch(`https://${GetParentResourceName()}/closeTablet`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({})
    });
});

// Submit Bill
document.getElementById('submitBillBtn').addEventListener('click', () => {
    const target = document.getElementById('billTarget').value;
    const amount = document.getElementById('billAmount').value;
    const reason = document.getElementById('billReason').value;
    
    if (!target || !amount || !reason) {
        return; // We could add a nice notification here
    }
    
    // Close tablet after sending bill
    document.getElementById('app').style.display = 'none';
    
    fetch(`https://${GetParentResourceName()}/sendBill`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({
            target: parseInt(target),
            amount: parseInt(amount),
            reason: reason
        })
    });
    
    // Reset form
    document.getElementById('billTarget').value = '';
    document.getElementById('billAmount').value = '';
    document.getElementById('billReason').value = '';
});

// NUI Message Listener
window.addEventListener('message', (event) => {
    const data = event.data;
    
    if (data.action === 'openTablet') {
        document.getElementById('app').style.display = 'flex';
        document.getElementById('vehiclePlate').innerText = data.plate || 'Unbekannt';
        
        // Populate Parts
        const partsList = document.getElementById('partsList');
        partsList.innerHTML = ''; // Clear old parts
        
        const parts = data.parts || [];
        
        parts.forEach((part, index) => {
            // Determine colors
            let statusClass = 'status-good';
            let bgClass = 'status-good-bg';
            
            if (part.percentage < 40) {
                statusClass = 'status-bad';
                bgClass = 'status-bad-bg';
            } else if (part.percentage < 70) {
                statusClass = 'status-ok';
                bgClass = 'status-ok-bg';
            }
            
            const cardHtml = `
                <div class="part-card">
                    <div class="part-header">
                        <span class="part-name"><i class="${part.icon || 'fas fa-cogs'}"></i> ${part.label}</span>
                        <span class="part-value status-unknown" id="val-${index}">???</span>
                    </div>
                    <div class="progress-bg">
                        <div class="progress-bar status-unknown-bg" id="bar-${index}" style="width: 100%"></div>
                    </div>
                    <button class="diagnose-btn" id="btn-${index}" data-index="${index}" data-perc="${part.percentage}" data-status="${statusClass}" data-bg="${bgClass}">
                        <i class="fas fa-search"></i> Prüfen
                    </button>
                </div>
            `;
            
            partsList.insertAdjacentHTML('beforeend', cardHtml);
        });
        
        // Add click listeners to diagnose buttons
        document.querySelectorAll('.diagnose-btn').forEach(btn => {
            btn.addEventListener('click', (e) => {
                const targetBtn = e.currentTarget;
                const index = targetBtn.getAttribute('data-index');
                const perc = targetBtn.getAttribute('data-perc');
                const statusClass = targetBtn.getAttribute('data-status');
                const bgClass = targetBtn.getAttribute('data-bg');
                
                // Set loading state
                targetBtn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Prüfe...';
                targetBtn.disabled = true;
                targetBtn.style.opacity = '0.7';
                
                // Simulate diagnostics delay (1.5 seconds)
                setTimeout(() => {
                    // Update UI
                    const valEl = document.getElementById(`val-${index}`);
                    const barEl = document.getElementById(`bar-${index}`);
                    
                    valEl.innerText = `${perc}%`;
                    valEl.className = `part-value ${statusClass}`;
                    
                    barEl.style.width = '0%'; // Reset to 0 for animation
                    barEl.className = `progress-bar ${bgClass}`;
                    
                    // Trigger reflow for animation
                    void barEl.offsetWidth;
                    
                    barEl.style.width = `${perc}%`;
                    
                    // Change button to success
                    targetBtn.innerHTML = '<i class="fas fa-check"></i> Geprüft';
                    targetBtn.style.background = 'rgba(16, 185, 129, 0.2)';
                    targetBtn.style.color = '#10b981';
                    targetBtn.style.borderColor = 'rgba(16, 185, 129, 0.5)';
                }, 1500);
            });
        });
        
        // Populate Shop
        if (data.shopItems) {
            const shopList = document.getElementById('shopList');
            shopList.innerHTML = '';
            
            document.getElementById('societyBalance').innerText = data.societyBalance || 0;
            
            data.shopItems.forEach(item => {
                const itemHtml = `
                    <div class="shop-item">
                        <div class="shop-item-name">
                            <i class="${item.icon || 'fas fa-box'}"></i> ${item.label}
                        </div>
                        <div class="shop-item-bottom">
                            <span class="shop-item-price">$${item.price}</span>
                            <button class="buy-btn" data-item="${item.name}" data-price="${item.price}">
                                Kaufen
                            </button>
                        </div>
                    </div>
                `;
                shopList.insertAdjacentHTML('beforeend', itemHtml);
            });
            
            // Add listeners to buy buttons
            document.querySelectorAll('.buy-btn').forEach(btn => {
                btn.addEventListener('click', (e) => {
                    const itemName = e.target.getAttribute('data-item');
                    const itemPrice = e.target.getAttribute('data-price');
                    
                    fetch(`https://${GetParentResourceName()}/buyPart`, {
                        method: 'POST',
                        headers: {
                            'Content-Type': 'application/json; charset=UTF-8',
                        },
                        body: JSON.stringify({
                            item: itemName,
                            price: parseInt(itemPrice)
                        })
                    });
                });
            });
        }
        // Populate History
        const historyList = document.getElementById('historyList');
        document.getElementById('historyPlate').innerText = data.plate || 'Unbekannt';
        
        if (data.history && data.history.length > 0) {
            historyList.innerHTML = '';
            
            data.history.forEach(entry => {
                // Convert part name to readable label
                const partLabels = {
                    engine: 'Motor',
                    body: 'Karosserie',
                    radiator: 'Kühler',
                    axle: 'Antriebswelle',
                    brakes: 'Bremsen',
                    clutch: 'Kupplung',
                    fuel: 'Kraftstofftank',
                    oil: 'Motoröl'
                };
                
                const partName = partLabels[entry.part_repaired] || entry.part_repaired;
                const dateObj = new Date(entry.date);
                const dateStr = dateObj.toLocaleDateString('de-DE') + ' ' + dateObj.toLocaleTimeString('de-DE', {hour: '2-digit', minute:'2-digit'});
                
                const historyHtml = `
                    <div class="history-item">
                        <div class="history-info">
                            <span class="history-part">Reparatur: ${partName}</span>
                            <span class="history-mechanic"><i class="fas fa-wrench"></i> ${entry.mechanic_name}</span>
                        </div>
                        <div class="history-date">
                            <i class="far fa-clock"></i> ${dateStr}
                        </div>
                    </div>
                `;
                historyList.insertAdjacentHTML('beforeend', historyHtml);
            });
        } else {
            historyList.innerHTML = '<div class="no-history">Noch keine Reparaturen für dieses Fahrzeug vermerkt.</div>';
        }

        // Reset to first tab
        document.querySelector('.tab-btn[data-target="diagnostics"]').click();
    }
});

// Allow Escape key to close
document.onkeyup = function (data) {
    if (data.key === "Escape") {
        document.getElementById('closeBtn').click();
    }
};
