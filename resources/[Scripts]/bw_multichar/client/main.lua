local defaultSpawn = Config.DefaultSpawn
local previewCam = nil
local randomLocation = Config.Locations[math.random(1, #Config.Locations)]

local nationalities = {}
if Config.LimitNationalities then
    local nationalityList = lib.load('data.nationalities') or {}
    CreateThread(function()
        for i = 1, #nationalityList do
            nationalities[#nationalities + 1] = { value = nationalityList[i] }
        end
    end)
end

local function setupPreviewCam(coords)
    local ped = PlayerPedId()
    if coords then
        -- Dynamic location based on character coords
        SetEntityCoords(ped, coords.x, coords.y, coords.z - 1.0, false, false, false, false)
        SetEntityHeading(ped, coords.w or 0.0)
    else
        -- Fallback to random config location
        SetEntityCoords(ped, randomLocation.pedCoords.x, randomLocation.pedCoords.y, randomLocation.pedCoords.z - 1.0, false, false, false, false)
        SetEntityHeading(ped, randomLocation.pedCoords.w)
    end
    
    DoScreenFadeIn(1000)
    FreezeEntityPosition(ped, false)
    SetEntityVisible(ped, true)
    SetEntityAlpha(ped, 255, false)
    
    if previewCam then
        DestroyCam(previewCam, true)
    end
    
    local camX, camY, camZ
    if coords then
        local headingRad = math.rad(-(coords.w or 0.0))
        camX = coords.x + (math.sin(headingRad) * 2.5)
        camY = coords.y + (math.cos(headingRad) * 2.5)
        camZ = coords.z + 0.2
    else
        camX = randomLocation.camCoords.x
        camY = randomLocation.camCoords.y
        camZ = randomLocation.camCoords.z
    end
    
    previewCam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', camX, camY, camZ, 0.0, 0.0, 0.0, 40.0, false, 0)
    SetCamActive(previewCam, true)
    RenderScriptCams(true, false, 1, true, true)
    
    if panThread then TerminateThread(panThread) end
    
    -- Camera Panning (Cinematics)
    CreateThread(function()
        panThread = GetIdOfThisThread()
        local angle = 0.0
        while DoesCamExist(previewCam) do
            angle = angle + 0.005
            if angle >= 360.0 then angle = 0.0 end
            
            local orbitX = camX + (math.sin(angle) * 0.4)
            local orbitY = camY + (math.cos(angle) * 0.4)
            
            SetCamCoord(previewCam, orbitX, orbitY, camZ)
            PointCamAtEntity(previewCam, ped, 0.0, 0.0, 0.0, true)
            DisplayRadar(false)
            Wait(0)
        end
    end)
end

local function destroyPreviewCam()
    if not previewCam then return end
    SetCamActive(previewCam, false)
    DestroyCam(previewCam, true)
    RenderScriptCams(false, false, 1, true, true)
    FreezeEntityPosition(cache.ped, false)
    DisplayRadar(true)
    previewCam = nil
    TriggerMusicEvent("AW_LOBBY_MUSIC_STOP_A")
end

local idleAnimations = {
    {dict = 'anim@heists@heist_corona@single_team', anim = 'single_team_loop_boss'},
    {dict = 'missminuteman_1ig_2', anim = 'peixe_idle_mid'},
    {dict = 'rcmme_amanda1', anim = 'stand_loop_cop'}
}

local function previewPed(citizenId, coords)
    if not citizenId then 
        -- Default ped for new character preview
        local defaultModel = `mp_m_freemode_01`
        lib.requestModel(defaultModel, 10000)
        SetPlayerModel(cache.playerId, defaultModel)
        SetModelAsNoLongerNeeded(defaultModel)
        
        -- Use Casino Penthouse rooftop view (Location 1) for empty slots so background is brightly lit
        local defaultLoc = Config.Locations[1] or randomLocation
        setupPreviewCam(defaultLoc.pedCoords)
        return 
    end
    
    local clothing, model = lib.callback.await('qbx_core:server:getPreviewPedData', false, citizenId)
    if model and clothing then
        lib.requestModel(model, 30000)
        SetPlayerModel(cache.playerId, model)
        pcall(function() exports['illenium-appearance']:setPedAppearance(PlayerPedId(), json.decode(clothing)) end)
        SetModelAsNoLongerNeeded(model)
        
        -- Play random idle animation
        local randAnim = idleAnimations[math.random(1, #idleAnimations)]
        lib.requestAnimDict(randAnim.dict, 5000)
        TaskPlayAnim(PlayerPedId(), randAnim.dict, randAnim.anim, 8.0, 8.0, -1, 1, 0, false, false, false)
        RemoveAnimDict(randAnim.dict)
        
        -- Teleport ped to last logout position in the world and orbit camera
        setupPreviewCam(coords)
    end
end

local function spawnDefault()
    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do Wait(0) end
    destroyPreviewCam()
    pcall(function() exports.spawnmanager:spawnPlayer({
        x = defaultSpawn.x, y = defaultSpawn.y, z = defaultSpawn.z, heading = defaultSpawn.w
    }) end)
    TriggerServerEvent('QBCore:Server:OnPlayerLoaded')
    TriggerEvent('QBCore:Client:OnPlayerLoaded')
    TriggerServerEvent('qb-houses:server:SetInsideMeta', 0, false)
    TriggerServerEvent('qb-apartments:server:SetInsideMeta', 0, 0, false)
    while not IsScreenFadedIn() do Wait(0) end
    TriggerEvent('qb-clothes:client:CreateFirstCharacter')
end

local function spawnLastLocation(citizenId)
    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do Wait(0) end
    destroyPreviewCam()
    -- Request the actual position of the player since QBX.PlayerData isn't populated for this script automatically yet
    local position = lib.callback.await('qbx_core:server:getPlayerPosition', false, citizenId) or defaultSpawn
    
    pcall(function() exports.spawnmanager:spawnPlayer({
        x = position.x, y = position.y, z = position.z, heading = position.w
    }) end)
    TriggerServerEvent('QBCore:Server:OnPlayerLoaded')
    TriggerEvent('QBCore:Client:OnPlayerLoaded')
    TriggerServerEvent('qb-houses:server:SetInsideMeta', 0, false)
    TriggerServerEvent('qb-apartments:server:SetInsideMeta', 0, 0, false)
    while not IsScreenFadedIn() do Wait(0) end
end

local function openUI()
    -- Set routing bucket and force hide HUD
    lib.callback.await('bw_multichar:server:setBucket', false, cache.serverId)
    TriggerEvent('bw_multichar:client:hideHUD', true)
    
    local characters, amount = lib.callback.await('qbx_core:server:getCharacters')

    randomLocation = Config.Locations[math.random(1, #Config.Locations)]
    SetFollowPedCamViewMode(2)
    DisplayRadar(false)
    DisplayHud(false)
    TriggerEvent('hud:client:SetDisplay', false)

    DoScreenFadeOut(500)
    while not IsScreenFadedOut() and cache.ped ~= PlayerPedId() do Wait(0) end
    FreezeEntityPosition(cache.ped, true)
    Wait(1000)

    NetworkStartSoloTutorialSession()
    while not NetworkIsInTutorialSession() do Wait(0) end
    Wait(1500)
    ShutdownLoadingScreen()
    ShutdownLoadingScreenNui()
    DoScreenFadeIn(1000)

    local firstCharacterCitizenId = characters[1] and characters[1].citizenid
    local firstCharacterCoords = characters[1] and characters[1].position
    previewPed(firstCharacterCitizenId, firstCharacterCoords)
    
    -- Start Background Music
    PrepareMusicEvent("AW_LOBBY_MUSIC_START_A")
    TriggerMusicEvent("AW_LOBBY_MUSIC_START_A")

    if Config.UseOxLib then
        -- (Simplified ox_lib implementation for brevity, the goal is the NUI)
        local options = {}
        for i = 1, amount do
            local character = characters[i]
            local title = character and ('%s %s'):format(character.charinfo.firstname, character.charinfo.lastname) or 'New Character'
            options[i] = {
                title = title,
                icon = 'user',
                onSelect = function()
                    if character then
                        DoScreenFadeOut(10)
                        lib.callback.await('qbx_core:server:loadCharacter', false, character.citizenid)
                        spawnLastLocation(character.citizenid)
                    else
                        -- Simplified creation fallback
                        local data = lib.inputDialog('Create Character', {
                            {type = 'input', label = 'First Name', required = true},
                            {type = 'input', label = 'Last Name', required = true},
                            {type = 'input', label = 'Nationality', required = true},
                            {type = 'select', label = 'Gender', options = {{value='Male'}, {value='Female'}}, required = true},
                            {type = 'date', label = 'Birthdate', format = 'YYYY-MM-DD', returnString = true, required = true}
                        })
                        if data then
                            lib.callback.await('qbx_core:server:createCharacter', false, {
                                firstname = data[1], lastname = data[2], nationality = data[3], gender = data[4] == 'Male' and 0 or 1, birthdate = data[5], cid = i
                            })
                            spawnDefault()
                        else
                            openUI()
                        end
                    end
                end
            }
        end
        lib.registerContext({ id = 'bw_multichar_menu', title = 'Select Character', options = options })
        lib.showContext('bw_multichar_menu')
    else
        SetNuiFocus(true, true)
        local nationalityList = lib.load('data.nationalities') or {}
        SendNUIMessage({
            action = "openUI",
            characters = characters,
            maxChars = amount,
            nationalities = nationalityList
        })
    end
end

RegisterNUICallback('selectCharacter', function(data, cb)
    SetNuiFocus(false, false)
    DoScreenFadeOut(500)
    lib.callback.await('qbx_core:server:loadCharacter', false, data.citizenid)
    if GetResourceState('qbx_apartments'):find('start') then
        lib.callback.await('bw_multichar:server:setBucket', false, 0)
        TriggerEvent('apartments:client:setupSpawnUI', data.citizenid)
    elseif GetResourceState('qbx_spawn'):find('start') then
        lib.callback.await('bw_multichar:server:setBucket', false, 0)
        TriggerEvent('qb-spawn:client:setupSpawns', data.citizenid)
        TriggerEvent('qb-spawn:client:openUI', true)
    else
        lib.callback.await('bw_multichar:server:setBucket', false, 0)
        spawnLastLocation(data.citizenid)
    end
    TriggerEvent('bw_multichar:client:hideHUD', false)
    destroyPreviewCam()
    cb("ok")
end)

RegisterNUICallback('createCharacter', function(data, cb)
    SetNuiFocus(false, false)
    DoScreenFadeOut(500)
    lib.callback.await('qbx_core:server:createCharacter', false, {
        firstname = data.firstname,
        lastname = data.lastname,
        nationality = data.nationality,
        gender = data.gender == 'Male' and 0 or 1,
        birthdate = data.birthdate,
        cid = data.cid
    })
    
    lib.callback.await('bw_multichar:server:setBucket', false, 0)
    TriggerEvent('bw_multichar:client:hideHUD', false)
    destroyPreviewCam()
    
    if data.entryType == 'illegal' then
        TriggerEvent('bw_illegal_entry:client:startSequence', data.gender)
    else
        if GetResourceState('qbx_spawn') ~= 'missing' then
            TriggerEvent('qb-spawn:client:setupSpawns')
            TriggerEvent('qb-spawn:client:openUI', true)
        else
            spawnDefault()
        end
    end
    
    cb("ok")
end)

RegisterNUICallback('deleteCharacter', function(data, cb)
    local success = lib.callback.await('qbx_core:server:deleteCharacter', false, data.citizenid)
    if success then
        cb({status = 'success'})
        -- Refresh UI
        local characters, amount = lib.callback.await('qbx_core:server:getCharacters')
        SendNUIMessage({ action = "openUI", characters = characters, maxChars = amount })
    else
        cb({status = 'error'})
    end
end)

RegisterNUICallback('previewPed', function(data, cb)
    previewPed(data.citizenid, data.coords)
    cb("ok")
end)

RegisterNUICallback('quitGame', function(data, cb)
    TriggerServerEvent('bw_multichar:server:disconnect')
    cb("ok")
end)

RegisterNUICallback('playSound', function(data, cb)
    PlaySoundFrontend(-1, data.sound, "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
    cb("ok")
end)

RegisterNetEvent('qbx_core:client:playerLoggedOut', function()
    openUI()
end)

CreateThread(function()
    while true do
        Wait(0)
        if NetworkIsSessionStarted() then
            pcall(function() exports.spawnmanager:setAutoSpawn(false) end)
            Wait(250)
            openUI()
            break
        end
    end
    while NetworkIsInTutorialSession() do
        SetEntityInvincible(PlayerPedId(), true)
        Wait(250)
    end
    SetEntityInvincible(PlayerPedId(), false)
end)
