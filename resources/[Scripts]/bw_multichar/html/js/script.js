let charactersData = [];
let selectedCharId = null;
let maxCharacters = 1;

window.addEventListener('message', function(event) {
    let data = event.data;
    
    if (data.action === "openUI") {
        charactersData = data.characters || [];
        maxCharacters = data.maxChars || 1;
        
        if (data.nationalities && data.nationalities.length > 0) {
            let natHtml = '';
            data.nationalities.forEach(function(nat) {
                let selected = (nat === 'German' || nat === 'Deutsch') ? 'selected' : '';
                natHtml += `<option value="${nat}" ${selected}>${nat}</option>`;
            });
            $('#create-nationality').html(natHtml);
        }
        
        $('#app').fadeIn(500);
        buildCharacterList();
    }
});

function formatMoney(amount) {
    return '$' + amount.toLocaleString('en-US');
}

function selectCharacter(index) {
    if (selectedCharId !== index) {
        $.post('https://bw_multichar/playSound', JSON.stringify({ sound: "NAV_LEFT_RIGHT" }));
    }
    $('.char-card').removeClass('active');
    $(`#char-${index}`).addClass('active');
    selectedCharId = index;
    
    const char = charactersData[index];
    if (char) {
        // Show info
        $('#info-name').text(`${char.charinfo.firstname} ${char.charinfo.lastname}`);
        $('#info-dob').text(char.charinfo.birthdate);
        $('#info-job').text(`${char.job.label} - ${char.job.grade.name}`);
        $('#info-cash').text(formatMoney(char.money.cash));
        $('#info-bank').text(formatMoney(char.money.bank));
        $('#info-phone').text(char.charinfo.phone);
        $('#info-nationality').text(char.charinfo.nationality);
        
        let playtimeMinutes = char.metadata?.playtime || 0;
        if (playtimeMinutes < 60) {
            $('#info-playtime').text(`${playtimeMinutes} Minuten`);
        } else {
            let playtimeHours = Math.floor(playtimeMinutes / 60);
            $('#info-playtime').text(`${playtimeHours} Stunden`);
        }
        
        let gang = (char.gang?.label && char.gang.name !== 'none') ? `${char.gang.label} - ${char.gang.grade.name}` : 'Keine';
        $('#info-gang').text(gang);
        
        let status = "Gesund";
        if (char.metadata?.isdead) status = "Im Koma";
        else if (char.metadata?.injail > 0) status = "Im Gefängnis";
        $('#info-status').text(status);
        
        $('#info-panel').addClass('visible');
        $('#actions-panel').addClass('visible');
        
        // Tell lua to preview this ped
        $.post('https://bw_multichar/previewPed', JSON.stringify({
            citizenid: char.citizenid,
            coords: char.position
        }));
    } else {
        // It's a new character slot: preview default ped in interior shell
        $('#info-panel').removeClass('visible');
        $('#actions-panel').removeClass('visible');
        $.post('https://bw_multichar/previewPed', JSON.stringify({
            citizenid: null,
            coords: null
        }));
        openCreationModal(index);
    }
}

function buildCharacterList() {
    let html = '';
    
    for (let i = 0; i < maxCharacters; i++) {
        let char = charactersData[i];
        
        if (char) {
            html += `
                <div class="char-card" id="char-${i}" onclick="selectCharacter(${i})">
                    <div class="char-icon"><i class="fa-solid fa-user"></i></div>
                    <div class="char-details">
                        <h3>${char.charinfo.firstname} ${char.charinfo.lastname}</h3>
                        <p>${char.citizenid}</p>
                    </div>
                </div>
            `;
        } else {
            html += `
                <div class="char-card" id="char-${i}" onclick="selectCharacter(${i})">
                    <div class="char-icon"><i class="fa-solid fa-plus"></i></div>
                    <div class="char-details">
                        <h3>Leerer Slot</h3>
                        <p>Neuen Charakter erstellen</p>
                    </div>
                </div>
            `;
        }
    }
    
    $('#character-list').html(html);
    
    // Auto select first
    if (charactersData.length > 0) {
        selectCharacter(0);
    } else {
        $('#info-panel').removeClass('visible');
        $('#actions-panel').removeClass('visible');
    }
}

