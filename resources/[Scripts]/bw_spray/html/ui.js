window.onload = () => {
    const params = new URLSearchParams(window.location.search);
    const text = params.get('text');
    const color = params.get('color');
    const rot = params.get('rot') || '0';

    if (text) {
        const container = document.getElementById('spray-container');
        container.innerHTML = '';
        
        const sprayEl = document.createElement('div');
        sprayEl.className = 'spray-item-text';
        sprayEl.textContent = text;
        
        sprayEl.style.left = '50%';
        sprayEl.style.top = '50%';
        sprayEl.style.transform = `translate(-50%, -50%) rotate(${rot}deg)`;
        if (color) {
            sprayEl.style.color = color;
        }
        
        container.appendChild(sprayEl);
    }
};

window.addEventListener('message', (event) => {
    let data = event.data;
    if (typeof data === 'string') {
        try {
            data = JSON.parse(data);
        } catch (e) {
            return;
        }
    }
    
    if (data && data.action === 'updateRotation') {
        const textEl = document.querySelector('.spray-item-text');
        if (textEl) {
            textEl.style.transform = `translate(-50%, -50%) rotate(${data.rotation}deg)`;
        }
    }
});
