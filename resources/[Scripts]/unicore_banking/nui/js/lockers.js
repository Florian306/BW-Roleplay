// ============================================================================
// LOCKERS UI MODULE
// ============================================================================

let currentLocker = null;

function renderLockersPage() {
    // 1. Fetch My Lockers
    fetchNUI('banking:server:getMyLockers').then(lockers => {
        if (lockers && lockers.length > 0) {
            // User has a locker
            currentLocker = lockers[0]; // Support 1 for now
            showLockerInfo(currentLocker);
        } else {
            // No locker
            currentLocker = null;
            showRentSection();
        }
    }).catch(err => {
        console.error('Error fetching lockers:', err);
    });
}

function showRentSection() {
    document.getElementById('myLockerInfo').style.display = 'none';
    document.getElementById('rentLockerSection').style.display = 'block';

    // You could fetch price dynamically via NUI if you want to keep configs in sync
    // For now it is static or passed via GetInitData
}

function showLockerInfo(locker) {
    document.getElementById('rentLockerSection').style.display = 'none';
    const infoCard = document.getElementById('myLockerInfo');
    infoCard.style.display = 'block';

    document.getElementById('lockerNumber').textContent = locker.locker_number || 'L-' + locker.id;

    // Status
    const statusEl = document.getElementById('lockerStatus');
    const isExpired = locker.rent_paid_until < (Date.now() / 1000); // Simple Check

    if (isExpired) {
        statusEl.className = 'status-badge status-frozen'; // reusing frozen style
        statusEl.textContent = 'ABGELAUFEN';
    } else {
        statusEl.className = 'status-badge status-active';
        statusEl.textContent = 'AKTIV';
    }

    // Date
    const date = new Date(locker.rent_paid_until * 1000);
    document.getElementById('lockerExpiry').textContent = date.toLocaleDateString('de-DE');
}

// ============================================================================
// ACTIONS
// ============================================================================

window.requestLockerRent = function () {
    // Simple confirmation or direct action
    fetchNUI('banking:server:rentLocker', { branch: 'Main' }).then(res => {
        if (res.success) {
            showNotification({
                type: 'success',
                title: 'Erfolg',
                description: 'Schließfach erfolgreich gemietet!'
            });
            renderLockersPage(); // Refresh
        } else {
            // Translate error messages
            let msg = 'Fehler beim Mieten';
            if (res.message === 'insufficient_funds') msg = 'Nicht genug Guthaben!';
            if (res.message === 'max_limit_reached') msg = 'Limit erreicht!';
            if (res.message === 'System disabled') msg = 'System deaktiviert';

            showNotification({
                type: 'error',
                title: 'Fehler',
                description: msg
            });
        }
    });
};

window.extendLockerRent = function () {
    if (!currentLocker) return;

    fetchNUI('banking:server:extendLocker', { lockerId: currentLocker.id }).then(res => {
        if (res.success) {
            showNotification({
                type: 'success',
                title: 'Verlängert',
                description: 'Mietdauer erfolgreich verlängert!'
            });
            renderLockersPage();
        } else {
            // Translate error messages
            let msg = 'Fehler beim Verlängern';
            if (res.message === 'insufficient_funds') msg = 'Nicht genug Guthaben auf dem Bankkonto!';
            if (res.message === 'locker_not_found') msg = 'Schließfach nicht gefunden';
            if (res.message === 'not_owner') msg = 'Du bist nicht der Besitzer dieses Schließfachs';
            if (res.message === 'invalid_data') msg = 'Ungültige Daten';

            showNotification({
                type: 'error',
                title: 'Fehler',
                description: msg
            });
        }
    });
}

window.cancelLocker = function () {
    if (!currentLocker) return;

    // Calculate refund info
    const now = Math.floor(Date.now() / 1000);
    const remainingTime = currentLocker.rent_paid_until - now;
    const remainingDays = Math.max(0, Math.floor(remainingTime / (24 * 60 * 60)));
    const totalDays = 7; // Config.Lockers.duration
    const price = 5000; // Config.Lockers.price
    const refundPercent = remainingDays / totalDays;
    const estimatedRefund = Math.floor(price * refundPercent);

    // Build description with refund info
    let description = '<div style="text-align: left; padding: 10px 0;">';
    description += '<p style="margin-bottom: 15px;">Möchtest du dein Schließfach wirklich kündigen?</p>';

    if (remainingDays > 0) {
        description += '<div style="background: rgba(108, 93, 211, 0.1); padding: 12px; border-radius: 8px; border-left: 3px solid #6C5DD3;">';
        description += `<p style="margin: 5px 0;"><strong>Verbleibende Tage:</strong> ${remainingDays}</p>`;
        description += `<p style="margin: 5px 0;"><strong>Geschätzte Rückerstattung:</strong> €${estimatedRefund.toLocaleString('de-DE')}</p>`;
        description += '</div>';
    } else {
        description += '<div style="background: rgba(239, 68, 68, 0.1); padding: 12px; border-radius: 8px; border-left: 3px solid #ef4444;">';
        description += '<p style="margin: 0; color: #ef4444;"><strong>Keine Rückerstattung (Miete abgelaufen)</strong></p>';
        description += '</div>';
    }
    description += '</div>';

    // Show confirmation modal
    showModal(
        'Schließfach kündigen?',
        description,
        function () {
            fetchNUI('banking:server:cancelLocker', { lockerId: currentLocker.id }).then(res => {
                if (res.success) {
                    const refundMsg = res.refund > 0
                        ? `Rückerstattung: €${res.refund.toLocaleString('de-DE')} (${res.remainingDays} Tage)`
                        : 'Keine Rückerstattung (abgelaufen)';

                    showNotification({
                        type: 'success',
                        title: 'Gekündigt',
                        description: `Schließfach erfolgreich gekündigt! ${refundMsg}`
                    });
                    closeModal();
                    renderLockersPage();
                } else {
                    let msg = 'Fehler beim Kündigen';
                    if (res.message === 'locker_not_empty') msg = 'Das Schließfach muss leer sein!';
                    if (res.message === 'locker_not_found') msg = 'Schließfach nicht gefunden';
                    if (res.message === 'not_owner') msg = 'Du bist nicht der Besitzer';

                    showNotification({
                        type: 'error',
                        title: 'Fehler',
                        description: msg
                    });
                }
            });
        },
        'Bestätigen'
    );
}

