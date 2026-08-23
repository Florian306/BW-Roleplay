-- Copyright © 2022, Hulieo Anderson

_FEES = {}
_LICENSE_TESTS, _CHECK_WAIVER = false, false
local duff, Citizen = duff, Citizen
local iblips = exports.iblips
local await, blips, bridge, kdtree, locale, math, pools, require, scaleform, streaming = duff.await, duff.blips, duff.bridge, duff.kdtree, duff.locale, duff.math, duff.pools, duff.package.require, duff.scaleform, duff.streaming
local config = require 'shared.config' --[[@module 'shootingrange.shared.config']]
local DEBUG_MODE <const> = config.DebugMode
local LOCATIONS <const> = config.Locations
local TARGET <const> = config.Target
local USE_TARGET <const> = TARGET.enabled
local TARGET_DIST <const> = TARGET.distance
local TARGET_ICON <const> = TARGET.icon
local CLOTHES <const> = config.Clothes
local CHANGE_CLOTHES <const> = CLOTHES.enabled
local ANIMS <const> = config.Anims
local ANIMS_ENABLED <const> = ANIMS.enabled
local COUNTDOWN <const> = config.Countdown
local CNT_ENABLED <const> = COUNTDOWN.enabled
local CNT_TIME <const> = COUNTDOWN.time
local CNT_COLOUR <const> = COUNTDOWN.colour
local CNT_COL_CNT <const> = CNT_COLOUR.count
local CNT_COL_GO <const> = CNT_COLOUR.go
-- local CHECK_RECORD <const> = config.Checks.record
local WEAPONS <const> = config.Weapons
local NOTIFY = config.Notify
local EMITTERS <const> = {{name = 'LOS_SANTOS_AMMUNATION_GUN_RANGE', pos = vector3(12.8, -1098.0, 32.0)}, {name = 'SE_AMMUNATION_CYPRESS_FLATS_GUN_RANGE', pos = vector3(821.9, -2162.0, 32.0)}}
local LOAD_EVENT <const>, UNLOAD_EVENT <const> = bridge['_DATA']['EVENTS'].LOAD, bridge['_DATA']['EVENTS'].UNLOAD
local RES_NAME <const> = GetCurrentResourceName()
local entered_thread, entered_range, isLoggedIn = false, false, false
local CurrentTestData, Ranges, Zones = {}, {}, {}
local tree = nil
local MAX_SCORE = 0
local HS_MULTI = 2
local BS_MAX = 1.25
local BS_MIN = 0.5
local LIC_ACC = 0.85
local obj_created = -1
local cit_await = Citizen.Await
local call_scaleform = scaleform.callmain
local network_timer, game_timer = GetNetworkTimeAccurate, GetGameTimer
local t = locale.translate

-------------------------------- FUNCTIONS --------------------------------

---@param key string
---@param label string
local function add_label(key, label)
  if DoesTextLabelExist(key) and GetLabelText(key) == label then return end
  AddTextEntry(key, label)
end

---@class box
---@field location integer
---@field range integer
---@field range_type string
---@field center vector3
---@field contains fun(box: box, coords: vector3): boolean
---@field length number
---@field width number
---@field heading number
---@field heights {min: number, max: number}
---@field size vector3
---@field poly table
---@field edges {front: vector3, back: vector3}

local glm = require 'glm'
local polygon_contains = glm.polygon.contains --[[@as fun(polygon: table, point: vector3, thickness: number): boolean]]

---@param box box
---@param coords vector3
---@return boolean
local function box_contains(box, coords)
  return polygon_contains(box.poly, coords, box.size.z * 2)
end

---@param box box
---@param test string
---@return boolean
local function is_test_allowed(box, test)
  local tests = LOCATIONS[box.location]['Ranges']['Types'][box.range_type].tests
  if not tests or tests == test then return true end
  tests = type(tests) == 'table' and tests or {tests}
  for i = 1, #tests do
    local allowed = tests[i]
    if allowed == test or allowed == 'all' then
      return true
    elseif allowed == 'custom' then
      for j = 1, #WEAPONS do
        if WEAPONS[j] == test then return true end
      end
    end
  end
  return false
end

---@param a vector
---@param b vector
---@param z number
---@return vector3
local function get_edge(a, b, z)
  return vector3((a.x + b.x) / 2, (a.y + b.y) / 2, z)
end

---@param location integer
---@param key integer
---@param range_type string
---@param center vector3
---@param length number
---@param width number
---@param heading number
---@param heights {min: number, max: number}
---@return box
local function create_range(location, key, range_type, center, length, width, heading, heights)
  local min_z, max_z = heights.min, heights.max
  local size = vector3(width, length, max_z - min_z) / 2
  local rot = quat(heading, vector3(0, 0, 1))
  local poly = (rot * glm.polygon.new({
    vector3(size.x, size.y, 0),
    vector3(-size.x, size.y, 0),
    vector3(-size.x, -size.y, 0),
    vector3(size.x, -size.y, 0),
  }) + center)
  return {
    location = location,
    range = key,
    range_type = range_type,
    center = center,
    contains = box_contains,
    istestallowed = is_test_allowed,
    length = length,
    width = width,
    heading = heading,
    heights = heights,
    size = size,
    poly = poly,
    edges = {front = get_edge(poly[3], poly[4], center.z), back = get_edge(poly[1], poly[2], center.z)}
  }
end

