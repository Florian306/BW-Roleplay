// ============================================================================
// MODAL SYSTEM
// ============================================================================

let currentModalCallback = null;
let modalInputs = {};


function showModal(title, content, callback, cancelCallback, customConfirmText, hideButtons) {
    const modal = document.getElementById('customModal');
    const modalTitle = document.getElementById('modalTitle');
    const modalBody = document.getElementById('modalBody');
    const modalFooter = modal.querySelector('.modal-footer') || createModalFooter(modal);

    modalTitle.textContent = title;
    modalBody.innerHTML = '';
    modalInputs = {};
    currentModalCallback = callback;

    if (Array.isArray(content)) {
        // LEGACY MODE: List of Inputs (used by Locker System)
        content.forEach((input, index) => {
            const group = document.createElement('div');
            group.className = 'modal-input-group';

            const label = document.createElement('label');
            label.className = 'modal-label';
            label.textContent = input.label;

            let inputElement;
            if (input.type === 'select') {
                inputElement = document.createElement('select');
                inputElement.className = 'modal-select';
                input.options.forEach(opt => {
                    const option = document.createElement('option');
                    option.value = opt.value;
                    option.textContent = opt.label;
                    inputElement.appendChild(option);
                });
            } else {
                inputElement = document.createElement('input');
                inputElement.className = 'modal-input';
                inputElement.type = input.type || 'text';
                inputElement.placeholder = input.placeholder || '';
                if (input.min) inputElement.min = input.min;
                if (input.max) inputElement.max = input.max;
                if (input.minlength) inputElement.minLength = input.minlength;
                if (input.maxlength) inputElement.maxLength = input.maxlength;
            }

            inputElement.id = input.id || ('modalInput' + index);
            // Fix: Lockers.js uses 'id', existing code used 'name'. Support both.
            modalInputs[input.id || input.name] = inputElement;

            group.appendChild(label);
            group.appendChild(inputElement);
            modalBody.appendChild(group);
        });

        // Ensure buttons are visible for legacy mode
        if (modalFooter) modalFooter.style.display = 'flex';

    } else {
        // NEW MODE: Custom HTML Content (used by Card System)
        modalBody.innerHTML = content;

        // If hideButtons is true (cards.js uses this for custom buttons inside HTML), hide specific footer
        if (hideButtons && modalFooter) {
            modalFooter.style.display = 'none';
        } else if (modalFooter) {
            modalFooter.style.display = 'flex';
        }
    }

    // Update Confirm Button Text if needed
    const confirmBtn = modal.querySelector('.btn-confirm');
    if (confirmBtn) confirmBtn.textContent = customConfirmText || 'Bestätigen';

    // Focus first input
    setTimeout(() => {
        const firstInput = modalBody.querySelector('input, select');
        if (firstInput) firstInput.focus();
    }, 100);

    modal.classList.add('active');
}

function createModalFooter(modal) {
    // If footer is missing from HTML structure, create it dynamically
    // This ensures compatibility if index.html doesn't have it inside #customModal
    let footer = modal.querySelector('.modal-footer');
    if (!footer) {
        footer = document.createElement('div');
        footer.className = 'modal-footer';
        footer.innerHTML = `
            <button class="btn-cancel" onclick="closeModal()">Abbrechen</button>
            <button class="btn-confirm" onclick="submitModal()">Bestätigen</button>
        `;
        modal.querySelector('.modal-content').appendChild(footer);
    }
    return footer;
}

function closeModal(keepFocus) {
    const modal = document.getElementById('customModal');
    modal.classList.remove('active');
    currentModalCallback = null;
    modalInputs = {};
    if (!keepFocus) {
        // Optional: Return focus to previous element or body
        document.body.focus();
    }
}

function submitModal() {
    if (!currentModalCallback) return;

    // For Array inputs, gather values
    const values = {};
    let hasInputs = false;
    for (let name in modalInputs) {
        values[name] = modalInputs[name].value;
        hasInputs = true;
    }

    // Call callback. 
    // If inputs existed, pass values.
    // If NO inputs (HTML mode), pass empty object or specific args? 
    // Cards.js callbacks typically grab values from DOM manually inside the callback if needed,
    // or just trigger an action.
    currentModalCallback(hasInputs ? values : null);

    // Note: Some cards.js callbacks close modal themselves.
    // But typically submit closes it.
    // If hideButtons was true, this function isn't called via default button anyway.
    closeModal();
}

// Close modal on ESC
document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && document.getElementById('customModal').classList.contains('active')) {
        closeModal();
    }
});