window.openLockerPinModal = function () {
    if (!currentLocker) return;

    showModal(
        L('lockers.change_pin') || 'PIN ändern',
        [
            { id: 'newPin', label: L('lockers.new_pin') || 'Neue PIN (4 Ziffern)', type: 'password', placeholder: '••••', minlength: 4, maxlength: 4 }
        ],
        function () {
            const newPin = modalInputs['newPin'];
            if (!newPin || newPin.length !== 4) {
                showNotification({ type: 'error', title: 'Fehler', description: 'PIN muss 4 Ziffern haben!' });
                return;
            }

            fetchNUI('banking:server:changeLockerPin', { lockerId: currentLocker.id, pin: newPin }).then(res => {
                if (res.success) {
                    showNotification({ type: 'success', title: 'Erfolg', description: 'PIN erfolgreich geändert!' });
                    closeModal();
                } else {
                    showNotification({ type: 'error', title: 'Fehler', description: res.message || 'Fehler beim Ändern.' });
                }
            });
        },
        L('confirm') || 'Bestätigen'
    );
};

// Listen for tab switch to lockers
document.querySelectorAll('[data-page="lockers"]').forEach(btn => {
    btn.addEventListener('click', () => {
        renderLockersPage();
    });
});

// ============================================================================
// CUSTOM ACCESS UI (PHYSICAL)
// ============================================================================

window.openLockerAccessUI = function (data) {
    const ui = document.getElementById('lockerAccessUI');
    const list = document.getElementById('accessMyLockersList');
    if (!ui) return;

    // Reset Tabs
    window.switchLockerAccessTab('my-lockers');
    if (data.myLockers && data.myLockers.length > 0) {
        document.getElementById('accessLockerId').value = data.myLockers[0].locker_number;
    } else {
        document.getElementById('accessLockerId').value = '';
    }
    document.getElementById('accessLockerPin').value = '';

    // Populate My Lockers
    if (data.myLockers && data.myLockers.length > 0) {
        list.innerHTML = data.myLockers.map(l => `
            <div class="my-locker-card" onclick="quickOpenLocker('${l.id}', '${l.locker_number}')">
                <div class="ml-icon"><i class="fas fa-box-open"></i></div>
                <div class="ml-id">${l.locker_number}</div>
                <div class="ml-branch">${l.branch}</div>
                <div class="ml-status">${L('lockers.active') || 'Aktiv'}</div>
            </div>
        `).join('');
    } else {
        list.innerHTML = `<div class="empty-state" style="grid-column: 1/-1;">Keine eigenen Schließfächer hier.</div>`;
    }

    ui.classList.add('active');
};

window.closeLockerAccessUI = function () {
    const ui = document.getElementById('lockerAccessUI');
    if (ui) ui.classList.remove('active');
    fetchNUI('closeLockerAccess');
};

window.switchLockerAccessTab = function (tabName) {
    // Nav Inteface
    document.querySelectorAll('.locker-nav-item').forEach(el => el.classList.remove('active'));

    // Find nav item by ugly check or add IDs to nav items. Simple check:
    if (tabName === 'my-lockers') document.querySelectorAll('.locker-nav-item')[0].classList.add('active');
    if (tabName === 'manual-access') document.querySelectorAll('.locker-nav-item')[1].classList.add('active');

    // Content
    document.querySelectorAll('.locker-tab').forEach(el => el.classList.remove('active'));
    document.getElementById(`tab-${tabName}`).classList.add('active');
};

window.quickOpenLocker = function (id, number) {
    // Direct open without PIN (Owner Check on Server)
    fetchNUI('banking:server:openLocker', { lockerId: id, pin: null }).then(res => {
        if (res.success) {
            window.closeLockerAccessUI();
        } else {
            // If checking fails, maybe ask for PIN?
            // But logic says owner needs no PIN.
            showNotification({ type: 'error', title: 'Fehler', description: res.message });
        }
    });
};

window.submitManualLockerAccess = function () {
    const idStr = document.getElementById('accessLockerId').value.trim().replace(/\s+/g, ''); // Remove all spaces
    const pin = document.getElementById('accessLockerPin').value.trim();

    if (!idStr || !pin) {
        showNotification({ type: 'error', title: 'Fehler', description: 'Bitte ID und PIN eingeben.' });
        return;
    }

    fetchNUI('banking:server:openLocker', { lockerId: idStr, pin: pin }).then(res => {
        if (res.success) {
            window.closeLockerAccessUI();
        } else {
            showNotification({ type: 'error', title: 'Zugriff verweigert', description: 'Falsche ID oder PIN?' });
        }
    });
};
