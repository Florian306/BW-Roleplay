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
        
        window.currentParts = data.parts || [];
        
        const categories = {
            all: { label: 'Alle Bauteile', icon: 'fas fa-list' },
            powertrain: { label: 'Motor & Antrieb', icon: 'fas fa-cogs' },
            chassis: { label: 'Fahrwerk & Bremsen', icon: 'fas fa-car-side' },
            electronics: { label: 'Elektronik', icon: 'fas fa-bolt' },
            fluids: { label: 'Flüssigkeiten', icon: 'fas fa-tint' },
            body: { label: 'Karosserie', icon: 'fas fa-car-crash' },
            other: { label: 'Sonstiges', icon: 'fas fa-wrench' }
        };

        const partCategoryMap = {
            engine: 'powertrain', radiator: 'powertrain', exhaust: 'powertrain', turbo: 'powertrain', fuelpump: 'powertrain',
            fuel: 'powertrain', waterpump: 'powertrain', sparkplugs: 'powertrain', drivebelt: 'powertrain', airfilter: 'powertrain',
            brakes: 'chassis', suspension: 'chassis', steering: 'chassis', axle: 'chassis', transmission: 'chassis', clutch: 'chassis',
            oil: 'fluids',
            electronics: 'electronics', battery: 'electronics', alternator: 'electronics',
            body: 'body'
        };
        // Calculate Overall Health
        let totalHealth = 0;
        window.currentParts.forEach(p => totalHealth += p.percentage);
        let avgHealth = window.currentParts.length > 0 ? Math.round(totalHealth / window.currentParts.length) : 0;
        
        // Render Function
        const renderParts = (filterCat) => {
            const partsList = document.getElementById('partsList');
            if(!partsList) return;
            partsList.innerHTML = '';
            
            const activeTitle = document.getElementById('activeCatTitle');
            if(activeTitle && categories[filterCat]) {
                activeTitle.innerHTML = `<i class="${categories[filterCat].icon}"></i> ${categories[filterCat].label}`;
            }

            window.currentParts.forEach((part, index) => {
                let catKey = partCategoryMap[part.name] || 'other';
                if (part.name.includes('tire_')) catKey = 'chassis';
                
                if (filterCat !== 'all' && catKey !== filterCat) return;

                let statusClass = 'status-good';
                let bgClass = 'status-good-bg';
                
                if (part.percentage < 40) {
                    statusClass = 'status-bad';
                    bgClass = 'status-bad-bg';
                } else if (part.percentage < 70) {
                    statusClass = 'status-ok';
                    bgClass = 'status-ok-bg';
                }

                const isDiagnosed = window.diagnosedParts[index];
                const displayVal = isDiagnosed ? `${Math.round(part.percentage)}%` : '???';
                const valClass = isDiagnosed ? statusClass : 'status-unknown';
                const barClass = isDiagnosed ? bgClass : 'status-unknown-bg';
                const barWidth = isDiagnosed ? `${part.percentage}%` : '100%';
                
                const cardHtml = `
                    <div class="part-card" data-index="${index}">
                        <div class="part-header">
                            <span class="part-name"><i class="${part.icon || 'fas fa-cogs'}"></i> ${part.label}</span>
                            <span class="part-value ${valClass}" id="val-${index}">${displayVal}</span>
                        </div>
                        <div class="progress-bg">
                            <div class="progress-bar ${barClass}" id="bar-${index}" style="width: ${barWidth}"></div>
                        </div>
                        <button class="diagnose-btn" id="btn-${index}" data-name="${part.name}" data-index="${index}" data-perc="${part.percentage}" data-status="${statusClass}" data-bg="${bgClass}" ${isDiagnosed ? 'disabled style="display:none;"' : ''}>
                            <i class="fas fa-search"></i> Prüfen
                        </button>
                    </div>
                `;
                partsList.insertAdjacentHTML('beforeend', cardHtml);
            });

            document.querySelectorAll('.diagnose-btn').forEach(btn => {
                btn.addEventListener('click', (e) => {
                    const targetBtn = e.currentTarget;
                    diagnoseSinglePart(targetBtn);
                });
            });
        };

        const diagnoseSinglePart = (btnElement) => {
            const index = btnElement.getAttribute('data-index');
            const perc = btnElement.getAttribute('data-perc');
            const statusClass = btnElement.getAttribute('data-status');
            const bgClass = btnElement.getAttribute('data-bg');
            const pName = btnElement.getAttribute('data-name');
            
            if (pName === 'oil') {
                window.diagnosedParts[index] = true; // mark as diagnosed for next time
                document.getElementById('app').style.display = 'none';
                fetch(`https://${GetParentResourceName()}/triggerOilDipstick`, {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
                    body: JSON.stringify({})
                });
                return;
            }
            
            btnElement.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Prüfe...';
            btnElement.disabled = true;
            btnElement.style.opacity = '0.7';
            
            setTimeout(() => {
                const valEl = document.getElementById(`val-${index}`);
                const barEl = document.getElementById(`bar-${index}`);
                
                if(valEl && barEl) {
                    valEl.innerText = Math.round(perc) + '%';
                    valEl.className = 'part-value ' + statusClass;
                    
                    barEl.style.width = perc + '%';
                    barEl.className = 'progress-bar ' + bgClass;
                }
                
                btnElement.style.display = 'none';
                window.diagnosedParts[index] = true;
                
                if (pName === 'brakes') {
                    if (perc >= 70) window.brakesStr = 'Sehr Gut';
                    else if (perc >= 40) window.brakesStr = 'Ausreichend';
                    else window.brakesStr = 'Mangelhaft';
                }
                if (pName === 'engine') {
                    if (perc >= 70) window.engineStr = 'Sehr Gut';
                    else if (perc >= 40) window.engineStr = 'Ausreichend';
                    else window.engineStr = 'Mangelhaft';
                }
                if (typeof updateTuevAutoStats === 'function') {
                    updateTuevAutoStats(window.currentParts);
                }

                updateOverallHealthDisplay();
            }, 1000);
        };

        const updateOverallHealthDisplay = () => {
            let diagnosedCount = Object.keys(window.diagnosedParts).length;
            if (diagnosedCount === window.currentParts.length && window.currentParts.length > 0) {
                const healthEl = document.getElementById('healthPercent');
                if(healthEl) healthEl.innerText = avgHealth + '%';
                
                const ring = document.getElementById('healthRing');
                if(ring) {
                    const offset = 283 - (283 * avgHealth) / 100;
                    ring.style.strokeDashoffset = offset;
                    if (avgHealth < 40) ring.style.stroke = '#ef4444';
                    else if (avgHealth < 70) ring.style.stroke = '#f59e0b';
                    else ring.style.stroke = '#10b981';
                }
            } else {
                const healthEl = document.getElementById('healthPercent');
                if(healthEl) healthEl.innerText = '???';
                
                const ring = document.getElementById('healthRing');
                if(ring) {
                    ring.style.strokeDashoffset = 0;
                    ring.style.stroke = 'rgba(255,255,255,0.1)';
                }
            }
        };

        // Hotspot Clicking
        document.querySelectorAll('.cat-hotspot').forEach(btn => {
            btn.onclick = (e) => {
                document.querySelectorAll('.cat-hotspot').forEach(b => b.classList.remove('active'));
                e.currentTarget.classList.add('active');
                renderParts(e.currentTarget.getAttribute('data-cat'));
            };
        });

        // Check All Action
        const checkAllBtn = document.getElementById('checkAllBtn');
        if(checkAllBtn) {
            checkAllBtn.onclick = () => {
                checkAllBtn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Gesamtdiagnose läuft...';
                checkAllBtn.disabled = true;

                const scanLine = document.getElementById('scanLine');
                if(scanLine) scanLine.style.animation = 'scanAnim 2s infinite ease-in-out';

                setTimeout(() => {
                    if(scanLine) scanLine.style.animation = 'none';
                    checkAllBtn.innerHTML = '<i class="fas fa-check"></i> Diagnose abgeschlossen';
                    
                    window.currentParts.forEach((p, idx) => {
                        window.diagnosedParts[idx] = true;
                        
                        if (p.name === 'brakes') {
                            if (p.percentage >= 70) window.brakesStr = 'Sehr Gut';
                            else if (p.percentage >= 40) window.brakesStr = 'Ausreichend';
                            else window.brakesStr = 'Mangelhaft';
                        }
                        if (p.name === 'engine') {
                            if (p.percentage >= 70) window.engineStr = 'Sehr Gut';
                            else if (p.percentage >= 40) window.engineStr = 'Ausreichend';
                            else window.engineStr = 'Mangelhaft';
                        }
                    });
                    
                    if (typeof updateTuevAutoStats === 'function') {
                        updateTuevAutoStats(window.currentParts);
                    }
                    
                    const activeCatBtn = document.querySelector('.cat-hotspot.active');
                    if(activeCatBtn) renderParts(activeCatBtn.getAttribute('data-cat'));
                    else renderParts('all');
                    
                    updateOverallHealthDisplay();
                }, 3000);
            };
        }

        // Initial Render
        updateOverallHealthDisplay();
        renderParts('all');
        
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
    } else if (data.action === 'openOilDipstick') {
        document.getElementById('app').style.display = 'none';
        document.getElementById('tuevDocUI').style.display = 'none';
        
        const dipUI = document.getElementById('dipstickUI');
        dipUI.style.display = 'flex';
        
        // Reset fill height first
        const fill = document.getElementById('dipstickFill');
        fill.style.height = '0%';
        
        const percent = Math.min(Math.max(data.percent, 0), 100);
        const liters = data.liters.toFixed(1);
        
        document.getElementById('dipstickValue').innerText = `${liters} L / 5.0 L`;
        
        let temp = data.temperature ? data.temperature.toFixed(1) : "20.0";
        const tempEl = document.getElementById('dipstickTemp');
        tempEl.innerText = `${temp} °C`;
        
        // Color temperature text based on heat
        if (temp > 130) tempEl.style.color = '#ef4444'; // Red
        else if (temp > 115) tempEl.style.color = '#f59e0b'; // Orange
        else if (temp > 70) tempEl.style.color = '#10b981'; // Green
        else tempEl.style.color = '#cbd5e1'; // Blue/Grayish
        
        const quality = data.quality || 100.0;
        if (data.isMechanic) {
            document.getElementById('dipstickQuality').innerText = `${quality.toFixed(1)} %`;
        } else {
            document.getElementById('dipstickQuality').innerText = `??? %`;
        }
        
        // Color based on quality, NOT level!
        if (quality > 80) fill.style.background = 'linear-gradient(to top, #f59e0b, #fbbf24)'; // Golden/Amber (Fresh)
        else if (quality > 40) fill.style.background = 'linear-gradient(to top, #78350f, #92400e)'; // Brown (Used)
        else if (quality > 15) fill.style.background = 'linear-gradient(to top, #292524, #44403c)'; // Dark Brown (Dirty)
        else fill.style.background = 'linear-gradient(to top, #000000, #0a0a0a)'; // Pitch Black (Dead)
        
        // Animate fill
        setTimeout(() => {
            fill.style.height = `${percent}%`;
        }, 100);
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
        if (document.getElementById('dipstickUI').style.display === 'flex') {
            document.getElementById('closeDipstickBtn').click();
        }
    }
};