---@param location integer
---@param key integer?
---@return boolean?, integer?
local function is_player_using_range(location, key)
  local identifier = bridge.getidentifier()
  location = location or GetClosestShootingRange()
  if not LOCATIONS[location] then return end
  if key then return GlobalState['range:'..location..':'..key] == identifier, key end
  for i = 1, #LOCATIONS[location]['Ranges']['Positions'] do
    if GlobalState['range:'..location..':'..i] == identifier then return true, i end
  end
end

---@param location integer
---@param key integer?
---@return boolean? is_using
local function is_any_player_using_range(location, key)
  location = location or GetClosestShootingRange()
  if not LOCATIONS[location] then return end
  if key then return GlobalState['range:'..location..':'..key] ~= nil end
  for i = 1, #LOCATIONS[location]['Ranges']['Positions'] do
    if GlobalState['range:'..location..':'..i] then return true end
  end
end

---@param location integer
---@return string[] users
local function get_range_users(location)
  local users = {}
  for i = 1, #LOCATIONS[location]['Ranges']['Positions'] do
    local key = GlobalState['range:'..location..':'..i]
    if key then users[#users + 1] = key end
  end
  return users
end

local function get_server_config()
  bridge.triggercallback(nil, 'shootingrange:server:GetServerConfig', function(data)
    if not data then return end
    local scores = data['Scores']
    MAX_SCORE = scores.max_per_hit
    HS_MULTI = scores.headshot_multiplier
    BS_MAX = scores.bodyshot_multiplier.max
    BS_MIN = scores.bodyshot_multiplier.min
    LIC_ACC = scores.license_accuracy
    _FEES = data['Fee']
    _LICENSE_TESTS = data['Licensing']
    _CHECK_WAIVER = data['Waiver']
  end)
end


---@param x number
---@param y number
---@param z number
---@param label string
local function draw_text_3DS(x, y, z, label)
  local on_screen, _x, _y = World3dToScreen2d(x, y, z)
  local scale = 0.35
  local text = GetLabelText(label)
  if on_screen then
    SetTextScale(scale, scale)
    SetTextFont(4)
    SetTextProportional(true)
    SetTextColour(255, 255, 255, 215)
    SetTextDropshadow(0, 0, 0, 0, 255)
    SetTextEdge(1, 0, 0, 0, 255)
    SetTextDropShadow()
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText(label)
    EndTextCommandDisplayText(_x, _y)
    local factor = (string.len(text)) / 370
    DrawRect(_x, _y + 0.0125, 0.015 + factor, 0.03, 41, 11, 41, 100)
  end
end

local function entry_thread()
  if entered_thread then return end
  local sleep = 5000
  local ped = PlayerPedId()
  if not DoesEntityExist(ped) then repeat Wait(100) until DoesEntityExist(ped) or not isLoggedIn end
  local coords = GetEntityCoords(ped)
  entered_thread = true
  while isLoggedIn do
    Wait(sleep)
    if Zones[GetZoneAtCoords(coords.x, coords.y, coords.z)] then
      sleep = 2500
      local current, dist = GetClosestShootingRange()
      local location = LOCATIONS[current]
      if location and dist <= 100.0 then
        sleep = 500
        if dist <= 5.0 and not IsNuiFocused() then
          sleep = 0
          local in_use, key = is_player_using_range(current)
          local signup_coords = location.coords
          if not in_use then
            draw_text_3DS(signup_coords.x, signup_coords.y, signup_coords.z, 'gun_range_signup')
            if dist <= 2.0 then
              if IsControlJustPressed(0, 38) then TriggerEvent('shootingrange:client:OpenMainMenu') end
            end
          else
            draw_text_3DS(signup_coords.x, signup_coords.y, signup_coords.z, 'gun_range_quit')
            if dist <= 2.0 then
              if IsControlJustPressed(0, 38) then TriggerServerEvent('shootingrange:server:ReserveRange', current, key, bridge.getidentifier(), false) end
            end
          end
        else
          sleep = 500
        end
      else
        sleep = 2500
      end
    else
      sleep = 5000
    end
    coords = GetEntityCoords(ped)
  end
end

---@param resource string?
local function init_script(resource)
  if resource and type(resource) == 'string' and resource ~= RES_NAME then return end
  if not USE_TARGET then
    add_label('gun_range_signup', t('text.signup'))
    add_label('gun_range_quit', t('text.quit'))
    add_label('gun_range_start', t('text.start'))
    add_label('gun_range_in_use', t('text.in_use'))
  end
  for i = 1, #LOCATIONS do
    local location = LOCATIONS[i]
    local coords = location.coords
    local blip_data = location.blip
    local range_types = location['Ranges']['Types']
    local ranges = location['Ranges']['Positions']
    Ranges[i] = {}
    if blip_data.enabled then
      Ranges[i].blip = iblips:initblip('coord', {coords = coords}, blip_data.options, {
        title = t('blip.title'),
        verified = 'created',
        image = {resource = 'shootingrange', name = 'ammunation_logo', width = 250, height = 100},
        info = {{title = t('blip.icon.title'), text = t('blip.icon.text', {count = 0, max = #ranges}), icon = 23, colour = 1, type = 2}}
      })
      iblips:creatorupdater(Ranges[i].blip, 3000, function()
        local users = get_range_users(i)
        return {info = {{title = t('blip.icon.title'), text = t('blip.icon.text', {count = #users, max = #ranges}), icon = 23, colour = #users > 0 and 6 or 1, type = 2}}}
      end)
    end
    for j = 1, #ranges do
      local range = ranges[j]
      local settings = range_types[range.type]
      Ranges[i][j] = create_range(i, j, range.type, range.center, settings.length, settings.width, settings.heading, {min = settings.minZ, max = settings.maxZ})
    end
    if USE_TARGET then
      Ranges[i].target = bridge.addboxzone({
        center = coords.xyz,
        size = vector3(1.0, 1.0, 1.0),
        heading = coords.w,
        debug = DEBUG_MODE
      }, {
        {
          name = 'shootingrange:'..i..':start',
          label = t('target.signup'),
          icon = TARGET_ICON,
          distance = TARGET_DIST,
          event_type = 'client',
          event = 'shootingrange:client:OpenMainMenu',
          canInteract = function()
            return not is_player_using_range(i)
          end
        },
        {
          name = 'shootingrange:'..i..':quit',
          label = t('target.quit'),
          icon = TARGET_ICON,
          distance = TARGET_DIST,
          canInteract = function()
            return is_player_using_range(i)
          end,
          onSelect = function()
            local _, key = is_player_using_range(i)
            TriggerServerEvent('shootingrange:server:ReserveRange', i, key, bridge.getidentifier(), false)
          end
        }
      })
    else
      Zones[GetZoneAtCoords(coords.x, coords.y, coords.z)] = i
    end
  end
  isLoggedIn = LocalPlayer.state.isLoggedIn or IsPlayerPlaying(PlayerId())
  get_server_config()
  if not USE_TARGET then CreateThread(entry_thread) end
  SetTimeout(1000, function()
    local _ = require 'client.menus' --[[@module 'shootingrange.client.menus']]
    tree = kdtree.fromfile('shared.kdtree')
  end)
end

---@param obj integer
---@param scalar number
---@param limit number
---@return boolean?
local function rotate_object(obj, scalar, limit)
  if not DoesEntityExist(obj) then return end
  local rot = GetEntityRotation(obj)
  local scal_vec = vector3(scalar, 0.0, 0.0)
  local delta = 0
  return await(function()
    repeat
      rot += scal_vec
      delta += scalar
      SetEntityRotation(obj, rot.x, rot.y, rot.z, 2, false)
      Wait(0)
    until delta >= limit or not isLoggedIn
    return delta >= limit
  end)
end

---@param location integer
---@param key integer
---@param immediately boolean
local function clear_range(location, key, immediately)
  local range = Ranges?[location]?[key] or nil
  if not range then return end
  local in_range = pools.getobjects(function(obj)
    return range.contains(range, GetEntityCoords(obj))
  end)
  if not next(in_range) then return end
  for i = 1, #in_range do
    local obj = in_range[i]
    if not immediately then rotate_object(obj, -5, -90) end
    if IsEntityAMissionEntity(obj) then SetEntityAsMissionEntity(obj, false, true) end
    DeleteObject(obj)
  end
  if USE_TARGET and range.target then
    bridge.removezone(range.target)
    Ranges[location][key].target = nil
  else
    entered_range = false
  end
  obj_created = -1
end

---@param ped integer
---@return boolean
local function is_male(ped)
  if GetEntityModel(ped) == `mp_f_freemode_01` then return false end
  return true
end

---@param location integer
---@param ped integer
---@param dressed boolean
local function setup_test_clothes(location, ped, dressed)
  local clothes = dressed and CurrentTestData[location].clothes or CLOTHES[is_male(ped) and 'Male' or 'Female']
  if clothes[0].prop ~= -1 then SetPedPropIndex(ped, 0, clothes[0].prop, clothes[0].texture, true)
  else ClearPedProp(ped, 0) end
  if clothes[1].prop ~= -1 then SetPedPropIndex(ped, 1, clothes[1].prop, clothes[1].texture, true)
  else ClearPedProp(ped, 1) end
end

---@param ped integer
---@param model number
---@param initiate boolean
local function setup_test_weaponary(ped, model, initiate)
  ped = ped or PlayerPedId()
  if initiate then
    local has_wep, hash = GetCurrentPedWeapon(ped, true)
    if (not has_wep or hash ~= model) and not CurrentTestData[GetClosestShootingRange()].personal then
      if bridge['_DATA'].INVENTORY == 'ox' then exports.ox_inventory:weaponWheel(true) end
      GiveWeaponToPed(ped, model, 0, true, true)
    end
  else
    if bridge['_DATA'].INVENTORY == 'ox' then exports.ox_inventory:weaponWheel(false) end
    RemoveWeaponFromPed(ped, model)
    SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true)
  end
  SetPedInfiniteAmmo(ped, initiate, model)
end

---@param coords vector
---@param radius number
---@return {pos: vector, name: string}? closest
local function get_closest_emitter(coords, radius)
  local closest, dist = nil, radius or math.huge
  coords = type(coords) == 'vector3' and coords or coords.xyz
  for i = 1, #EMITTERS do
    local emitter = EMITTERS[i]
    local new_dist = #(coords - emitter.pos)
    if new_dist < dist then closest, dist = emitter, new_dist end
  end
  return closest
end

---@param resource string?
local function deinit_script(resource)
  if resource and type(resource) == 'string' and resource ~= RES_NAME then return end
  for i = 1, #LOCATIONS do
    local location = LOCATIONS[i]
    local coords = vector3(location.coords.x, location.coords.y, location.coords.z)
    if location.blip.enabled then blips.remove(Ranges[i].blip) end
    for j = 1, #location['Ranges']['Positions'] do
      clear_range(i, j, true)
    end
    if USE_TARGET and Ranges[i] then bridge.removezone(Ranges[i].target) end
    if CurrentTestData[i] then
      local data = CurrentTestData[i]
      local ped = PlayerPedId()
      if data.target then SetModelAsNoLongerNeeded(joaat(data.target)) end
      if data.clothes then setup_test_clothes(i, ped, false) end
      if data.weapon then setup_test_weaponary(ped, joaat(data.weapon), false) end
      table.wipe(CurrentTestData[i])
    end
    local closest_emitter = get_closest_emitter(coords, 50.0)
    if closest_emitter then SetStaticEmitterEnabled(closest_emitter.name, false) end
  end
  ReleaseNamedScriptAudioBank('HUD_321_GO')
  ReleaseNamedScriptAudioBank('TARGET_PRACTICE')
  entered_thread, entered_range, isLoggedIn, _CHECK_WAIVER = false, false, false, false
  CurrentTestData = {}
end

---@param heading number
---@return number opp_heading
local function get_opp_heading(heading)
  return heading >= 180.0 and heading - 180.0 or heading + 180.0
end

---@param ped integer
---@return {prop: number, texture: number}[]
local function get_ped_clothes(ped)
  return {
    [0] = {prop = GetPedPropIndex(ped, 0), texture = GetPedPropTextureIndex(ped, 0)},
    [1] = {prop = GetPedPropIndex(ped, 1), texture = GetPedPropTextureIndex(ped, 1)}
  }
end

---@param model number
---@return boolean is_1handed
local function is_weapon_1handed(model)
  return GetWeapontypeGroup(model) == `GROUP_PISTOL` or
  model == `WEAPON_MICROSMG` or
  model == `WEAPON_MINISMG` or
  model == `WEAPON_SMG_MK2` or
  model == `WEAPON_TECPISTOL` or
  model == `WEAPON_COMPACTRIFLE` or
  model == `WEAPON_DBSHOTGUN` or
  model == `WEAPON_AUTOSHOTGUN`
end

---@param name string
---@return integer handle
local function req_scaleform(name)
  local handle = RequestScaleformMovie(name)
  repeat Wait(0) until HasScaleformMovieLoaded(handle)
  return handle
end

---@param number number|string
---@param r number
---@param g number
---@param b number
---@param fade number?
---@return integer scaleform
local function countdown(number, r, g, b, fade)
  local handle = req_scaleform('COUNTDOWN')
  call_scaleform(handle, 'SET_MESSAGE', number, r, g, b, true)
  call_scaleform(handle, 'FADE_MP', number, r, g, b)
  if fade then call_scaleform(handle, 'OVERRIDE_FADE_DURATION', fade) end
  return handle
end

local sound_id = -1
---@return number sound_id
local function get_sound_id()
	if sound_id == -1 then return GetSoundId() end
  StopSound(sound_id)
  ReleaseSoundId(sound_id)
  return GetSoundId()
end

---@enum (key) minigame_sounds
local minigame_sounds = {['321'] = '3_2_1', go = 'GO', ['10sec'] = '10_SEC_WARNING', reward = 'MEDAL_UP', lose = 'LOOSE_MATCH', stop = 'TIMER_STOP'}
---@param sound minigame_sounds
local function play_minigame_sound(sound)
  PlaySoundFrontend(get_sound_id(), minigame_sounds[sound], 'HUD_MINI_GAME_SOUNDSET', false)
end

---@param colours {r: number, g: number, b: number}[]
---@param time number The time to display the countdown in seconds.
---@return boolean? done
local function show_countdown(colours, time)
  local closest = GetClosestShootingRange()
  local fade = (time / 2) * 1000
  local colour = colours[1]
  local handle = countdown(time, colour.r, colour.g, colour.b, fade)
  return await(function()
    local start_time = game_timer()
    local end_time = (time + 1) * 1000
    CreateThread(function()
      if not streaming.await.loadaudio('HUD_321_GO') then return end
      local sound = '321'
      play_minigame_sound(sound)
      repeat
        Wait(1000)
        time -= 1
        sound = time > 0 and sound or 'go'
        colour = time > 0 and colour or colours[2]
        play_minigame_sound(sound)
        handle = countdown(time > 0 and time or 'GO', colour.r, colour.g, colour.b, fade)
      until time == 0 or not is_player_using_range(closest) or not isLoggedIn
      ReleaseNamedScriptAudioBank('HUD_321_GO')
    end)
    repeat
      DrawScaleformMovieFullscreen(handle, 255, 255, 255, 255, 255)
      Wait(0)
    until math.timer(start_time, end_time) or not is_player_using_range(closest) or not isLoggedIn
    SetScaleformMovieAsNoLongerNeeded(handle)
    return true
  end)
end

---@param ped integer
---@param initiate boolean
---@param model number
local function play_range_anim(ped, initiate, model)
  local anims = ANIMS[is_male(ped) and 'Male' or 'Female']
  local dict = initiate and (is_weapon_1handed(model) and anims['1h'].dict or anims['2h'].dict) or anims['exit'].dict
  local anim = initiate and (is_weapon_1handed(model) and anims['1h'].anim or anims['2h'].anim) or anims['exit'].anim
  if not streaming.await.loadanimdict(dict) then return end
  local time = GetAnimDuration(dict, anim)
  TaskPlayAnim(ped, dict, anim, 8.0, 8.0, -1, 0, 1, false, false, false)
  if initiate and CNT_ENABLED then
    if CNT_TIME < time then Wait((time - CNT_TIME) * 1000) end
    if not show_countdown({CNT_COL_CNT, CNT_COL_GO}, CNT_TIME) then return end
  else
    Wait(time * 1000)
  end
  ClearPedTasks(ped)
  RemoveAnimDict(dict)
end

---@param model number|string
---@param coords vector3
---@param rotation vector3
---@return integer object
local function create_server_obj(model, coords, rotation)
  Wait(0)
  local p = promise.new()
  bridge.triggercallback(nil, 'shootingrange:server:CreateObject', function(netID)
    SetNetworkIdCanMigrate(netID, false)
    SetNetworkIdExistsOnAllMachines(netID, true)
    SetNetworkIdAlwaysExistsForPlayer(netID, PlayerId(), true)
    NetworkRequestControlOfNetworkId(netID)
    repeat Wait(100) until NetworkHasControlOfNetworkId(netID) or not isLoggedIn
    local obj = NetToObj(netID)
    p:resolve(obj)
  end, model, coords, rotation)
  return cit_await(p)
end

---@param obj integer
---@param state boolean
local function hide_entity(obj, state)
  SetEntityVisible(obj, not state, false)
  if not NetworkGetEntityIsNetworked(obj) then return end
  NetworkSetEntityInvisibleToNetwork(obj, state)
end

---@param model number|string The model of the object to create.
---@param coords vector3|{x: number, y: number, z: number} The coordinates to spawn the object.
---@param rotation vector3|{x: number, y: number, z: number} The rotation of the object.
---@return integer? object The object created.
local function create_object(model, coords, rotation)
  if obj_created == -1 then
    model = type(model) == 'string' and joaat(model) or model
    if not streaming.await.loadmodel(model) then return end
    local obj = create_server_obj(model, coords, rotation)
    SetEntityHealth(obj, 9999)
    obj_created = obj
    Wait(0)
  else
    hide_entity(obj_created, false)
  end
  Entity(obj_created).state:set('coords', coords, true)
  return obj_created
end

---@param obj integer
---@param model number|string
---@return vector3 head, vector3 body, vector3? bottom
local function get_target_markers(obj, model)
  local min, max = GetModelDimensions(model)
  local offset = GetOffsetFromEntityInWorldCoords(obj, 0.0, 0.0, 0.0)
  local head = offset + vector3(0.0, 0.0, max.z - 0.85)
  if model == `prop_range_target_02` then
    local head_offset = (max.z - 0.85) - min.z
    return head, head - vector3(0.0, 0.0, head_offset / 4), offset + vector3(0.0, 0.0, min.z + (head_offset / 2))
  end
  return head, head - vector3(0.0, 0.0, ((max.z - 0.85) - min.z) / 2)
end

---@enum (key) target_sounds
local target_sounds = {start = 'Target_Activate', fin = 'Target_Deactivate', hit = 'Target_Hit_Body_Black', perfect = 'Target_Hit_Head_Black'}
---@param obj integer
---@param sound target_sounds
local function play_target_sound(obj, sound)
  PlaySoundFromEntity(get_sound_id(), target_sounds[sound], obj, 'DLC_GR_Bunker_Shooting_Range_Sounds', false)
end

---@param obj integer
---@param rotation vector3
---@param duration number
---@param rotation_order integer
---@return vector3? rotation
local function rotate_object_smooth(obj, rotation, duration, rotation_order)
  local start = network_timer()
  local rot = GetEntityRotation(obj)
  local delta = 0
  return await(function()
    repeat
      local new_rot = slerp(rot, rotation, math.lerp(0.0, 1.0, delta / duration))
      local x, y, z = new_rot.x, new_rot.y, new_rot.z
      SetEntityRotation(obj, x, y, z, rotation_order, false)
      delta = network_timer() - start
      Wait(0)
    until delta >= duration or not isLoggedIn
    SetEntityRotation(obj, rotation.x, rotation.y, rotation.z, rotation_order, false)
    return rotation
  end)
end

---@param shots number The number of shots taken.
---@param time number The time taken to complete the minigame.
---@param display number The time limit for the minigame.
---@return number score The score for the minigame.
local function get_score(shots, time, display) -- https://gamedev.stackexchange.com/questions/165604/score-multiplier-based-on-lowest-time
  local max, denom = MAX_SCORE - 1, shots * 100
  return (max / (denom ^ (time / display))) + 1
end

---@param distance number The distance from the target.
---@return number multi The multiplier for the body hit.
local function get_body_hit_multi(distance)
  local max = 0.325
  local min = 0.0985
  distance = math.clamp(distance, min, max)
  return math.lerp(BS_MAX, BS_MIN, (distance - min) / (max - min))
end

---@param limit number
---@param cb function
---@param ... any
---@return any
local function timer(limit, cb, ...)
  local start = game_timer()
  return await(function(...)
    repeat Wait(100) until math.timer(start, limit)
    return cb(...)
  end, ...)
end

---@param model number|string
---@param coords vector3
---@param limit number
---@param heading number
---@return number? score, number? shot, number? missed, integer? obj
local function spawn_target(model, coords, limit, heading)
  bridge.triggercallback(nil, 'shootingrange:server:CheckObject', function(_) end)
  local ped = PlayerPedId()
  local rotation = vector3(-90.0, 0.0, heading)
  local obj = create_object(model, coords, rotation)
  if not obj then return end
  local ent = Entity(obj)
  local head, body, bottom = get_target_markers(obj, model)
  ent.state:set('sound', 'start', true)
  ent.state:set('rot', {vector3(0.0, 0.0, heading), 250, 2}, true)
  local start = game_timer()
  local hit = false
  local score, shot, missed = 0, 0, 0
  local ShotEvent = AddEventHandler('CEventGunShot', function(_, shooter)
    if ped ~= shooter or hit then return end
    local _, hit_coords = GetPedLastWeaponImpactCoord(shooter)
    hit = _ == 1
    shot += 1
    if not hit or not HasEntityBeenDamagedByWeapon(obj, 0, 2) then hit = false; missed += 1 return end
    if #(hit_coords - head) <= 0.175 then
      ent.state:set('sound', 'perfect', true)
      score += get_score(shot, game_timer() - start, limit) * HS_MULTI
    else
      local body_multi = get_body_hit_multi(#(hit_coords - body))
      local bott_multi = bottom and get_body_hit_multi(#(hit_coords - bottom)) or BS_MIN
      local multi = math.max(body_multi, bott_multi)
      ent.state:set('sound', 'hit', true)
      score += get_score(shot, game_timer() - start, limit) * multi
    end
    ClearEntityLastWeaponDamage(obj)
  end)
  timer(limit, function()
    missed = shot == 0 and 1 or missed
    RemoveEventHandler(ShotEvent)
    if not DoesEntityExist(obj) then return end
    ent.state:set('rot', {rotation, 250, 2}, true)
    ent.state:set('sound', 'fin', true)
    ent.state:set('vis', false, true)
    Wait(250)
  end)
  return score, shot, missed, obj
end

---@param location integer
---@param key integer
---@param target number
---@param weapon number
---@param time integer
---@param limit integer
local function start_round(location, key, target, weapon, time, limit)
  local ped = PlayerPedId()
  local range = Ranges[location][key]
  if not range then return end
  local targets = LOCATIONS[location]['Ranges']['Positions'][key]['Targets']
  local heading = get_opp_heading(range.heading)
  local z = range.center.z
  local count, score, shot, missed = 0, 0, 0, 0
  local noti_time = time * 0.75
  local obj
  math.seedrng()
  repeat
    count += 1
    local _, ammo = GetAmmoInClip(ped, weapon)
    if ammo == 0 then
      NOTIFY(nil, t('error.no_ammo'), 'error')
      repeat
        Wait(500)
        _, ammo = GetAmmoInClip(ped, weapon)
      until ammo > 0 or not is_player_using_range(location, key)
    end
    local random = math.random(#targets)
    local coords = targets[random]
    local next_score, next_shot, next_missed, targ_obj = spawn_target(target, vector3(coords.x, coords.y, z), time, heading)
    score += next_score or 0
    shot += next_shot or 0
    missed += next_missed or 0
    obj = targ_obj
    NOTIFY(nil, t('info.score', {score = string.format('%.2f', score)}), 'primary', noti_time)
    Wait(time)
  until count == limit or not is_player_using_range(location, key) or not isLoggedIn
  local ent = Entity(obj)
  if ent and ent ~= 0  then Entity(obj).state:set('fin', false, true) end
  PlaySoundFrontend(-1, 'SHOOTING_RANGE_ROUND_OVER', 'HUD_AWARDS', false)
  if not is_player_using_range(location, key) then return end
  CurrentTestData[location].score = score
  CurrentTestData[location].shots = shot
  CurrentTestData[location].missed = missed
  TriggerEvent('shootingrange:client:SetupPlayer', location, key, false, false)
end

---@param test string
---@param score number
---@param acc number
---@param license string
---@return any[]
local function save_score(test, score, acc, license)
  Wait(0)
  local p = promise.new()
  bridge.triggercallback(nil, 'shootingrange:server:SaveScore', function(result, message) p:resolve({result, message}) end, test, score, acc, license)
  return cit_await(p)
end

---@param location integer
---@param key integer
---@param initiate boolean
---@param canceled boolean
local function setup_player(location, key, initiate, canceled)
  local ped = PlayerPedId()
  local coords = GetEntityCoords(ped)
  local range = Ranges[location][key]
  local front = range.edges.front
  local dist = #(coords - front)
  if dist > 1.5 then return end
  local identifer = bridge.getidentifier()
  local heading = range.heading
  local limit = CurrentTestData[location].limit
  local target_model = joaat(CurrentTestData[location].target)
  local model = joaat(CurrentTestData[location].weapon)
  local has_wep, hash = GetCurrentPedWeapon(ped, true)
  if (not has_wep or hash ~= model) and CurrentTestData[location].personal then NOTIFY(nil, t('error.not_weapon'), 'error') return end
  SetMinigameInProgress(initiate)
  clear_range(location, key, false)
  TriggerServerEvent('shootingrange:server:ReserveRange', location, key, identifer, initiate)
  local goto_coord = not initiate and front or GetOffsetFromCoordAndHeadingInWorldCoords(front.x, front.y, front.z, heading, 0.0, 0.4, 0.0)
  TaskGoStraightToCoord(ped, goto_coord.x, goto_coord.y, goto_coord.z, 1.0, -1, initiate and heading or get_opp_heading(heading), 0.0)
  DoScreenFadeOut(1500)
  Wait(2000)
  if CHANGE_CLOTHES then
    CurrentTestData[location].clothes = initiate and get_ped_clothes(ped) or CurrentTestData[location].clothes
    setup_test_clothes(location, ped, not initiate)
  end
  setup_test_weaponary(ped, model, initiate)
  DoScreenFadeIn(2000)
  if ANIMS_ENABLED and not canceled then play_range_anim(ped, initiate, model) end
  if initiate then
    CurrentTestData[location].score, CurrentTestData[location].shots, CurrentTestData[location].missed = 0, 0, 0
    if not streaming.await.loadmodel(target_model) then return end
    start_round(location, key, target_model, model, CurrentTestData[location].time, limit)
  else
    if not USE_TARGET then
      entered_range = false
    elseif Ranges[location] then
      for i = 1, #Ranges[location] do
        local target = Ranges[location][i].target
        if target then bridge.removezone(target); Ranges[location][i].target = nil end
      end
    end
    SetModelAsNoLongerNeeded(target_model)
    if not canceled then
      local score, shots, missed = CurrentTestData[location].score, CurrentTestData[location].shots, CurrentTestData[location].missed
      if not score or not shots or not missed then return end
      local license = CurrentTestData[location].license
      local acc = ((shots - missed) / shots) * 100
      if score > limit * LIC_ACC and license then
        local has_license = HasLicense(license)
        if not has_license then
          TriggerEvent('shootingrange:client:OpenLicenseQuestions', false, license)
        else
          NOTIFY(nil, t('error.has_license'), 'error')
        end
      end
      local result = save_score(CurrentTestData[location].test, score, acc, license and license or 'none')
      if result[1] then play_minigame_sound('reward') else play_minigame_sound('lose') end
      NOTIFY(nil, result[2], result[1] and 'success' or 'error')
      local closest_emitter = get_closest_emitter(front, 50.0)
      if closest_emitter and not is_any_player_using_range(location) then SetStaticEmitterEnabled(closest_emitter.name, false) end
    else
      NOTIFY(nil, t('info.canceled'), 'primary')
    end
    table.wipe(CurrentTestData[location])
  end
end

---@return boolean is_criminal
local function is_player_a_criminal()
  Wait(0)
  local p = promise.new()
  bridge.triggercallback(nil, 'shootingrange:server:CheckRecord', function(result) p:resolve(result) end)
  return cit_await(p)
end

---@param location integer
---@return vector3[]? points
local function get_drawtext_points(location)
  if not Ranges[location] then return end
  local points = {}
  local Range = Ranges[location]
  for i = 1, #Range do
    local range = Range[i]
    if range.istestallowed(range, CurrentTestData[location].test) then points[#points + 1] = range.edges.front end
  end
  return points
end

---@param location integer
local function display_range_texts(location)
  if USE_TARGET then return end
  if not LOCATIONS[location] or entered_range or not isLoggedIn then return end
  if _CHECK_WAIVER and not CurrentTestData[location].waiver then return end
  entered_range = true
  local points = get_drawtext_points(location)
  if not points then return end
  local ped = PlayerPedId()
  local sleep = 2500
  for i = 1, #points do
    CreateThread(function()
      local text_coords = points[i]
      while entered_range do
        local dist = #(GetEntityCoords(ped) - text_coords)
        local is_user, index = is_player_using_range(location)
        if is_user and index ~= i then return end
        if dist <= 2.5 then
          local in_use = is_any_player_using_range(location, i)
          sleep = 0
          draw_text_3DS(text_coords.x, text_coords.y, text_coords.z, not in_use and 'gun_range_start' or is_user and 'gun_range_quit' or 'gun_range_in_use')
          if dist <= 1.0 then
            if IsControlJustPressed(0, 38) then TriggerEvent('shootingrange:client:SetupPlayer', location, i, not in_use, is_user) end
          end
        else
          sleep = 2500
        end
        Wait(sleep)
      end
    end)
  end
end

---@param location integer
local function create_range_targets(location)
  if not USE_TARGET then return end
  if not LOCATIONS[location] then return end
  local name = 'shootingrange:'..location..':'
  local Range = Ranges[location]
  for i = 1, #Range do
    local range = Range[i]
    if range.istestallowed(range, CurrentTestData[location].test) then
      local coords = glm.moveTowards(range.edges.front, range.center, 1.0)
      Range[i].target = bridge.addboxzone({
        center = coords.xyz,
        size = vector3(.75, 1.0, 1.0),
        heading = range.heading,
        debug = DEBUG_MODE
      }, {
        {
          name = name..i..':start',
          label = t('target.start'),
          icon = TARGET_ICON,
          distance = 1.0,
          canInteract = function()
            return (not is_any_player_using_range(location, i) and not is_player_using_range(location)) and
            (_CHECK_WAIVER and CurrentTestData[location].waiver) or
            -- (CHECK_RECORD and not is_player_a_criminal()) or
            (CurrentTestData[location].license and not HasLicense(CurrentTestData[location].license))
          end,
          onSelect = function()
            TriggerEvent('shootingrange:client:SetupPlayer', location, i, true)
          end
        },
        {
          name = name..i..':quit',
          label = t('target.quit'),
          icon = TARGET_ICON,
          distance = 1.0,
          canInteract = function()
            return is_player_using_range(location, i)
          end,
          onSelect = function()
            TriggerEvent('shootingrange:client:SetupPlayer', location, i, false, true)
          end
        }
      })
    end
  end
end

---@param args {test: string|integer, weapon: string, time: number, target: string?, limit: number, license: string, is_personal: boolean?}
local function setup_range(args)
  local test, weapon, time, target, limit, license = args.test, args.weapon, args.time, args.target, args.limit, args.license
  local done_waiver, --[[has_record,]] has_license, has_funds = _CHECK_WAIVER and HasCompletedWaiver(), --[[CHECK_RECORD and is_player_a_criminal(),]] HasLicense(license), _FEES.enabled and HasFunds(test) or true
  local current, dist = GetClosestShootingRange()
  local location = LOCATIONS[current]
  if not location or dist > 10.0 then return end
  if _CHECK_WAIVER and not done_waiver then NOTIFY(nil, t('error.not_signed_waiver'), 'error') return end
  -- if CHECK_RECORD and has_record then NOTIFY(nil, t('error.has_record'), 'error') return end
  if license and has_license then NOTIFY(nil, t('error.has_license'), 'error') return end
  if not has_funds then NOTIFY(nil, t('error.no_funds'), 'error') return end
  CurrentTestData[current] = {test = test, weapon = weapon, time = time, target = target or location.target, limit = limit, license = license, waiver = done_waiver, personal = args.is_personal}
  NOTIFY(nil, t('success.enter_range'), 'success')
  local closest_emitter = get_closest_emitter(location.coords, 50.0)
  if closest_emitter then SetStaticEmitterEnabled(closest_emitter.name, true) end
  if not USE_TARGET then
    display_range_texts(current)
  else
    create_range_targets(current)
  end
end

---@param name string
---@param key string
---@param value any
---@param replicated boolean
local function sync_object_state_bag(name, key, value, _, replicated)
  if value == nil or name == 'global' then return end
  local obj = GetEntityFromStateBagName(name)
  if not obj or obj == 0 or not DoesEntityExist(obj) then return end
  if key == 'init' then
    local netID = ObjToNet(obj)
    if not NetworkDoesEntityExistWithNetworkId(netID) then return end
    NetworkUseHighPrecisionBlending(netID, true)
    NetworkSetObjectForceStaticBlend(obj, true)
  elseif key == 'rot' then
    rotate_object_smooth(obj, table.unpack(value))
  elseif key == 'vis' then
    hide_entity(obj, value)
  elseif key == 'coords' then
    SetEntityCoordsNoOffset(obj, value.x, value.y, value.z + 1.75, false, false, true)
  elseif key == 'sound' then
    if not streaming.await.loadaudio('TARGET_PRACTICE') then return end
    play_target_sound(obj, value)
    ReleaseNamedScriptAudioBank('TARGET_PRACTICE')
  elseif key == 'fin' then
    DeleteObject(obj)
    obj_created = -1
  end
end

---@return boolean done_waiver
function HasCompletedWaiver()
  Wait(0)
  local p = promise.new()
  bridge.triggercallback(nil, 'shootingrange:server:CheckWaiver', function(result) p:resolve(result) end)
  return cit_await(p)
end


---@param license_type string
---@return boolean has_license
function HasLicense(license_type)
  Wait(0)
  local p = promise.new()
  bridge.triggercallback(nil, 'shootingrange:server:CheckLicense', function(result) p:resolve(result) end, license_type)
  return cit_await(p)
end

---@param test_type string|integer
---@return boolean has_funds
function HasFunds(test_type)
  Wait(0)
  local p = promise.new()
  bridge.triggercallback(nil, 'shootingrange:server:CheckFunds', function(result) p:resolve(result) end, test_type)
  return cit_await(p)
end

---@return number, number
function GetClosestShootingRange()
  local ped = PlayerPedId()
  local coords = GetEntityCoords(ped)
  local clst_pnt, dist = nil, math.huge
  if not tree then return -1, dist end
  clst_pnt, dist = tree.neighbour(tree, coords)
  return clst_pnt.location, dist
end

-------------------------------- EVENTS --------------------------------
AddEventHandler('onResourceStart', init_script)
AddEventHandler('onResourceStop', deinit_script)
AddEventHandler('shootingrange:client:SetupPlayer', setup_player)
AddEventHandler('shootingrange:client:SetTestConfig', setup_range)
AddStateBagChangeHandler('', '', sync_object_state_bag)

RegisterNetEvent(LOAD_EVENT, init_script)
RegisterNetEvent(UNLOAD_EVENT, deinit_script)
RegisterNetEvent('shootingrange:client:ClearRange', clear_range)
-------------------------------- THREADS --------------------------------

CreateThread(function()
  local sleep = 2500
  while not USE_TARGET do
    Wait(sleep)
    local current, dist = GetClosestShootingRange()
    if current and LOCATIONS[current] then
      local location = LOCATIONS[current]
      if dist <= 5.0  then
        sleep = 0
        local in_use, key = is_player_using_range(current)
        local coords = location.coords
        if not IsNuiFocused() then
          if not in_use then
            draw_text_3DS(coords.x, coords.y, coords.z, 'gun_range_signup')
            if dist <= 2.0 and IsControlJustPressed(0, 38) then TriggerEvent('shootingrange:client:OpenMainMenu') end
          else
            draw_text_3DS(coords.x, coords.y, coords.z, 'gun_range_quit')
            if dist <= 2.0 and IsControlJustPressed(0, 38) then TriggerServerEvent('shootingrange:server:ReserveRange', current, key, bridge.getidentifier(), false) end
          end
        end
      else
        sleep = 2500
      end
    end
  end
end)
