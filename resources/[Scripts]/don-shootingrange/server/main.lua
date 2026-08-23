-- Copyright © 2022, Hulieo Anderson

local duff = duff
local bridge, check_version, kdtree, math, require = duff.bridge, duff.checkversion, duff.kdtree, duff.math, duff.package.require
---@module 'shootingrange.shared.config'
local config = require 'shared.config'
local DEBUG_MODE <const> = config.DebugMode
local LOCATIONS <const> = config.Locations
local NOTIFY = config.Notify
---@module 'shootingrange.server.config'
local server_config = require 'server.config'
local ANSWERS <const> = server_config.Answers
local DISCORD <const> = server_config.DiscordLogs
local LOGS_ENABLED <const> = DISCORD.enabled
local COLOUR <const> = DISCORD.colour
local IMAGE <const> = DISCORD.image
local WEBHOOK <const> = DISCORD.webhook
local FEES <const> = server_config.Fee
local USE_CASH <const> = FEES.cash
local TEST_FEES <const> = FEES.Tests
local KICK <const> = server_config.Kick
local SCORES <const> = server_config.Score
local LICENSING <const> = server_config.Licensing
local CHECK_WAIVER <const> = server_config.Waiver
local RES_NAME <const> = GetCurrentResourceName()
local t = duff.locale.translate
local Answered = {}
local tree = not DEBUG_MODE and kdtree.fromfile('shared.kdtree') or nil

-------------------------------- FUNCTIONS --------------------------------

---@param text string
local function debug_print(text)
  if not DEBUG_MODE then return end
  print('^3[don^7-^3shootingrange]^7 - '..text)
end

---@param time integer
---@return string
local function convert_old_date(time)
  local date = os.date('%Y-%m-%d %H:%M:%S', time / 1000)
  return date or os.date('%Y-%m-%d %H:%M:%S') --[[@as string]]
end

---@return {identifier: string, name: string, test: string, score: number, accuracy: number, license: string, waiver: number, date: string}[] data
local function pull_db()
  local old_data = MySQL.query.await('SELECT * FROM `don_shootingrange`')
  local new_data = {}
  for i = 1, #old_data do
    local data = old_data[i]
    if data then
      new_data[#new_data + 1] = {
        identifier = data.identifier,
        name = data.name,
        test = data.test:lower(),
        score = tonumber(data.score),
        accuracy = tonumber(data.hitPercent),
        license = data.license,
        waiver = data.waiver,
        date = convert_old_date(math.floor(data.date))
      }
      debug_print('Pulled data for '..data.name..' ('..data.identifier..')')
    end
  end
  return new_data
end

local function create_db()
  MySQL.ready(function()
    MySQL.rawExecute([=[
      CREATE TABLE IF NOT EXISTS `don_shootingrange` (
      `id` INT NOT NULL AUTO_INCREMENT,
      `identifier` VARCHAR(255) NOT NULL,
      `name` VARCHAR(255) NOT NULL,
      `test` VARCHAR(50) NOT NULL,
      `score` DEC(11,2),
      `accuracy` INT(11),
      `license` VARCHAR(50) NOT NULL,
      `date` DATETIME NOT NULL,
      PRIMARY KEY (`id`),
      KEY (`identifier`));
    ]=])
  end)
end

---@param identifier string
---@param name string
---@param test string
---@param score number
---@param acc number
---@param license string
---@param date string
---@return string message
local function insert_player_score(identifier, name, test, score, acc, license, date)
  local is_license = license ~= 'none'
  MySQL.update('INSERT INTO `don_shootingrange` (`identifier`, `name`, `test`, `score`, `accuracy`, `license`, `date`) VALUES (?, ?, ?, ?, ?, ?, ?)', {identifier, name, test, score, acc, license, date})
  debug_print('New score inserted for '..name..' ('..identifier..') - '..score)
  return is_license and t('success.license_score', {license = license, score = string.format('%.2f', score)}) or t('success.new_score', {score = string.format('%.2f', score)})
end

local function update_db()
  local old_data = pull_db()
  MySQL.update('DROP TABLE `don_shootingrange`')
  create_db()
  Wait(100)
  for i = 1, #old_data do
    local data = old_data[i]
    if data and data.score then
      local id = data.identifier
      local waiver = data.waiver
      insert_player_score(id, data.name, data.test, data.score, data.accuracy, data.license, data.date)
      if not GetResourceKvpString('ShootingRange:'..id..':waiver') and waiver == 1 then
        SetResourceKvpNoSync('ShootingRange:'..id..':waiver', 'true')
        debug_print('Waiver completed for '..data.name..' ('..id..')')
      end
    end
  end
