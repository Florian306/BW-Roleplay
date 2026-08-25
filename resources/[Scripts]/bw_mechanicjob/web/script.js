// Tab Switching Logic
window.diagnosedParts = {};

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
});

// TÜV Subtabs Logic
document.querySelectorAll('.tuev-subtab').forEach(btn => {
    btn.addEventListener('click', (e) => {
        // Remove active from all subtabs
        document.querySelectorAll('.tuev-subtab').forEach(b => b.classList.remove('active'));
        document.querySelectorAll('.tuev-subpane').forEach(p => p.classList.remove('active'));
        document.querySelectorAll('.tuev-subpane').forEach(p => p.style.display = 'none');
        
        // Add active to clicked
        const target = e.currentTarget.getAttribute('data-target');
        e.currentTarget.classList.add('active');
        document.getElementById(target).classList.add('active');
        document.getElementById(target).style.display = 'block';
    });
});

// Handle Signature
document.getElementById('signBtn').addEventListener('click', () => {
    window.hasSigned = true;
    document.getElementById('signBtn').style.display = 'none';
    document.getElementById('signatureText').style.display = 'block';
});

// NUI Message Listener
window.addEventListener('message', (event) => {
    const data = event.data;
    
    if (data.action === 'openTablet') {
        // Reset Signature
        window.hasSigned = false;
        window.currentMechanicName = data.mechanicName || 'Prüfer';
        document.getElementById('signBtn').style.display = 'inline-block';
        document.getElementById('signatureText').style.display = 'none';
        document.getElementById('signatureText').innerText = window.currentMechanicName;

        // Reset UI
        document.getElementById('app').style.display = 'flex';
        document.getElementById('vehiclePlate').innerText = data.plate || 'Unbekannt';
        window.diagnosedParts = {}; // Reset diagnosed parts on open
        
        // Populate Parts
        const partsList = document.getElementById('partsList');
        partsList.innerHTML = ''; // Clear old parts
        
        const parts = data.parts || [];
        
        const categories = {
            powertrain: { label: 'Motor & Antrieb', icon: 'fas fa-cogs', parts: [] },
            chassis: { label: 'Fahrwerk & Bremsen', icon: 'fas fa-car-side', parts: [] },
            electronics: { label: 'Elektronik', icon: 'fas fa-bolt', parts: [] },
            fluids: { label: 'Flüssigkeiten', icon: 'fas fa-tint', parts: [] },
            body: { label: 'Karosserie', icon: 'fas fa-car-crash', parts: [] },
            other: { label: 'Sonstiges', icon: 'fas fa-wrench', parts: [] }
        };

        const partCategoryMap = {
            engine: 'powertrain', radiator: 'powertrain', exhaust: 'powertrain', turbo: 'powertrain', fuelpump: 'powertrain',
            fuel: 'powertrain', waterpump: 'powertrain', sparkplugs: 'powertrain', drivebelt: 'powertrain', airfilter: 'powertrain',
            brakes: 'chassis', suspension: 'chassis', steering: 'chassis', axle: 'chassis', transmission: 'chassis', clutch: 'chassis',
            oil: 'fluids',
            electronics: 'electronics', battery: 'electronics', alternator: 'electronics',
            body: 'body'
        };
        
        parts.forEach((part, index) => {
            let catKey = partCategoryMap[part.name] || 'other';
            categories[catKey].parts.push({part, index});
        });
        
        let html = '';
        for (const key in categories) {
            if (categories[key].parts.length > 0) {
                html += `
                    <div class="category-header">
                        <i class="${categories[key].icon}"></i> ${categories[key].label}
                    </div>
                    <div class="parts-grid category-grid">
                `;
                categories[key].parts.forEach(p => {
                    const part = p.part;
                    const index = p.index;
                    
                    let statusClass = 'status-good';
                    let bgClass = 'status-good-bg';
                    
                    if (part.percentage < 40) {
                        statusClass = 'status-bad';
                        bgClass = 'status-bad-bg';
                    } else if (part.percentage < 70) {
                        statusClass = 'status-ok';
                        bgClass = 'status-ok-bg';
                    }
                    
                    html += `
                        <div class="part-card">
                            <div class="part-header">
                                <span class="part-name"><i class="${part.icon || 'fas fa-cogs'}"></i> ${part.label}</span>
                                <span class="part-value status-unknown" id="val-${index}">???</span>
                            </div>
                            <div class="progress-bg">
                                <div class="progress-bar status-unknown-bg" id="bar-${index}" style="width: 100%"></div>
                            </div>
                            <button class="diagnose-btn" id="btn-${index}" data-name="${part.name}" data-index="${index}" data-perc="${part.percentage}" data-status="${statusClass}" data-bg="${bgClass}">
                                <i class="fas fa-search"></i> Prüfen
                            </button>
                        </div>
                    `;
                });
                html += `</div>`;
            }
        }
        partsList.innerHTML = html;
        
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
                    const pName = targetBtn.getAttribute('data-name');
                    
                    window.diagnosedParts[pName] = true;
                    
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
                    
                    // Update TÜV auto stats dynamically if already fetched
                    updateTuevAutoStats(data.parts);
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

        // Initial Auto-fill
        window.brakesStr = "Ungeprüft (??%)";
        window.engineStr = "Ungeprüft (??%)";
        function updateTuevAutoStats(partsData) {
            window.engineStr = "Ungeprüft (??%)";
            window.brakesStr = "Ungeprüft (??%)";
            let engineClass = "";
            let brakesClass = "";
            
            const enginePart = partsData.find(p => p.name === 'car_engineblock' || p.name === 'engine');
            if (enginePart && (window.diagnosedParts[enginePart.name] || window.diagnosedParts['car_engineblock'])) {
                if (enginePart.percentage >= 80) { window.engineStr = `Sehr Gut (${enginePart.percentage}%)`; engineClass = 'val-good'; }
                else if (enginePart.percentage >= 50) { window.engineStr = `Ausreichend (${enginePart.percentage}%)`; engineClass = 'val-warn'; }
                else { window.engineStr = `Erhebliche Mängel (${enginePart.percentage}%)`; engineClass = 'val-bad'; }
            }
            
            const brakesPart = partsData.find(p => p.name === 'car_brakes' || p.name === 'brakes');
            if (brakesPart && (window.diagnosedParts[brakesPart.name] || window.diagnosedParts['car_brakes'])) {
                if (brakesPart.percentage >= 80) { window.brakesStr = `Sehr Gut (${brakesPart.percentage}%)`; brakesClass = 'val-good'; }
                else if (brakesPart.percentage >= 50) { window.brakesStr = `Ausreichend (${brakesPart.percentage}%)`; brakesClass = 'val-warn'; }
                else { window.brakesStr = `Erhebliche Mängel (${brakesPart.percentage}%)`; brakesClass = 'val-bad'; }
            }
            
            const tuevAutoStats = document.getElementById('tuevAutoStats');
            if (tuevAutoStats) {
                tuevAutoStats.innerHTML = `
                    <div class="tuev-stat-row">
                        <span class="tuev-stat-label"><i class="fas fa-cogs"></i> Motor & Antrieb</span>
                        <span class="tuev-stat-value ${engineClass}">${window.engineStr}</span>
                    </div>
                    <div class="tuev-stat-row">
                        <span class="tuev-stat-label"><i class="fas fa-circle-notch"></i> Bremsanlage</span>
                        <span class="tuev-stat-value ${brakesClass}">${window.brakesStr}</span>
                    </div>
                `;
            }
        }
        
        updateTuevAutoStats(data.parts);
        
        // Populate TUEV Archive
        const tuevArchiveList = document.getElementById('tuevArchiveList');
        if (data.tuevArchive && data.tuevArchive.length > 0) {
            tuevArchiveList.innerHTML = '';
            data.tuevArchive.forEach(report => {
                const html = `
                    <div class="tuev-archive-item">
                        <div class="archive-info">
                            <span class="archive-date"><i class="far fa-calendar-alt"></i> ${report.date}</span>
                            <span class="archive-mechanic"><i class="fas fa-user-check"></i> Prüfer: ${report.mechanic_name}</span>
                        </div>
                        <button class="archive-print-btn" data-plate="${report.plate}" data-date="${report.date}" data-mechanic="${report.mechanic_name}" data-expires="${report.expires}" data-brakes="${report.brakes}" data-engine="${report.engine}" data-lights="${report.lights}" data-emissions="${report.emissions}" data-notes="${report.notes}" data-passed="${report.passed}">
                            <i class="fas fa-print"></i> Nachdrucken
                        </button>
                    </div>
                `;
                tuevArchiveList.insertAdjacentHTML('beforeend', html);
            });
            
            // Listeners for Print
            function setupArchiveListeners() {
                document.querySelectorAll('.archive-print-btn').forEach(btn => {
                    // Only add listener if not already added to avoid multiple prints
                    if (!btn.hasAttribute('data-listener')) {
                        btn.setAttribute('data-listener', 'true');
                        btn.addEventListener('click', (e) => {
                            const b = e.currentTarget;
                            b.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Druckt...';
                            
                            fetch(`https://${GetParentResourceName()}/reIssueTuev`, {
                                method: 'POST',
                                headers: { 'Content-Type': 'application/json; charset=UTF-8' },
                                body: JSON.stringify({
                                    plate: b.getAttribute('data-plate'),
                                    mechanic_name: b.getAttribute('data-mechanic'),
                                    date: b.getAttribute('data-date'),
                                    expires: b.getAttribute('data-expires'),
                                    brakes: b.getAttribute('data-brakes'),
                                    engine: b.getAttribute('data-engine'),
                                    lights: b.getAttribute('data-lights') === "true" || b.getAttribute('data-lights') === "1",
                                    emissions: b.getAttribute('data-emissions') === "true" || b.getAttribute('data-emissions') === "1",
                                    notes: b.getAttribute('data-notes'),
                                    passed: b.getAttribute('data-passed') === "true" || b.getAttribute('data-passed') === "1"
                                })
                            }).then(resp => resp.json()).then(resp => {
                                b.innerHTML = '<i class="fas fa-print"></i> Nachdrucken';
                            });
                        });
                    }
                });
            }
            setupArchiveListeners();
            window.setupArchiveListeners = setupArchiveListeners; // Store globally to reuse
        } else {
            tuevArchiveList.innerHTML = '<div class="no-history">Noch keine Gutachten für dieses Fahrzeug ausgestellt.</div>';
        }

        // Handle Issue TUEV button
        document.getElementById('issueTuevBtn').onclick = () => {
            if (!window.hasSigned) {
                // Flash the signature box to remind the user
                const sigBox = document.getElementById('signatureBox');
                sigBox.style.borderColor = '#ef4444';
                sigBox.style.boxShadow = '0 0 10px rgba(239, 68, 68, 0.5)';
                setTimeout(() => {
                    sigBox.style.borderColor = 'rgba(255,255,255,0.05)';
                    sigBox.style.boxShadow = 'none';
                }, 1000);
                return;
            }

            const btn = document.getElementById('issueTuevBtn');
            const lights = document.getElementById('tuevCheckLights').checked;
            const emissions = document.getElementById('tuevCheckEmissions').checked;
            const notes = document.getElementById('tuevNotes').value;
            const passed = document.getElementById('tuevPassed').checked;
            
            btn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Ausstellen...';
            btn.disabled = true;
            
            fetch(`https://${GetParentResourceName()}/issueTuev`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json; charset=UTF-8' },
                body: JSON.stringify({
                    plate: data.plate,
                    brakes: window.brakesStr,
                    engine: window.engineStr,
                    lights: lights,
                    emissions: emissions,
                    notes: notes,
                    passed: passed
                })
            }).then(resp => resp.json()).then(resp => {
                btn.innerHTML = '<i class="fas fa-stamp"></i> Gutachten ausstellen';
                btn.disabled = false;
                if (resp === 'ok') {
                    // Update Archive List instantly
                    const now = new Date();
                    const dateStr = now.toLocaleDateString('de-DE');
                    const expiresStr = new Date(now.setMonth(now.getMonth() + 1)).toLocaleDateString('de-DE');
                    const listHtml = `
                        <div class="tuev-archive-item">
                            <div class="archive-info">
                                <span class="archive-date"><i class="far fa-calendar-alt"></i> ${dateStr}</span>
                                <span class="archive-mechanic"><i class="fas fa-user-check"></i> Prüfer: Du</span>
                            </div>
                            <button class="archive-print-btn" data-plate="${data.plate}" data-date="${dateStr}" data-mechanic="Du" data-expires="${expiresStr}" data-brakes="${window.brakesStr}" data-engine="${window.engineStr}" data-lights="${lights}" data-emissions="${emissions}" data-notes="${notes}" data-passed="${passed}">
                                <i class="fas fa-print"></i> Nachdrucken
                            </button>
                        </div>
                    `;
                    if (tuevArchiveList.querySelector('.no-history')) {
                        tuevArchiveList.innerHTML = listHtml;
                    } else {
                        tuevArchiveList.insertAdjacentHTML('afterbegin', listHtml);
                    }
                    if (window.setupArchiveListeners) window.setupArchiveListeners();
                    
                    // Reset form
                    document.getElementById('tuevCheckLights').checked = false;
                    document.getElementById('tuevCheckEmissions').checked = false;
                    document.getElementById('tuevPassed').checked = true;
                    document.getElementById('tuevNotes').value = '';
                }
            });
        };

        // Reset to first tab
        document.querySelector('.tab-btn[data-target="diagnostics"]').click();
    } else if (data.action === 'openTuevDocument') {
        // Hide tablet if open
        document.getElementById('app').style.display = 'none';
        
        // Show Document UI
        document.getElementById('tuevDocUI').style.display = 'flex';
        
        // Populate Data
        document.getElementById('docPlate').innerText = data.metadata.plate || 'Unbekannt';
        document.getElementById('docDate').innerText = data.metadata.date || 'Unbekannt';
        document.getElementById('docMechanic').innerText = data.metadata.mechanic_name || 'Unbekannt';
        document.getElementById('docExpiry').innerText = data.metadata.expires || 'Unbekannt';
        document.getElementById('docNotes').innerText = data.metadata.notes || 'Keine Mängel festgestellt.';
        document.getElementById('docSignature').innerText = data.metadata.mechanic_name || 'Max Mustermann';
        
        // Show/Hide Seals based on passed/failed
        if (data.metadata.passed === false || data.metadata.passed === "false" || data.metadata.passed === 0) {
            document.getElementById('tuevSealContainer').style.display = 'none';
            document.getElementById('tuevFailedSeal').style.display = 'flex';
        } else {
            document.getElementById('tuevSealContainer').style.display = 'flex';
            document.getElementById('tuevFailedSeal').style.display = 'none';
        }
        
        // Checkboxes & Strings
        document.getElementById('docValEngine').innerText = data.metadata.engine || 'Unbekannt';
        document.getElementById('docValBrakes').innerText = data.metadata.brakes || 'Unbekannt';
        
        // Colors
        if ((data.metadata.engine || '').includes('Sehr Gut')) document.getElementById('docValEngine').style.color = '#10b981';
        else if ((data.metadata.engine || '').includes('Ausreichend')) document.getElementById('docValEngine').style.color = '#f59e0b';
        else document.getElementById('docValEngine').style.color = '#ef4444';
        
        if ((data.metadata.brakes || '').includes('Sehr Gut')) document.getElementById('docValBrakes').style.color = '#10b981';
        else if ((data.metadata.brakes || '').includes('Ausreichend')) document.getElementById('docValBrakes').style.color = '#f59e0b';
        else document.getElementById('docValBrakes').style.color = '#ef4444';
        
        document.getElementById('iconLights').className = data.metadata.lights ? 'far fa-check-square' : 'far fa-square';
        document.getElementById('iconEmissions').className = data.metadata.emissions ? 'far fa-check-square' : 'far fa-square';
    }
});

