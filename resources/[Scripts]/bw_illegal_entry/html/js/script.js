let bannerTimeout = null;
let progressInterval = null;
let alarmAudioCtx = null;
let alarmGainNode = null;
let alarmInterval = null;

function startSirenSound() {
    // Synth audio removed as requested, using GTA V native Fort Zancudo military alarm
}

function setAlarmVolume(vol) {
}

function stopSirenSound() {
}

window.addEventListener('message', function(event) {
    let data = event.data;

    if (data.action === "playAlarm") {
        startSirenSound();
    }
    else if (data.action === "stopAlarm") {
        stopSirenSound();
    }
    else if (data.action === "showCinema") {
        $('#cinematic-bars').removeClass('cinema-hidden');
    }
    else if (data.action === "hideCinema") {
        $('#cinematic-bars').addClass('cinema-hidden');
    }
    else if (data.action === "setAlarmVolume") {
        setAlarmVolume(data.volume !== undefined ? data.volume : 1.0);
    }
    else if (data.action === "showPrologue") {
        $('#prologue-time').text(data.time || '23:14 UHR — VOR DER KÜSTE VON CAYO PERICO');
        $('#prologue-content').text(data.text || '');
        $('#prologue-box').removeClass('prologue-hidden');
    }
    else if (data.action === "hidePrologue") {
        $('#prologue-box').addClass('prologue-hidden');
    }
    else if (data.action === "showDialogue") {
        $('#dialogue-speaker').text(data.speaker || 'ELIAS (SCHLEUSER)');
        $('#dialogue-text').text(`"${data.text || ''}"`);
        $('#dialogue-box').removeClass('dialogue-hidden');
    }
    else if (data.action === "hideDialogue") {
        $('#dialogue-box').addClass('dialogue-hidden');
    }
    else if (data.action === "showBanner") {
        if (bannerTimeout) clearTimeout(bannerTimeout);
        
        $('#banner-title').text(data.title || '');
        $('#banner-subtitle').text(data.subtitle || '');
        
        if (data.badge) {
            $('#banner-badge').html(`<i class="${data.icon || 'fa-solid fa-triangle-exclamation'}"></i> ${data.badge}`);
        }

        if (data.theme === 'red') {
            $('#story-banner').css({
                'border-top-color': '#ef4444',
                'box-shadow': '0 15px 40px rgba(0, 0, 0, 0.6), 0 0 25px rgba(239, 68, 68, 0.4)'
            });
            $('#banner-badge').css({
                'background': 'rgba(239, 68, 68, 0.2)',
                'border-color': 'rgba(239, 68, 68, 0.4)',
                'color': '#fca5a5'
            });
        } else if (data.theme === 'green') {
            $('#story-banner').css({
                'border-top-color': '#10b981',
                'box-shadow': '0 15px 40px rgba(0, 0, 0, 0.6), 0 0 25px rgba(16, 185, 129, 0.4)'
            });
            $('#banner-badge').css({
                'background': 'rgba(16, 185, 129, 0.2)',
                'border-color': 'rgba(16, 185, 129, 0.4)',
                'color': '#6ee7b7'
            });
        } else if (data.theme === 'blue') {
            $('#story-banner').css({
                'border-top-color': '#3b82f6',
                'box-shadow': '0 15px 40px rgba(0, 0, 0, 0.6), 0 0 25px rgba(59, 130, 246, 0.4)'
            });
            $('#banner-badge').css({
                'background': 'rgba(59, 130, 246, 0.2)',
                'border-color': 'rgba(59, 130, 246, 0.4)',
                'color': '#93c5fd'
            });
        }

        $('#story-banner').removeClass('banner-hidden');

        bannerTimeout = setTimeout(function() {
            $('#story-banner').addClass('banner-hidden');
        }, data.duration || 7000);
    } 
    else if (data.action === "hideBanner") {
        if (bannerTimeout) clearTimeout(bannerTimeout);
        $('#story-banner').addClass('banner-hidden');
    }
    else if (data.action === "showPrompt") {
        $('.key-badge').text(data.key || 'E');
        $('#prompt-text').text(data.text || '');
        $('#prompt-box').removeClass('prompt-hidden');
    }
    else if (data.action === "hidePrompt") {
        $('#prompt-box').addClass('prompt-hidden');
    }
    else if (data.action === "startProgress") {
        if (progressInterval) clearInterval(progressInterval);
        
        let label = data.label || 'Verarbeite...';
        let duration = data.duration || 3000;
        let startTime = Date.now();

        $('#progress-label').text(label);
        $('#progress-percent').text('0%');
        $('#progress-fill').css('width', '0%');
        $('#progress-box').removeClass('progress-hidden');

        progressInterval = setInterval(function() {
            let elapsed = Date.now() - startTime;
            let progress = Math.min(100, Math.floor((elapsed / duration) * 100));

            $('#progress-percent').text(progress + '%');
            $('#progress-fill').css('width', progress + '%');

            if (progress >= 100) {
                clearInterval(progressInterval);
                setTimeout(function() {
                    $('#progress-box').addClass('progress-hidden');
                    $.post('https://bw_illegal_entry/progressComplete', JSON.stringify({}));
                }, 200);
            }
        }, 30);
    }
    else if (data.action === "hideProgress") {
        if (progressInterval) clearInterval(progressInterval);
        $('#progress-box').addClass('progress-hidden');
    }
    else if (data.action === "showFakeIDModal") {
        $('#fake-firstname').val('');
        $('#fake-lastname').val('');
        $('#fake-dob').val('');
        $('#fake-nationality').val('GERMAN');
        $('#fake-id-modal').removeClass('modal-hidden');
    }
    else if (data.action === "hideFakeIDModal") {
        $('#fake-id-modal').addClass('modal-hidden');
    }
});

$('#btn-fake-cancel').on('click', function() {
    $('#fake-id-modal').addClass('modal-hidden');
    $.post('https://bw_illegal_entry/closeFakeIDModal', JSON.stringify({}));
});

$('#fake-id-form').on('submit', function(e) {
    e.preventDefault();
    let firstname = $('#fake-firstname').val().trim();
    let lastname = $('#fake-lastname').val().trim();
    let birthdate = $('#fake-dob').val().trim();
    let sex = $('#fake-sex').val();
    let nationality = $('#fake-nationality').val().trim() || 'GERMAN';

    if (!firstname || !lastname || !birthdate) return;

    $('#fake-id-modal').addClass('modal-hidden');
    $.post('https://bw_illegal_entry/submitFakeID', JSON.stringify({
        firstname: firstname,
        lastname: lastname,
        birthdate: birthdate,
        sex: sex,
        nationality: nationality
    }));
});