end

---@param version string
---@return ({[string]: unknown}|false)? data
local function check_db(version)
  local success, result = pcall(MySQL.query.await, 'SELECT * FROM `don_shootingrange` LIMIT 1')
  if success then
    if result?[1] then
      if result[1].waiver then
        debug_print(version..' - ^1Database is outdated^7!')
        update_db()
        return
      end
    end
    debug_print(version..' - ^2Database is ready^7!')
  else
    debug_print(version..' - ^1Database is not ready^7!')
  end
  return success and result?[1]
end

---@param resource string
local function init_script(resource)
  if resource ~= RES_NAME then return end
  if resource ~= 'don-shootingrange' and resource ~= 'shootingrange' then print('^3[don^7-^3shootingrange]^7 - ^1Resource Name Invalid^7: '..resource) return StopResource(resource) end
  if DEBUG_MODE then
    debug_print('Building KD-Tree...')
    local points = {}
    for i = 1, #LOCATIONS do
      local location = LOCATIONS[i]
      local coords = location.coords
      points[i] = {coords.x, coords.y, coords.z, location = i}
    end
    tree = kdtree.build(points)
    tree:tofile('shared.kdtree')
    debug_print('KD-Tree Built, Please Refresh Resource List & Restart '..RES_NAME..'!')
  end
  SetTimeout(2000, function()
    local version = GetResourceMetadata(RES_NAME, 'version', 0)
    check_version(resource, version, 'donhulieo', 'don-shootingrange')
    version = version:match('(%d+%.%d+)'):gsub('(%d+)%.(%d+)', 'v^4%1^7.^4%2^7')
    if not check_db(version) then
      create_db()
      Wait(500)
      check_db(version)
    end
    print('^3[don^7-^3shootingrange]^7 - '..version..' - Debug Mode '..(DEBUG_MODE and '^2Enabled' or '^1Disabled')..'!^7')
  end)
end

---@param resource string
local function deinit_script(resource)
  if RES_NAME ~= resource then return end
  for i = 1, #LOCATIONS do
    for j = 1, #LOCATIONS[i]['Ranges']['Positions'] do GlobalState:set('range:'..i..':'..j, nil, true) end
  end
  Answered = {}
end

---@param tbl any[]
---@return integer
local function get_tbl_length(tbl)
  for i = 1, #tbl do
    if not tbl[i] then return i - 1 end
  end
  return #tbl
end

---@param player string|integer
local function complete_waiver(player)
  local src = player or source
  if not bridge.getplayer(src) then return end
  local identifier = bridge.getidentifier(src)
  SetResourceKvpNoSync('ShootingRange:'..identifier..':waiver', 'true')
  debug_print('Waiver completed for '..bridge.getplayername(src)..' ('..identifier..')')
end

---@param message string
local function log_to_discord(message)
  if not LOGS_ENABLED then return end
  local data = {
    ['title'] = t('logs.title'),
    ['color'] = COLOUR,
    ['description'] = message,
    ['footer'] = {
      ['text'] = os.date('%c')
    },
    ['author'] = {
      ['name'] = RES_NAME,
      ['icon_url'] = IMAGE
    }
  }
  PerformHttpRequest(WEBHOOK, function() end, 'POST', json.encode({username = t('logs.title'), embeds = {data}}), {['Content-Type'] = 'application/json'})
end

local function grant_license(license)
  if not license then return end
  local src = source
  local Player = bridge.getplayer(src)
  if not Player then return end
  local PlayerData = Player.PlayerData
  local licenses = PlayerData.metadata['licences']
  if license[license] then return end
  licenses[license] = true
  Player.Functions.SetMetaData('licences', licenses)
  Wait(2000)
  NOTIFY(src, t('success.head_to_hall', {license = license}), 'success', 3500)
  log_to_discord(t('logs.completed_test', {playername = bridge.getplayername(src), identifier = bridge.getidentifier(src), playerid = src, license = license}))
  debug_print('License granted to '..bridge.getplayername(src)..' ('..bridge.getidentifier(src)..') - '..license)
end