// Signature Button Logic
document.getElementById('signBtn').addEventListener('click', () => {
    window.hasSigned = true;
    document.getElementById('signBtn').style.display = 'none';
    const sigText = document.getElementById('signatureText');
    sigText.style.display = 'block';
    
    // Tiny animation for signing
    sigText.style.opacity = '0';
    sigText.style.transform = 'rotate(-3deg) scale(0.8)';
    setTimeout(() => {
        sigText.style.transition = 'all 0.5s cubic-bezier(0.175, 0.885, 0.32, 1.275)';
        sigText.style.opacity = '1';
        sigText.style.transform = 'rotate(-3deg) scale(1)';
    }, 50);
});

// Close TUEV Doc
document.getElementById('closeTuevDocBtn').addEventListener('click', () => {
    document.getElementById('tuevDocUI').style.display = 'none';
    fetch(`https://${GetParentResourceName()}/closeTuev`, {
        method: 'POST'
    });
});

// Allow Escape key to close
document.onkeyup = function (data) {
    if (data.key === "Escape") {
        if (document.getElementById('app').style.display === 'flex') {
            document.getElementById('closeBtn').click();
        }
        if (document.getElementById('tuevDocUI').style.display === 'flex') {
            document.getElementById('closeTuevDocBtn').click();
        }
    }
};
