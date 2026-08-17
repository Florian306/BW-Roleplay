// ATM Tycoon Management UI Logic

let currentManagedAtmId = null;

window.openAtmTycoonUI = function (atmData) {
    currentManagedAtmId = atmData.id;

    // Update display
    document.getElementById('atmTycoonCashDisplay').innerText = formatMoney(atmData.cash || 0);
    document.getElementById('atmTycoonFeeDisplay').innerText = (atmData.fee || 2.5).toFixed(1) + '%';

    // Show UI with animation
    const ui = document.getElementById('atmTycoonUI');
    ui.style.display = 'flex';
    // Needs a tiny delay for CSS transition to trigger
    setTimeout(() => {
        ui.classList.add('active');
        fetchNUI('focusOn'); // Set focus
    }, 10);
};

window.closeAtmTycoonUI = function () {
    const ui = document.getElementById('atmTycoonUI');
    ui.classList.remove('active');
    setTimeout(() => {
        ui.style.display = 'none';
        fetchNUI('focusOff');
    }, 400); // Wait for transition
};

window.promptAtmFill = function () {
    window.closeAtmTycoonUI();
    fetchNUI('atmTycoonAction', { action: 'fill', atmId: currentManagedAtmId });
};

window.promptAtmWithdraw = function () {
    window.closeAtmTycoonUI();
    fetchNUI('atmTycoonAction', { action: 'withdraw', atmId: currentManagedAtmId });
};

window.promptAtmFee = function () {
    window.closeAtmTycoonUI();
    fetchNUI('atmTycoonAction', { action: 'fee', atmId: currentManagedAtmId });
};

// Listen for messages from client
window.addEventListener('message', function (event) {
    if (event.data.action === "openAtmManagement") {
        window.openAtmTycoonUI(event.data.atmData);
    }
});