---@param args {question: string, answer: string, type: string, license: string}
local function check_answer(args)
  local src = source
  if not bridge.getplayer(src) or not args then return end
  local question, answer, test_type, license = args.question, args.answer, args.type, args.license
  local menu_type = test_type == 'waiver' and 'Waiver' or 'License'
  local identifier = bridge.getidentifier(src)
  if not Answered[identifier] then Answered[identifier] = {} end
  if not Answered[identifier][menu_type] then Answered[identifier][menu_type] = {} end
  Answered[identifier][menu_type][question] = answer
  debug_print('Answered question '..question..' for '..bridge.getplayername(src)..' ('..identifier..')')
  if get_tbl_length(Answered[identifier][menu_type]) == #ANSWERS[menu_type] then
    local correct = true
    for i = 1, #ANSWERS[menu_type] do
      if ANSWERS[menu_type][i] ~= Answered[identifier][menu_type][i] then
        correct = false
        break
      end
    end
    if correct then
      debug_print('All questions answered correctly for '..bridge.getplayername(src)..' ('..identifier..')')
      if test_type == 'waiver' then
        NOTIFY(src, t('success.passed_waiver'), 'success')
        complete_waiver(src)
      elseif test_type == 'license' then
        NOTIFY(src, t('success.passed_license', {license = license}), 'success')
        grant_license(license)
      end
    else
      debug_print('Failed '..test_type..' test for '..bridge.getplayername(src)..' ('..identifier..')')
      NOTIFY(src, t('error.failed_'..test_type), 'error')
    end
    Answered[identifier][menu_type] = nil
  else
    TriggerClientEvent('shootingrange:client:Open'..menu_type..'Questions', src, true, license)
  end
end

---@param location integer
---@param key integer
---@param identifier string
---@param reserve boolean
local function reserve_range(location, key, identifier, reserve)
  if not LOCATIONS[location] then return end
  local src = source
  if identifier ~= bridge.getidentifier(src) then return end
  GlobalState:set('range:'..location..':'..key, reserve and identifier or nil, true)
  if not reserve then GlobalState:set('range:'..location..':'..key..':last', identifier, true) end
  debug_print((reserve and 'Reserved' or 'Unreserved')..' range '..key..' at location '..location..' for '..bridge.getplayername(src)..' ('..identifier..')')
end

---@param test string|integer
---@return string
local function get_test_name(test)
  return type(test) ~= 'string' and t('menu.tests.subs.types.'..test):lower() or test:lower()
end

---@param args {test: string, dur: string}
local function get_highscores(args)
  local src = source
  if not bridge.getplayer(src) or not args then return end
  local result = {}
  local query = args.test and 'SELECT * FROM `don_shootingrange` WHERE `test` = ? ORDER BY `score` DESC LIMIT 10' or
  args.dur and (args.dur ~= 'all' and 'SELECT * FROM `don_shootingrange` WHERE `date` > ? ORDER BY `score` DESC LIMIT 10' or 'SELECT * FROM `don_shootingrange` ORDER BY `score` DESC LIMIT 10') or
  'SELECT * FROM `don_shootingrange` WHERE `identifier` = ? ORDER BY `score` DESC LIMIT 10'
  local params = args.test and {get_test_name(args.test)} or args.dur and (args.dur ~= 'all' and {os.date('%Y-%m-%d', os.time() - (args.dur == 'day' and 86400 or args.dur == 'week' and 604800 or 2419200))} or {}) or {bridge.getidentifier(src)}
  local data = MySQL.query.await(query, params)
  if data and data[1] then
    for i = 1, #data do
      local test_data = data[i] ---@cast test_data -?
      if args.test or args.dur then
        local id = test_data.identifier
        if not result[id] or result[id].score < tonumber(test_data.score) then
          result[id] = {
            name = test_data.name,
            test = test_data.test,
            score = tonumber(test_data.score),
            acc = tonumber(test_data.accuracy),
            license = test_data.license,
            date = test_data.date,
          }
        end
      else
        result[i] = {
          name = test_data.name,
          test = test_data.test,
          score = tonumber(test_data.score),
          acc = tonumber(test_data.accuracy),
          license = test_data.license,
          date = test_data.date,
        }
      end
    end
    table.sort(result, function(a, b) return a.score > b.score end)
  end
  TriggerClientEvent('shootingrange:client:ReceiveScores', src, result)
end

---@return {Scores: {name: string, label: string, weight: number, usable: boolean, unique: boolean}[], Fee: {enable: boolean, cash: boolean, Tests: integer[]}, Licensing: {name: string, label: string, weight: number, usable: boolean, unique: boolean}[], Waiver: {question: string, answer: string}[]}
local function get_server_config_cb()
  return {Scores = SCORES, Fee = FEES, Licensing = LICENSING, Waiver = CHECK_WAIVER}
end