// Action Buttons
$('.btn').mouseenter(function() {
    $.post('https://bw_multichar/playSound', JSON.stringify({ sound: "NAV_UP_DOWN" }));
});

$('#btn-play').click(function() {
    $.post('https://bw_multichar/playSound', JSON.stringify({ sound: "SELECT" }));
    if (selectedCharId !== null && charactersData[selectedCharId]) {
        $('#app').fadeOut(500);
        $.post('https://bw_multichar/selectCharacter', JSON.stringify({
            citizenid: charactersData[selectedCharId].citizenid
        }));
    }
});

// Creation & Entry Modal Flow
let pendingCreationData = null;

function showModal(modalSelector) {
    $('.modal').removeClass('active');
    $(modalSelector).addClass('active');
    if (modalSelector === '#entry-modal') {
        $('body').addClass('entry-modal-open');
    } else {
        $('body').removeClass('entry-modal-open');
    }
}

function closeModal(modalSelector) {
    $(modalSelector).removeClass('active');
    $('body').removeClass('entry-modal-open');
}

function openCreationModal(index) {
    $.post('https://bw_multichar/playSound', JSON.stringify({ sound: "SELECT" }));
    $('#create-cid').val(index + 1); // cid is 1-indexed in qbx
    showModal('#creation-modal');
}

$('#btn-cancel-create').click(function() {
    $.post('https://bw_multichar/playSound', JSON.stringify({ sound: "BACK" }));
    closeModal('#creation-modal');
});

$('#btn-delete').click(function() {
    $.post('https://bw_multichar/playSound', JSON.stringify({ sound: "SELECT" }));
    if (selectedCharId !== null && charactersData[selectedCharId]) {
        let char = charactersData[selectedCharId];
        let fullName = char.charinfo.firstname + ' ' + char.charinfo.lastname;
        $('#delete-char-name').text(fullName);
        $('#delete-confirm-name').val('');
        $('#btn-confirm-delete').prop('disabled', true);
        showModal('#delete-modal');
        
        // Track the full name to validate
        $('#delete-confirm-name').off('input').on('input', function() {
            if ($(this).val().toLowerCase() === fullName.toLowerCase()) {
                $('#btn-confirm-delete').prop('disabled', false);
            } else {
                $('#btn-confirm-delete').prop('disabled', true);
            }
        });
    }
});

$('#btn-cancel-delete').click(function() {
    $.post('https://bw_multichar/playSound', JSON.stringify({ sound: "BACK" }));
    closeModal('#delete-modal');
});

$('#delete-form').submit(function(e) {
    e.preventDefault();
    $.post('https://bw_multichar/playSound', JSON.stringify({ sound: "SELECT" }));
    
    closeModal('#delete-modal');
    
    $.post('https://bw_multichar/deleteCharacter', JSON.stringify({
        citizenid: charactersData[selectedCharId].citizenid
    }), function(data) {
        if(data.status === 'success') {
            $('#info-panel').removeClass('visible');
            $('#actions-panel').removeClass('visible');
        }
    });
});

$('#btn-quit').click(function() {
    $.post('https://bw_multichar/playSound', JSON.stringify({ sound: "SELECT" }));
    $.post('https://bw_multichar/quitGame', JSON.stringify({}));
});

$('#creation-form').submit(function(e) {
    e.preventDefault();
    $.post('https://bw_multichar/playSound', JSON.stringify({ sound: "SELECT" }));
    
    pendingCreationData = {
        firstname: $('#create-firstname').val(),
        lastname: $('#create-lastname').val(),
        nationality: $('#create-nationality').val(),
        birthdate: $('#create-dob').val(),
        gender: $('#create-gender').val(),
        cid: parseInt($('#create-cid').val())
    };
    
    showModal('#entry-modal');
});

$('#btn-back-to-form').click(function() {
    $.post('https://bw_multichar/playSound', JSON.stringify({ sound: "BACK" }));
    showModal('#creation-modal');
});

function confirmCreation(type) {
    if (!pendingCreationData) return;
    $.post('https://bw_multichar/playSound', JSON.stringify({ sound: "SELECT" }));
    
    pendingCreationData.entryType = type;
    
    closeModal('#entry-modal');
    $('#app').fadeOut(500);
    
    $.post('https://bw_multichar/createCharacter', JSON.stringify(pendingCreationData));
    pendingCreationData = null;
}
