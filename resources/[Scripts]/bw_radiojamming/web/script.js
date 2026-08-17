const app = document.getElementById('app');
const frequencyList = document.getElementById('frequency-list');

window.addEventListener('message', function(event) {
    if (event.data.action === 'openScanner') {
        app.style.display = 'block';
        
        // Clear previous results
        frequencyList.innerHTML = '';
        
        // Populate new results with a slight delay to simulate scanning
        const frequencies = event.data.frequencies;
        
        if (frequencies && frequencies.length > 0) {
            frequencies.forEach((freq, index) => {
                setTimeout(() => {
                    const li = document.createElement('li');
                    li.textContent = freq === "ALL" ? "BROADBAND NOISE" : `${freq} MHz`;
                    frequencyList.appendChild(li);
                }, 1000 + (index * 500)); // Staggered appearance
            });
        } else {
            setTimeout(() => {
                const li = document.createElement('li');
                li.textContent = "NO SIGNALS DETECTED";
                li.style.color = "rgba(255, 255, 255, 0.5)";
                li.style.borderLeftColor = "rgba(255, 255, 255, 0.5)";
                frequencyList.appendChild(li);
            }, 1500);
        }
    } else if (event.data.action === 'closeScanner') {
        app.style.display = 'none';
    }
});

document.addEventListener('keydown', function(event) {
    if (event.key === 'Escape') {
        fetch(`https://${GetParentResourceName()}/closeScanner`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json; charset=UTF-8',
            },
            body: JSON.stringify({})
        });
    }
});