---@param player string|integer
---@param model string
---@param coords vector3
---@param rotation vector3
---@return integer? object
local function create_object_cb(player, model, coords, rotation)
  local src = player or source
  if not bridge.getplayer(src) then return end
  local obj = CreateObject(model, coords.x, coords.y, coords.z - 3.0, true, true, false)
  repeat Wait(100) until DoesEntityExist(obj)
  Entity(obj).state:set('init', true, true)
  SetEntityRotation(obj, rotation.x, rotation.y, rotation.z, 2, false)
  SetEntityIgnoreRequestControlFilter(obj, true)
  return NetworkGetNetworkIdFromEntity(obj)
end

---@param coords vector3
---@param radius number?
---@return integer, number
local function get_closest_range(coords, radius)
  local closest, dist = -1, radius or math.huge
  for i = 1, #LOCATIONS do
    local location = LOCATIONS[i]
    local distance = #(coords - vector3(location.coords.x, location.coords.y, location.coords.z))
    if distance < dist then
      closest, dist = i, distance
    end
  end
  return closest, dist
end

---@param player string|integer
---@param location integer
---@param key integer?
---@param last boolean?
---@return boolean?, integer?
local function is_player_using_range(player, location, key, last)
  local identifier = bridge.getidentifier(player)
  if not LOCATIONS[location] then return end
  local index = key and (not last and 'range:'..location..':'..key or 'range:'..location..':'..key..':last') or 'range:'..location..':'
  if key then return GlobalState[index] == identifier, key end
  for i = 1, #LOCATIONS[location]['Ranges']['Positions'] do
    if GlobalState[index..i..(last and ':last' or '')] == identifier then return true, i end
  end
end

---@param player string? Player source
local function exploit_ban(player)
  local src = player or source
  local name = bridge.getplayername(src)
  local log_msg = t('logs.exploit_kick', {playername = name, identifier = bridge.getidentifier(src), playerid = src})
  debug_print(log_msg)
  if LOGS_ENABLED then log_to_discord(log_msg) end
  DropPlayer(src, KICK.message)
end

local function check_object_cb(player)
  local src = player or source
  if not bridge.getplayer(src) then return end
  local ped = GetPlayerPed(src)
  local coords = GetEntityCoords(ped)
  local closest, _ = get_closest_range(coords)
  local location = LOCATIONS[closest]
  local range = location['Ranges']
  local is_using, index = is_player_using_range(src, closest)
  if not is_using then exploit_ban(src); TriggerClientEvent('shootingrange:client:ClearRange', src, closest, index, false) end
  local range_data = range['Positions'][index]
  local range_coords = range_data.center
  local length = (range['Types'][range_data.type].length / 2) + KICK.distance
  if #(coords - range_coords) > length then exploit_ban(src) end
end

---@param player string
---@param item string
---@return {name: string, label: string, weight: number, usable: boolean, unique: boolean}? item_data
local function get_item_data_cb(player, item)
  local src = player or source
  if not item or not bridge.getplayer(src) then return end
  return bridge.getitem(item)
end