// Close Dipstick
document.getElementById('closeDipstickBtn').addEventListener('click', () => {
    document.getElementById('dipstickUI').style.display = 'none';
    fetch(`https://${GetParentResourceName()}/closeTablet`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({})
    });
});

// Billing Tab Live Preview
document.addEventListener('DOMContentLoaded', () => {
    const billTargetInput = document.getElementById('billTarget');
    const billAmountInput = document.getElementById('billAmount');
    const billReasonInput = document.getElementById('billReason');
    
    const receiptKunde = document.getElementById('receiptKunde');
    const receiptBetrag = document.getElementById('receiptBetrag');
    const receiptGrund = document.getElementById('receiptGrund');
    const receiptDate = document.getElementById('receiptDate');
    const receiptMech = document.getElementById('receiptMech');
    
    // Update Receipt Date when tab is opened
    document.querySelector('.tab-btn[data-target="billing"]').addEventListener('click', () => {
        if (receiptDate) {
            const today = new Date();
            receiptDate.innerText = today.toLocaleDateString('de-DE');
        }
        if (receiptMech) {
            receiptMech.innerText = window.currentMechanicName || 'Prüfer';
        }
    });

    // Live Preview Listeners
    if (billTargetInput) {
        billTargetInput.addEventListener('input', (e) => {
            receiptKunde.innerText = e.target.value || '---';
        });
    }
    if (billAmountInput) {
        billAmountInput.addEventListener('input', (e) => {
            receiptBetrag.innerText = e.target.value ? e.target.value + '€' : '0€';
        });
    }
    if (billReasonInput) {
        billReasonInput.addEventListener('input', (e) => {
            receiptGrund.innerText = e.target.value || 'Kein Grund angegeben';
        });
    }

    const submitBillBtn = document.getElementById('submitBillBtn');
    if (submitBillBtn) {
        submitBillBtn.addEventListener('click', () => {
            const target = document.getElementById('billTarget').value;
            const amount = document.getElementById('billAmount').value;
            const reason = document.getElementById('billReason').value;
            
            if (!target || !amount) {
                // showNotification('Bitte ID und Betrag ausfüllen.', 'error');
                return;
            }
            
            // Show Stamp Animation
            const stamp = document.getElementById('receiptStamp');
            if (stamp) stamp.classList.add('show');
            
            setTimeout(() => {
                fetch(`https://${GetParentResourceName()}/sendBill`, {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
                    body: JSON.stringify({
                        targetId: parseInt(target),
                        amount: parseInt(amount),
                        reason: reason
                    })
                }).then(resp => resp.json()).then(res => {
                    if (res === 'ok') {
                        // Reset
                        document.getElementById('billTarget').value = '';
                        document.getElementById('billAmount').value = '';
                        document.getElementById('billReason').value = '';
                        if (receiptKunde) receiptKunde.innerText = '---';
                        if (receiptBetrag) receiptBetrag.innerText = '0€';
                        if (receiptGrund) receiptGrund.innerText = 'Kein Grund angegeben';
                    }
                });
                
                if (stamp) stamp.classList.remove('show');
            }, 1500);
        });
    }
});
