import { fetchNui } from './fetchNui.js';
import { Global } from '../../lang/global.js';
import config from './config.js';

/**
 * Get element by id
 * @param id {string}
 **/
const getElementById = (id) => document.getElementById(id);

/**
 * Set visibility
 * @param visibility {string}
 **/
const setVisibility = (visibility) => getElementById('um-idcard').style.visibility = visibility;

/**
 * Set visibility of badge
 * @param badge {string|Object|null}
 **/
const setBadgeVisibility = (badge) => {
  const badgeElement = getElementById('badge');
  if (!badge || badge === 'none') {
    badgeElement.style.display = 'none';
    return;
  }
  getElementById('badgeimg').src = `badges/${badge.img}.png`;
  getElementById('badgegrade').textContent = badge.grade;
  badgeElement.style.display = 'flex';
};

const closeFunction = () => {
  getElementById('um-idcard').classList.remove('animate__animated', 'animate__fadeInLeft', 'animate__faster');
  setVisibility('hidden');
  setBadgeVisibility('none');
  fetchNui('closeIdCard');
};

/**
 * Open id card
 * @param playerData {Object}
 **/
const openIdCard = (playerData) => {
  const license = (config && config.licenses && config.licenses[playerData.cardtype]) || { header: 'Personalausweis' };
  const elements = {
    lastname: playerData.lastname || '',
    name: playerData.firstname || '',
    sign: `${playerData.firstname || ''} ${playerData.lastname || ''}`,
    dob: playerData.birthdate || '',
    sex: playerData.sex || '',
    nationality: playerData.nationality || '',
    cardtype: license.header || 'Personalausweis',
    citizenid: playerData.citizenid || '',
  };

  if (playerData.cardtype === 'driver_license') {
    getElementById('um-idcard').classList.add('driver-license-card');
    getElementById('um-idcard').classList.remove('german-id-card');
    getElementById('class-item').style.display = 'block';
    getElementById('licenses_list').textContent = playerData.type || 'B';
    getElementById('um-idcard').querySelector('.header').style.display = 'none';
    getElementById('card-flag').style.display = 'none';
  } else if (playerData.cardtype === 'id_card' || playerData.cardtype === 'fake_id') {
    getElementById('um-idcard').classList.add('german-id-card');
    getElementById('um-idcard').classList.remove('driver-license-card');
    if (playerData.cardtype === 'fake_id') {
      getElementById('um-idcard').classList.add('is-fake');
    } else {
      getElementById('um-idcard').classList.remove('is-fake');
    }
    getElementById('class-item').style.display = 'none';
    getElementById('um-idcard').querySelector('.header').style.display = 'none';
    getElementById('card-flag').style.display = 'none';
  } else {
    getElementById('um-idcard').classList.remove('driver-license-card', 'german-id-card');
    getElementById('class-item').style.display = 'none';
    getElementById('um-idcard').querySelector('.header').style.display = 'flex';
    getElementById('card-flag').style.display = 'block';
  }

  Object.entries(elements).forEach(([key, value]) => {
    getElementById(key).textContent = value;
  });

  getElementById('mugshot').src = playerData.mugShot;
  getElementById('smallmugshot').src = playerData.mugShot;
  getElementById('um-idcard').style.backgroundImage = `url(${license.backgroundImage})`;
  getElementById('um-idcard').style.backgroundColor = license.background;
  getElementById('um-idcard').classList.add('animate__animated', 'animate__fadeInLeft', 'animate__faster');
  setBadgeVisibility(playerData.badge);
  setVisibility('visible');
  autoClose();
};

const autoClose = () => {
  if (!config.idCardSettings.autoClose.status) return;
  setTimeout(closeFunction, config.idCardSettings.autoClose.time);
};

window.addEventListener('message', (event) => {
  const { type, playerData, configData } = event.data;
  if (type === 'playerData') {
    openIdCard(playerData);
  } else if (type === 'configData') {
    Object.assign(config, configData);
  }
});

window.addEventListener('load', () => {
  Object.entries(Global).forEach(([key, value]) => {
    getElementById(key).textContent = value;
  });
});

document.addEventListener('keydown', (e) => {
  if (e.key !== config.idCardSettings.closeKey) return;
  closeFunction();
});