---@param player string
---@return {name: string, label: string, weight: number, usable: boolean, unique: boolean}[]? weapons
local function get_player_weapons_cb(player)
  local src = player or source
  if not bridge.getplayer(src) then return end
  local items = bridge.getplayeritems(src)
  local weapons = {}
  for name in pairs(items) do
    if name:find('weapon_', 1, true) then weapons[#weapons + 1] = name end
  end
  return weapons
end

---@param player string
---@param question integer
---@param test string
---@return boolean?
local function has_player_answered_question_cb(player, question, test)
  local src = player or source
  if not bridge.getplayer(src) then return end
  local identifier = bridge.getidentifier(src)
  local menu_type = test == 'waiver' and 'Waiver' or 'License'
  if not Answered[identifier] then return end
  if not Answered[identifier][menu_type] then return end
  return Answered[identifier][menu_type][question]
end

---@param player string
---@return boolean?
local function does_player_have_record_cb(player)
  local src = player or source
  local Player = bridge.getplayer(src)
  if not Player then return end
  local recordTable = Player.PlayerData.metadata['criminalrecord']
  return recordTable['hasRecord']
end

---@param player string
---@return boolean
local function has_player_completed_waiver_cb(player)
  local src = player or source
  return GetResourceKvpString('ShootingRange:'..bridge.getidentifier(src)..':waiver') == 'true'
end

---@param player string
---@return boolean?
local function does_player_have_license_cb(player, license)
  local src = player or source
  local Player = bridge.getplayer(src)
  if not Player then return end
  local licenses = Player.PlayerData.metadata['licences']
  return licenses[license]
end

---@param player string
---@param test_type integer
---@return boolean?
local function does_player_have_funds_cb(player, test_type)
  local src = player or source
  if not bridge.getplayer(src) then return end
  local money_type = USE_CASH and 'cash' or 'bank'
  local cost = TEST_FEES[type(test_type) == 'string' and -1 or test_type]
  return bridge.removeplayermoney(src, money_type, cost)
end

---@param player string
---@param identifier string
---@param test string
---@param old_score number
---@param score number
---@param acc number
---@param license string
---@param date string
---@return string message
local function update_player_score(player, identifier, test, old_score, score, acc, license, date)
  local src = player or source
  local is_license = license ~= 'none'
  local query = license == 'none' and 'UPDATE `don_shootingrange` SET `score` = ?, `accuracy` = ?, `license` = ?, `date` = ? WHERE `identifier` = ? AND `test` = ?' or
  'UPDATE `don_shootingrange` SET `score` = ?, `accuracy` = ?, `date` = ? WHERE `identifier` = ? AND `license` = ?'
  local params = license == 'none' and {score, acc, license, date, identifier, test} or {score, acc, date, identifier, license}
  MySQL.update(query, params)
  debug_print('Score updated for '..bridge.getplayername(src)..' ('..identifier..') - '..score)
  return is_license and t('success.license_score', {license = license, score = string.format('%.2f', score)}) or t('success.highscore', {old_score = old_score, score = string.format('%.2f', score)})
end

---@param player string
---@param test string
---@param score number
---@param acc number
---@param license string
---@return boolean?, string?
local function save_score_cb(player, test, score, acc, license)
  local src = player or source
  if not bridge.getplayer(src) then return end
  if not is_player_using_range(src, get_closest_range(GetEntityCoords(GetPlayerPed(src))), nil, true) then return end
  local id = bridge.getidentifier(src)
  local name = bridge.getplayername(src)
  local date = os.date('%Y-%m-%d %H:%M:%S') --[[@as string]]
  local query = license == 'none' and 'SELECT * FROM `don_shootingrange` WHERE `identifier` = ? AND `test` = ?' or 'SELECT * FROM `don_shootingrange` WHERE `identifier` = ? AND `license` = ?'
  local test_name = get_test_name(test)
  local data = MySQL.query.await(query, {id, license == 'none' and test_name or license})?[1]
  debug_print('Saving score for '..name..' ('..id..') - '..score)
  if data then
    data.score = tonumber(data.score) or 0
    score = tonumber(score) or 0
    local updated = false
    local message = ''
    if score > data.score then
      message, updated = update_player_score(src, id, test_name, data.score, score, acc, license, date), true
    else
      message = t('error.not_highscore', {old_score = data.score, score = string.format('%.2f', score)})
    end
    return updated, message
  end
  return true, insert_player_score(id, name, test_name, score, acc, license, date)
end

-------------------------------- EVENTS --------------------------------
AddEventHandler('onResourceStart', init_script)
AddEventHandler('onResourceStop', deinit_script)

RegisterServerEvent('shootingrange:server:AnswerQuestion', check_answer)
RegisterServerEvent('shootingrange:server:CompleteWaiver', complete_waiver)
RegisterServerEvent('shootingrange:server:ReserveRange', reserve_range)
RegisterServerEvent('shootingrange:server:GrantLicense', grant_license)
RegisterServerEvent('shootingrange:server:GetHighscores', get_highscores)
-------------------------------- CALLBACKS --------------------------------
bridge.createcallback('shootingrange:server:GetServerConfig', get_server_config_cb)
bridge.createcallback('shootingrange:server:CreateObject', create_object_cb)
bridge.createcallback('shootingrange:server:CheckObject', check_object_cb)
bridge.createcallback('shootingrange:server:GetItemData', get_item_data_cb)
bridge.createcallback('shootingrange:server:GetPlayerWeapons', get_player_weapons_cb)
bridge.createcallback('shootingrange:server:CheckQuestion', has_player_answered_question_cb)
bridge.createcallback('shootingrange:server:CheckRecord', does_player_have_record_cb)
bridge.createcallback('shootingrange:server:CheckWaiver', has_player_completed_waiver_cb)
bridge.createcallback('shootingrange:server:CheckLicense', does_player_have_license_cb)
bridge.createcallback('shootingrange:server:CheckFunds', does_player_have_funds_cb)
bridge.createcallback('shootingrange:server:SaveScore', save_score_cb)
