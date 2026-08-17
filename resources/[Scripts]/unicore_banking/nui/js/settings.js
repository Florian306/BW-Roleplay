// ============================================================================
// SETTINGS Module
// ============================================================================

function loadSettings() {


}

function saveSettings() {
    const settings = {
        notifications: document.getElementById('settingNotifications')?.checked,
        language: document.getElementById('settingLanguage')?.value
    };

    fetchNUI('saveSettings', settings).then(data => {
        if (data.success) {
            showNotification({ type: 'success', title: L('common.success'), description: L('settings.saved_success') });
        } else {
            showNotification({ type: 'error', title: L('common.error'), description: L('settings.saved_error') });
        }
    });
}


