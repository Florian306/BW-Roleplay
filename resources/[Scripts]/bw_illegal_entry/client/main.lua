local spawnedGuards = {}
local spawnedGuardBlips = {}
local spawnedProps = {}
local escapeBoatEntity = nil
local pursuitBoatEntity = nil
local pursuitDriverPed = nil
local eliasPed = nil
local mateoPed = nil
local nicoPed = nil
local activeObjectiveBlip = nil
local hasTalkedToElias = false
local hasFoundFuel = false
local storyCompleted = false
local chapter2Active = false
local hasTalkedToMateo = false
local hasRegisteredID = false
local isProgressActive = false
local progressCallback = nil

local function snapPedToGround(pedEntity)
    if not DoesEntityExist(pedEntity) then return end
    local coords = GetEntityCoords(pedEntity)
    local foundGround, zGround = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z + 10.0, false)
    if foundGround then
        SetEntityCoords(pedEntity, coords.x, coords.y, zGround, false, false, false, false)
    end
end

-- Apply Dirty / Tattered Refugee Clothing (Dirty Tank Top & Dirty Jeans)
local function setDirtyRefugeeClothing(ped, gender)
    local isFemale = (gender == 'Female' or gender == 1)
    if isFemale then
        SetPedComponentVariation(ped, 3, 15, 0, 0)  -- Bare Arms
        SetPedComponentVariation(ped, 8, 14, 0, 0)  -- Undershirt
        SetPedComponentVariation(ped, 11, 15, 1, 0) -- Dirty Stained Tank Top (Texture 1)
        SetPedComponentVariation(ped, 4, 1, 1, 0)   -- Stained Worn Jeans (Texture 1)
        SetPedComponentVariation(ped, 6, 35, 0, 0)  -- Barefoot / Dirty Feet
    else
        SetPedComponentVariation(ped, 3, 15, 0, 0)  -- Bare Arms
        SetPedComponentVariation(ped, 8, 15, 0, 0)  -- Undershirt
        SetPedComponentVariation(ped, 11, 15, 1, 0) -- Dirty Yellowed/Stained Tank Top (Texture 1)
        SetPedComponentVariation(ped, 4, 1, 1, 0)   -- Dirty Ripped/Stained Jeans (Texture 1)
        SetPedComponentVariation(ped, 6, 34, 0, 0)  -- Barefoot / Dirty Feet
    end
end

-- Objective Map Blip Helper
local function setObjectiveBlip(coords, sprite, color, text, flash)
    if DoesBlipExist(activeObjectiveBlip) then
        RemoveBlip(activeObjectiveBlip)
    end

    activeObjectiveBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(activeObjectiveBlip, sprite or 1)
    SetBlipDisplay(activeObjectiveBlip, 4)
    SetBlipScale(activeObjectiveBlip, 1.0)
    SetBlipColour(activeObjectiveBlip, color or 5)
    SetBlipAsShortRange(activeObjectiveBlip, false)
    if flash then SetBlipFlashes(activeObjectiveBlip, true) end
    
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(text or "Aufgabe")
    EndTextCommandSetBlipName(activeObjectiveBlip)
end

-- Custom NUI UI Helper Functions
local function showCustomBanner(title, subtitle, badge, icon, theme, duration)
    SendNUIMessage({
        action = "showBanner",
        title = title,
        subtitle = subtitle,
        badge = badge,
        icon = icon or 'fa-solid fa-triangle-exclamation',
        theme = theme or 'red',
        duration = duration or 7000
    })
end

exports('ShowBanner', function(title, subtitle, badge, icon, theme, duration)
    showCustomBanner(title, subtitle, badge, icon, theme, duration)
end)

RegisterNetEvent('bw_illegal_entry:client:showBanner', function(title, subtitle, badge, icon, theme, duration)
    showCustomBanner(title, subtitle, badge, icon, theme, duration)
end)

local function showCustomPrompt(key, text)
    SendNUIMessage({
        action = "showPrompt",
        key = key or 'E',
        text = text
    })
end

local function hideCustomPrompt()
    SendNUIMessage({ action = "hidePrompt" })
end

local function showCustomDialogue(speaker, text)
    SendNUIMessage({
        action = "showDialogue",
        speaker = speaker,
        text = text
    })
end

local function hideCustomDialogue()
    SendNUIMessage({ action = "hideDialogue" })
end

local function startCustomProgress(label, duration, cb)
    isProgressActive = true
    progressCallback = cb
    SendNUIMessage({
        action = "startProgress",
        label = label,
        duration = duration
    })
end

local isFakeIDModalOpen = false
local pendingFakeData = nil

RegisterNUICallback('closeFakeIDModal', function(data, cb)
    SetNuiFocus(false, false)
    isFakeIDModalOpen = false
    cb("ok")
end)

RegisterNUICallback('submitFakeID', function(data, cb)
    SetNuiFocus(false, false)
    isFakeIDModalOpen = false
    pendingFakeData = data
    cb("ok")
end)

RegisterNUICallback('progressComplete', function(data, cb)
    isProgressActive = false
    if progressCallback then
        local callbackRef = progressCallback
        progressCallback = nil
        callbackRef()
    end
    cb("ok")
end)

local function cleanupIllegalEntry()
    hideCustomPrompt()
    hideCustomDialogue()
    SendNUIMessage({ action = "hideProgress" })
    SendNUIMessage({ action = "hideBanner" })
    SendNUIMessage({ action = "hidePrologue" })
    SendNUIMessage({ action = "stopAlarm" })

    -- Stop Military Alarm Siren
    if IsAlarmPlaying("PORT_OF_LS_HEIST_FORT_ZANCUDO_ALARM") then
        StopAlarm("PORT_OF_LS_HEIST_FORT_ZANCUDO_ALARM", true)
    end

    if DoesBlipExist(activeObjectiveBlip) then
        RemoveBlip(activeObjectiveBlip)
        activeObjectiveBlip = nil
    end

    if DoesEntityExist(eliasPed) then
        DeleteEntity(eliasPed)
        eliasPed = nil
    end

    if DoesEntityExist(mateoPed) then
        DeleteEntity(mateoPed)
        mateoPed = nil
    end

    if DoesEntityExist(nicoPed) then
        DeleteEntity(nicoPed)
        nicoPed = nil
    end

    if DoesEntityExist(escapeBoatEntity) then
        local plate = GetVehicleNumberPlateText(escapeBoatEntity)
        if plate then
            TriggerServerEvent('bw_illegal_entry:server:removeBoatKeys', plate)
            pcall(function() exports['qs-vehiclekeys']:RemoveKeys(plate) end)
            TriggerEvent('vehiclekeys:client:RemoveKeys', plate)
        end
        DeleteEntity(escapeBoatEntity)
        escapeBoatEntity = nil
    end

    for _, guard in ipairs(spawnedGuards) do
        if DoesEntityExist(guard) then
            DeleteEntity(guard)
        end
    end
    spawnedGuards = {}

    for _, blip in ipairs(spawnedGuardBlips) do
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
    spawnedGuardBlips = {}

    for _, prop in ipairs(spawnedProps) do
        if DoesEntityExist(prop) then
            DeleteEntity(prop)
        end
    end
    spawnedProps = {}

    ClearTimecycleModifier()
    ShakeGameplayCam('HAND_SHAKE', 0.0)
    SetWeatherTypeNowPersist("CLEAR")

    -- Reset routing bucket back to main world (bucket 0)
    TriggerServerEvent('bw_illegal_entry:server:resetBucket')
end

-- CHAPTER 2: UNTERGETAUCHT IN LOS SANTOS (ILLEGAL IMMIGRANT QUEST)
local function startChapter2()
    chapter2Active = true
    hasTalkedToMateo = false
    hasRegisteredID = false

    local ped = PlayerPedId()

    -- Freeze Ped while Los Santos beach collision streams in 100%
    FreezeEntityPosition(ped, true)
    SetEntityVisible(ped, true)

    local lsLandCoords = vector4(-1605.0, -1040.0, 3.0, 240.0)
    SetEntityCoords(ped, lsLandCoords.x, lsLandCoords.y, lsLandCoords.z, false, false, false, false)
    SetEntityHeading(ped, lsLandCoords.w)

    RequestCollisionAtCoord(lsLandCoords.x, lsLandCoords.y, lsLandCoords.z)

    local lsTimeout = 0
    while not HasCollisionLoadedAroundEntity(ped) and lsTimeout < 40 do
        Wait(100)
        lsTimeout = lsTimeout + 1
    end

    snapPedToGround(ped)
    FreezeEntityPosition(ped, false)
    DoScreenFadeIn(1500)

    -- Spawn Mateo NPC at Del Perro Boardwalk
    local mateoModel = GetHashKey(Config.Chapter2.Mateo.model)
    lib.requestModel(mateoModel, 5000)
    mateoPed = CreatePed(4, mateoModel, Config.Chapter2.Mateo.coords.x, Config.Chapter2.Mateo.coords.y, Config.Chapter2.Mateo.coords.z, Config.Chapter2.Mateo.coords.w, true, false)
    snapPedToGround(mateoPed)
    FreezeEntityPosition(mateoPed, true)
    SetEntityInvincible(mateoPed, true)
    SetBlockingOfNonTemporaryEvents(mateoPed, true)
    TaskStartScenarioInPlace(mateoPed, "WORLD_HUMAN_LEANING", 0, true)

    -- Spawn Underground Forger Nico NPC in La Puerta alleyway
    local nicoModel = GetHashKey(Config.Chapter2.NicoForger.model)
    lib.requestModel(nicoModel, 5000)
    nicoPed = CreatePed(4, nicoModel, Config.Chapter2.NicoForger.coords.x, Config.Chapter2.NicoForger.coords.y, Config.Chapter2.NicoForger.coords.z, Config.Chapter2.NicoForger.coords.w, true, false)
    snapPedToGround(nicoPed)
    FreezeEntityPosition(nicoPed, true)
    SetEntityInvincible(nicoPed, true)
    SetBlockingOfNonTemporaryEvents(nicoPed, true)
    TaskStartScenarioInPlace(nicoPed, "WORLD_HUMAN_SMOKING", 0, true)

    -- Map Blip 1 for Chapter 2: Speak with Mateo
    setObjectiveBlip(vector3(Config.Chapter2.Mateo.coords.x, Config.Chapter2.Mateo.coords.y, Config.Chapter2.Mateo.coords.z), 480, 5, "💬 AUFGABE: Sprich mit Mateo am Del Perro Pier", true)

    -- Story Banner: Illegal Status Reminder
    showCustomBanner("KAPITEL 2: UNTERGETAUCHT", "Du bist ohne Papiere in Baden-Württemberg gelandet. Halte dich bedeckt!", "ILLEGALER STATUS", "fa-solid fa-user-ninja", "red", 9000)

    -- Chapter 2 Thread Loop
    CreateThread(function()
        while chapter2Active do
            local sleep = 500
            local playerCoords = GetEntityCoords(PlayerPedId())

            -- Step 1: Talk to Mateo
            if DoesEntityExist(mateoPed) and not hasTalkedToMateo then
                local mateoCoords = GetEntityCoords(mateoPed)
                local mateoDist = #(playerCoords - mateoCoords)

                if mateoDist < 3.5 and not isProgressActive then
                    sleep = 0
                    showCustomPrompt('E', 'Mit Mateo sprechen')
                    if IsControlJustPressed(0, 38) then
                        hideCustomPrompt()
                        hasTalkedToMateo = true

                        showCustomDialogue("MATEO (STRANDBEWOHNER)", "Psst... Leise! Du siehst aus, als wärst du ohne Papiere an Land geschwemmt worden. Vorsicht vor der Polizei – die suchen nach illegalen Einwanderern! Hier hast du 50$ Startgeld. Geh im Hafenviertel zum Untergrund-Fälscher 'Nico'... Er besorgt dir gefälschte Papiere, damit du im Schatten von Baden-Württemberg überleben kannst!")
                        Wait(9500)
                        hideCustomDialogue()

                        -- Give player 50$ starter cash from Mateo
                        TriggerServerEvent('bw_illegal_entry:server:giveStarterMoney', 50)

                        -- Map Blip 2: Underground Forger Nico
                        setObjectiveBlip(vector3(Config.Chapter2.NicoForger.coords.x, Config.Chapter2.NicoForger.coords.y, Config.Chapter2.NicoForger.coords.z), 500, 1, "🕵️ AUFGABE: Fälscher Nico im Hafenviertel aufsuchen", true)
                        showCustomBanner("SUCHE DEN FÄLSCHER", "Treffe Nico im Hafenviertel für gefälschte Papiere!", "FORTSCHRITT", "fa-solid fa-user-secret", "green", 7000)
                    end
                else
                    if mateoDist >= 3.5 and mateoDist < 5.0 then hideCustomPrompt() end
                end
            end

            -- Step 2: Obtain Fake ID from Underground Forger Nico (Custom NUI Form Modal)
            if hasTalkedToMateo and not hasRegisteredID then
                local nicoCoords = vector3(Config.Chapter2.NicoForger.coords.x, Config.Chapter2.NicoForger.coords.y, Config.Chapter2.NicoForger.coords.z)
                local nicoDist = #(playerCoords - nicoCoords)

                -- Dynamic Proximity Spawn for Nico NPC (Guarantees Nico is visible when player arrives)
                if nicoDist < 120.0 and not DoesEntityExist(nicoPed) then
                    local nicoModel = GetHashKey(Config.Chapter2.NicoForger.model)
                    lib.requestModel(nicoModel, 5000)
                    nicoPed = CreatePed(4, nicoModel, Config.Chapter2.NicoForger.coords.x, Config.Chapter2.NicoForger.coords.y, Config.Chapter2.NicoForger.coords.z, Config.Chapter2.NicoForger.coords.w, true, false)
                    SetEntityCoords(nicoPed, Config.Chapter2.NicoForger.coords.x, Config.Chapter2.NicoForger.coords.y, Config.Chapter2.NicoForger.coords.z, false, false, false, false)
                    SetEntityHeading(nicoPed, Config.Chapter2.NicoForger.coords.w)
                    FreezeEntityPosition(nicoPed, true)
                    SetEntityInvincible(nicoPed, true)
                    SetBlockingOfNonTemporaryEvents(nicoPed, true)
                    TaskStartScenarioInPlace(nicoPed, "WORLD_HUMAN_SMOKING", 0, true)
                end

                if nicoDist < 3.0 and not isProgressActive and not isFakeIDModalOpen then
                    sleep = 0
                    showCustomPrompt('E', 'Gefälschte Papiere ausfüllen & anfertigen')
                    if IsControlJustPressed(0, 38) then
                        hideCustomPrompt()
                        isFakeIDModalOpen = true
                        pendingFakeData = nil

                        -- Open Custom NUI Form Modal (No ox_lib needed!)
                        SetNuiFocus(true, true)
                        SendNUIMessage({ action = "showFakeIDModal" })

                        -- Wait until player submits or cancels form
                        while isFakeIDModalOpen do
                            Wait(100)
                        end

                        if pendingFakeData then
                            local fakeData = pendingFakeData
                            pendingFakeData = nil

                            TaskStartScenarioInPlace(PlayerPedId(), "WORLD_HUMAN_CLIPBOARD", 0, true)
                            startCustomProgress('Drucke gefälschte Papiere...', 5000, function()
                                ClearPedTasks(PlayerPedId())
                                hasRegisteredID = true
                                chapter2Active = false

                                showCustomDialogue("NICO (FÄLSCHER)", "Perfekt... Deine neue Identität lautet " .. fakeData.firstname .. " " .. fakeData.lastname .. ". Hier ist dein gefälschter Ausweis. Zeig ihn niemandem, der genauer hinschaut. Viel Glück!")
                                Wait(8000)
                                hideCustomDialogue()

                                -- Give player Fake ID with custom metadata
                                TriggerServerEvent('bw_illegal_entry:server:giveFakeID', fakeData)

                                if DoesBlipExist(activeObjectiveBlip) then
                                    RemoveBlip(activeObjectiveBlip)
                                    activeObjectiveBlip = nil
                                end

                                if DoesEntityExist(mateoPed) then DeleteEntity(mateoPed) mateoPed = nil end
                                if DoesEntityExist(nicoPed) then DeleteEntity(nicoPed) nicoPed = nil end

                                showCustomBanner("STORY QUEST ABGESCHLOSSEN", "Du hast gefälschte Papiere erhalten. Du lebst untergetaucht als " .. fakeData.firstname .. " " .. fakeData.lastname .. "!", "IM UNTERGRUND", "fa-solid fa-user-secret", "green", 10000)
                            end)
                        end
                    end
                else
                    if nicoDist >= 3.0 and nicoDist < 5.0 then hideCustomPrompt() end
                end
            end

            Wait(sleep)
        end
    end)
end

RegisterNetEvent('bw_illegal_entry:client:startSequence', function(gender)
    local ped = PlayerPedId()
    hasTalkedToElias = false
    hasFoundFuel = false
    storyCompleted = false
    
    -- Fade out completely
    DoScreenFadeOut(500)
    Wait(600)
    
    -- Trigger server wipe (money to 0, remove phone and id_card)
    TriggerServerEvent('bw_illegal_entry:server:wipeCharacter')
    
    -- Set private Routing Bucket for isolated illegal entry instance
    TriggerServerEvent('bw_illegal_entry:server:setBucket')
    
    -- Enable Cayo Perico Minimap & Request IPLs
    SetToggleMinimapHeistIsland(true)
    
    local cayoIpls = {
        "h4_islandairstrip",
        "h4_islandairstrip_props",
        "h4_islandx_mansion",
        "h4_islandx_mansion_props",
        "h4_islandx_props",
        "h4_islandxdock",
        "h4_islandxdock_props",
        "h4_islandxdock_water_hatch",
        "h4_islandx_terrains",
        "h4_islandx_barriers",
        "h4_islandx_sea_mines",
        "h4_islandx",
        "h4_islandx_disc_ground",
        "h4_islandx_fair",
        "h4_islandx_terrain_01",
        "h4_ne_barracks",
        "h4_nw_barracks",
        "h4_se_barracks",
        "h4_sw_barracks"
    }

    for i = 1, #cayoIpls do
        RequestIpl(cayoIpls[i])
    end

    -- Set default Freemode Ped Model (Male or Female)
    local defaultModel = (gender == 'Female' or gender == 1) and `mp_f_freemode_01` or `mp_m_freemode_01`
    lib.requestModel(defaultModel, 10000)
    SetPlayerModel(cache.playerId, defaultModel)
    SetModelAsNoLongerNeeded(defaultModel)
    ped = PlayerPedId()
    
    -- Apply Dirty / Ragged Refugee Outfit (No Custom Clothes UI)
    setDirtyRefugeeClothing(ped, gender)

    -- Freeze Ped & Load Terrain Collision to prevent falling through map
    FreezeEntityPosition(ped, true)
    SetEntityVisible(ped, true)
    SetEntityAlpha(ped, 255, false)

    -- Teleport player to Cayo beach
    SetEntityCoords(ped, Config.Spawn.coords.x, Config.Spawn.coords.y, Config.Spawn.coords.z + 1.0, false, false, false, false)
    SetEntityHeading(ped, Config.Spawn.coords.w)
    
    RequestCollisionAtCoord(Config.Spawn.coords.x, Config.Spawn.coords.y, Config.Spawn.coords.z)
    
    -- Wait until Cayo island ground collision is 100% loaded
    local loadTimeout = 0
    while not HasCollisionLoadedAroundEntity(ped) and loadTimeout < 30 do
        Wait(100)
        loadTimeout = loadTimeout + 1
    end
    snapPedToGround(ped)

    -- =========================================================================
    -- PHASE 1: HOLLYWOOD KINO-MODUS & SCHLEUSER-KUTTER IM UNWETTER
    -- =========================================================================
    SendNUIMessage({ action = "showCinema" })
    DisplayHud(false)
    DisplayRadar(false)
    TriggerEvent('hud:client:SetDisplay', false)
    TriggerEvent('codem-blackhudv2:SetDisplay', false)

    -- Set Stormy Night Weather & Water
    SetWeatherTypePersist("THUNDER")
    SetWeatherTypeNowPersist("THUNDER")
    NetworkOverrideClockTime(23, 14, 0)

    -- Spawn Smuggler Boat & Smuggler Captain NPC
    local smugglerBoatHash = `squalo`
    lib.requestModel(smugglerBoatHash, 10000)
    local boatSpawn = vector4(4950.0, -5100.0, 1.0, 220.0)
    local smugglerBoat = CreateVehicle(smugglerBoatHash, boatSpawn.x, boatSpawn.y, boatSpawn.z, boatSpawn.w, true, false)
    SetVehicleEngineOn(smugglerBoat, true, true, false)
    SetVehicleDoorsLocked(smugglerBoat, 1)

    local captainModel = `g_m_m_chiboss_01`
    lib.requestModel(captainModel, 10000)
    local captainPed = CreatePedInsideVehicle(smugglerBoat, 4, captainModel, -1, true, false)
    SetBlockingOfNonTemporaryEvents(captainPed, true)

    -- Warp Player into Smuggler Boat Passenger Seat
    ped = PlayerPedId()
    SetEntityVisible(ped, true)
    SetEntityAlpha(ped, 255, false)
    TaskWarpPedIntoVehicle(ped, smugglerBoat, 0)
    setDirtyRefugeeClothing(ped, gender)

    -- Captain Drives Boat Towards Cayo Perico
    TaskVehicleDriveToCoord(captainPed, smugglerBoat, 4840.0, -5170.0, 1.0, 25.0, 1, GetEntityModel(smugglerBoat), 16777216, 5.0, true)

    -- Typewriter Prologue Text
    SendNUIMessage({
        action = "showPrologue",
        time = "23:14 UHR — VOR DER KÜSTE VON CAYO PERICO",
        text = "Du hast dein gesamtes Erspartes an Schleuser gezahlt, um unbemerkt nach Baden-Württemberg zu gelangen. Doch die See ist rau... und El Rubios Gewässer sind hochgefährlich."
    })
    PlaySoundFrontend(-1, "HEIST_STATS_RESET", "HUD_AWARDS", true)

    DoScreenFadeIn(2000)
    Wait(5500)

    -- =========================================================================
    -- PHASE 2: SEEKUTTER-EXPLOSION & BLACKOUT
    -- =========================================================================
    if DoesEntityExist(smugglerBoat) then
        local expPos = GetOffsetFromEntityInWorldCoords(smugglerBoat, 0.0, -9.0, 0.0)
        AddExplosion(expPos.x, expPos.y, expPos.z, 2, 10.0, true, false, 3.0) -- Giant Water Explosion
        AddExplosion(expPos.x, expPos.y, expPos.z + 1.0, 10, 5.0, true, false, 2.0) -- Fireball
        PlaySoundFrontend(-1, "ScreenFlash", "Wavedbreak_Soundset", true)
        ShakeGameplayCam('DEATH_FAIL_IN_EFFECT_SHAKE', 2.0)

        SetVehicleEngineHealth(smugglerBoat, -4000.0)
        SetVehicleBurnout(smugglerBoat, true)
    end

    Wait(1200)
    DoScreenFadeOut(800)
    Wait(1000)

    SendNUIMessage({ action = "hidePrologue" })

    -- Cleanup Smuggler Boat & Captain
    if DoesEntityExist(smugglerBoat) then DeleteEntity(smugglerBoat) end
    if DoesEntityExist(captainPed) then DeleteEntity(captainPed) end

    -- =========================================================================
    -- PHASE 3: STRAND-AUFWACHEN, KARTELL-FESSELUNG & ABTRANSPORT
    -- =========================================================================
    SetEntityCoords(ped, Config.Spawn.coords.x, Config.Spawn.coords.y, Config.Spawn.coords.z + 1.0, false, false, false, false)
    SetEntityHeading(ped, Config.Spawn.coords.w)
    RequestCollisionAtCoord(Config.Spawn.coords.x, Config.Spawn.coords.y, Config.Spawn.coords.z)
    Wait(500)
    snapPedToGround(ped)
    SetEntityHealth(ped, 135) -- Injured state

    -- Put player lying flat on beach sand as screen fades in
    lib.requestAnimDict('amb@world_human_sunbathe@male@back@idle_a', 5000)
    TaskPlayAnim(ped, 'amb@world_human_sunbathe@male@back@idle_a', 'idle_a', 8.0, 8.0, -1, 1, 0, false, false, false)

    -- Spawn Cartel Capture Officer & SUV
    local officerModel = `g_m_y_mexgang_01`
    lib.requestModel(officerModel, 5000)
    local officerPed = CreatePed(4, officerModel, Config.Spawn.coords.x + 6.0, Config.Spawn.coords.y + 4.0, Config.Spawn.coords.z, 200.0, true, false)
    snapPedToGround(officerPed)
    SetBlockingOfNonTemporaryEvents(officerPed, true)

    local suvModel = `granger`
    lib.requestModel(suvModel, 5000)
    local cartelSUV = CreateVehicle(suvModel, Config.Spawn.coords.x + 10.0, Config.Spawn.coords.y + 8.0, Config.Spawn.coords.z + 0.5, 200.0, true, false)
    SetVehicleEngineOn(cartelSUV, true, true, false)

    DoScreenFadeIn(2000)
    Wait(1000)

    -- Officer approaches and handcuffs player
    TaskGoToEntity(officerPed, ped, -1, 1.5, 2.0, 1073741824, 0)
    Wait(2000)

    lib.requestAnimDict('mp_arresting', 3000)
    TaskPlayAnim(officerPed, 'mp_arresting', 'a_uncuff', 8.0, 8.0, 2000, 0, 0, false, false, false)
    PlaySoundFrontend(-1, "Cuff", "DLC_HEIST_BIOLAB_PREP_HACKING_SOUNDS", true)
    Wait(1500)

    SetEnableHandcuffs(ped, true)
    showCustomBanner("KAPITEL 1: DER SCHIFFBRUCH", "Du wurdest an den Strand geschwemmt und von Kartellwachen aufgegriffen!", "GEFANGEN", "fa-solid fa-handcuffs", "red", 7000)

    -- Transport to Camp inside SUV
    TaskWarpPedIntoVehicle(officerPed, cartelSUV, -1)
    TaskWarpPedIntoVehicle(ped, cartelSUV, 1)

    TaskVehicleDriveToCoord(officerPed, cartelSUV, Config.EliasComrade.coords.x - 5.0, Config.EliasComrade.coords.y - 5.0, Config.EliasComrade.coords.z, 15.0, 1, GetEntityModel(cartelSUV), 16777216, 4.0, true)
    Wait(6500)

    -- Uncuff player & end cinema mode at camp
    TaskLeaveVehicle(ped, cartelSUV, 0)
    TaskLeaveVehicle(officerPed, cartelSUV, 0)
    Wait(1500)
    SetEnableHandcuffs(ped, false)
    ClearPedTasks(ped)
    snapPedToGround(ped)

    if DoesEntityExist(cartelSUV) then DeleteEntity(cartelSUV) end
    if DoesEntityExist(officerPed) then DeleteEntity(officerPed) end

    -- Hide Cinema Bars & Restore HUD
    SendNUIMessage({ action = "hideCinema" })
    DisplayHud(true)
    DisplayRadar(true)
    TriggerEvent('hud:client:SetDisplay', true)
    TriggerEvent('codem-blackhudv2:SetDisplay', true)
    TriggerEvent('bw_multichar:client:hideHUD', false)

    -- Spawn Injured Comrade NPC Elias
    if Config.EliasComrade and Config.EliasComrade.enabled then
        local eliasModel = GetHashKey(Config.EliasComrade.model)
        lib.requestModel(eliasModel, 5000)
        eliasPed = CreatePed(4, eliasModel, Config.EliasComrade.coords.x, Config.EliasComrade.coords.y, Config.EliasComrade.coords.z, Config.EliasComrade.coords.w, true, false)
        snapPedToGround(eliasPed)
        SetEntityHealth(eliasPed, 105)
        FreezeEntityPosition(eliasPed, true)
        SetEntityInvincible(eliasPed, true)
        SetBlockingOfNonTemporaryEvents(eliasPed, true)
        
        lib.requestAnimDict('amb@world_human_sunbathe@male@back@idle_a', 3000)
        TaskPlayAnim(eliasPed, 'amb@world_human_sunbathe@male@back@idle_a', 'idle_a', 8.0, 8.0, -1, 1, 0, false, false, false)
    end
    
    -- Spawn Burning Wreckage Props & Supply Crate
    local crateHash = GetHashKey(Config.SupplyCrate.prop)
    lib.requestModel(crateHash, 5000)
    local crateProp = CreateObject(crateHash, Config.SupplyCrate.coords.x, Config.SupplyCrate.coords.y, Config.SupplyCrate.coords.z, false, false, false)
    PlaceObjectOnGroundProperly(crateProp)
    table.insert(spawnedProps, crateProp)

    local fireHash = GetHashKey('prop_beach_fire')
    lib.requestModel(fireHash, 5000)
    local fireProp = CreateObject(fireHash, Config.Spawn.coords.x + 2.0, Config.Spawn.coords.y - 1.5, Config.Spawn.coords.z - 0.5, false, false, false)
    PlaceObjectOnGroundProperly(fireProp)
    table.insert(spawnedProps, fireProp)

    -- Spawn Cartel Guards (Standing Properly Grounded & Targetable)
    if Config.CartelGuards.enabled then
        local guardModel = GetHashKey(Config.CartelGuards.model)
        lib.requestModel(guardModel, 5000)
        for _, gLoc in ipairs(Config.CartelGuards.locations) do
            local guard = CreatePed(4, guardModel, gLoc.x, gLoc.y, gLoc.z, gLoc.w, true, false)
            GiveWeaponToPed(guard, GetHashKey(Config.CartelGuards.weapon), 250, false, true)
            SetPedArmour(guard, 50)
            SetPedAccuracy(guard, 40)
            SetPedHearingRange(guard, 15.0)
            SetPedSeeingRange(guard, 20.0)
            
            -- Place guard firmly on the ground surface
            SetEntityCoords(guard, gLoc.x, gLoc.y, gLoc.z, false, false, false, false)
            SetEntityHeading(guard, gLoc.w)
            snapPedToGround(guard)
            FreezeEntityPosition(guard, true)
            TaskStartScenarioInPlace(guard, "WORLD_HUMAN_GUARD_STAND", 0, true)
            table.insert(spawnedGuards, guard)

            -- Add Red Enemy Blip on Minimap & Map
            local gBlip = AddBlipForEntity(guard)
            SetBlipSprite(gBlip, 274) -- Enemy Red Blip
            SetBlipColour(gBlip, 1)   -- Red
            SetBlipScale(gBlip, 0.85)
            BeginTextCommandSetBlipName("STRING")
            AddTextComponentString("🔴 Kartell-Wache")
            EndTextCommandSetBlipName(gBlip)
            table.insert(spawnedGuardBlips, gBlip)

            -- Register ox_target option for silent takedown
            pcall(function()
                exports.ox_target:addLocalEntity(guard, {
                    {
                        name = 'takedown_guard_' .. guard,
                        icon = 'fa-solid fa-skull',
                        label = 'Wache leise ausschalten',
                        distance = 2.2,
                        canInteract = function(entity)
                            return DoesEntityExist(entity) and not IsEntityDead(entity)
                        end,
                        onSelect = function(data)
                            local targetPed = data.entity
                            if not DoesEntityExist(targetPed) or IsEntityDead(targetPed) then return end

                            local pPed = PlayerPedId()
                            TaskTurnPedToFaceEntity(pPed, targetPed, 800)
                            Wait(300)

                            lib.requestAnimDict('melee@unarmed@streamed_core', 3000)
                            TaskPlayAnim(pPed, 'melee@unarmed@streamed_core', 'ground_attack_0_pt1', 8.0, 8.0, 1200, 0, 0, false, false, false)

                            startCustomProgress('Wache leise ausschalten...', 1200, function()
                                ClearPedTasks(pPed)
                                FreezeEntityPosition(targetPed, false)
                                SetEntityHealth(targetPed, 0)
                                SetPedToRagdoll(targetPed, 4000, 4000, 0, true, true, false)

                                if DoesBlipExist(gBlip) then
                                    RemoveBlip(gBlip)
                                end

                                showCustomBanner("WACHE AUSGESCHALTET", "Du hast die Kartellwache lautlos ausgeschaltet!", "LAUTLOS", "fa-solid fa-user-ninja", "green", 4000)
                            end)
                        end
                    }
                })
            end)
        end
    end

    -- Spawn Escape Boat
    if Config.EscapeBoat.enabled then
        local boatHash = GetHashKey(Config.EscapeBoat.model)
        lib.requestModel(boatHash, 5000)
        escapeBoatEntity = CreateVehicle(boatHash, Config.EscapeBoat.coords.x, Config.EscapeBoat.coords.y, Config.EscapeBoat.coords.z, Config.EscapeBoat.coords.w, true, false)
        SetVehicleEngineOn(escapeBoatEntity, false, true, true)
        SetVehicleDoorsLocked(escapeBoatEntity, 2)
        pcall(function() exports['LegacyFuel']:SetFuel(escapeBoatEntity, 0.0) end)
    end

    -- SET FIRST OBJECTIVE MAP BLIP: Talk to Elias
    if Config.EliasComrade and Config.EliasComrade.enabled then
        setObjectiveBlip(vector3(Config.EliasComrade.coords.x, Config.EliasComrade.coords.y, Config.EliasComrade.coords.z), 126, 5, "💬 AUFGABE: Mit Elias sprechen", true)
    else
        setObjectiveBlip(Config.SupplyCrate.coords, 501, 5, "📦 AUFGABE: Schiffstrümmer durchsuchen", true)
    end

    -- Cinematic Camera Blur & Fade In while player is lying flat on beach
    SetTimecycleModifier("scanline_cam_cheap")
    ShakeGameplayCam('HAND_SHAKE', 1.2)
    DoScreenFadeIn(2000)
    Wait(1500)

    -- REALISTIC STANDING UP ANIMATION FROM GROUND (PHYSICALLY GETTING UP OFF THE BEACH SAND)
    FreezeEntityPosition(ped, false)
    lib.requestAnimDict('missarmenian2', 5000)
    TaskPlayAnim(ped, 'missarmenian2', 'corpse_search_exit_ped', 8.0, -8.0, -1, 0, 0, false, false, false)
    
    -- CUSTOM NUI DRAMATIC STORY BANNER
    showCustomBanner("KAPITEL 1: DER SCHIFFBRUCH", "Dein Schmugglerschiff wurde von El Rubios Wachen versenkt. Überlebe!", "STORY MISSION", "fa-solid fa-skull-crossbones", "red", 9000)

    Wait(3500)
    ClearPedTasks(ped)
    ClearTimecycleModifier()

    -- Interactive Quest Loop
    CreateThread(function()
        while not storyCompleted do
            local sleep = 500
            local playerCoords = GetEntityCoords(PlayerPedId())
            
            -- Step 0: Check Elias Dialogue Interaction
            if DoesEntityExist(eliasPed) and not hasTalkedToElias then
                local eliasCoords = GetEntityCoords(eliasPed)
                local eliasDist = #(playerCoords - eliasCoords)
                
                if eliasDist < 3.5 and not isProgressActive then
                    sleep = 0
                    showCustomPrompt('E', 'Mit Elias sprechen')
                    if IsControlJustPressed(0, 38) then -- E key
                        hideCustomPrompt()
                        hasTalkedToElias = true
                        
                        -- GIVE PLAYER SNS PISTOL WITH 6 BULLETS IN INVENTORY
                        TriggerServerEvent('bw_illegal_entry:server:givePistol')

                        showCustomDialogue("ELIAS (SCHLEUSER)", "Hör zu... ich schaffe es nicht mehr. Das Kartell hat die Explosion gehört! Hier, nimm meine alte SNS-Pistole... sie hat nur noch 6 Schuss. In der Holzkiste dort liegt ein Benzinkanister. Nimm den Treibstoff, eile zum Fluchtboot am Steg... und flüchte!")
                        Wait(8000)
                        hideCustomDialogue()

                        -- SET NEXT OBJECTIVE MAP BLIP: Search Supply Crate
                        setObjectiveBlip(Config.SupplyCrate.coords, 501, 5, "📦 AUFGABE: Schiffstrümmer durchsuchen", true)
                    end
                else
                    if eliasDist >= 3.5 and eliasDist < 5.0 then hideCustomPrompt() end
                end
            end

            -- Step 1: Check Supply Crate Interaction
            if not hasFoundFuel and (hasTalkedToElias or not Config.EliasComrade.enabled) then
                local crateDist = #(playerCoords - Config.SupplyCrate.coords)
                if crateDist < 2.5 and not isProgressActive then
                    sleep = 0
                    showCustomPrompt('E', 'Schiffstrümmer durchsuchen')
                    if IsControlJustPressed(0, 38) then -- E key
                        hideCustomPrompt()
                        
                        TaskStartScenarioInPlace(PlayerPedId(), "PROP_HUMAN_BUM_BIN", 0, true)
                        startCustomProgress('Durchsuche Schiffstrümmer...', 4000, function()
                            ClearPedTasks(PlayerPedId())
                            hasFoundFuel = true
                            GiveWeaponToPed(PlayerPedId(), GetHashKey('WEAPON_PETROLCAN'), 100, false, true)
                            SetCurrentPedWeapon(PlayerPedId(), GetHashKey('WEAPON_PETROLCAN'), true)
                            
                            showCustomBanner("TREIBSTOFF GEBORGEN", "Du hast Kanister & Diebwerkzeug geborgen. Eile zum Fluchtboot!", "FORTSCHRITT", "fa-solid fa-gas-pump", "green", 6000)
                            
                            -- SET SECOND OBJECTIVE MAP BLIP: Escape Boat Refuel
                            setObjectiveBlip(vector3(Config.EscapeBoat.coords.x, Config.EscapeBoat.coords.y, Config.EscapeBoat.coords.z), 427, 3, "🚤 AUFGABE: Fluchtboot betanken & starten", true)
                        end)
                    end
                else
                    if crateDist >= 2.5 and crateDist < 4.0 then hideCustomPrompt() end
                end
            end

            -- Step 2: Check Escape Boat Interaction
            if hasFoundFuel and DoesEntityExist(escapeBoatEntity) then
                local boatCoords = GetEntityCoords(escapeBoatEntity)
                local boatDist = #(playerCoords - boatCoords)
                
                if boatDist < 3.5 and not isProgressActive then
                    sleep = 0
                    showCustomPrompt('E', 'Boot betanken & Zündung überbrücken')
                    if IsControlJustPressed(0, 38) then -- E key
                        hideCustomPrompt()
                        
                        TaskTurnPedToFaceEntity(PlayerPedId(), escapeBoatEntity, 1000)
                        Wait(500)
                        
                        lib.requestAnimDict('weapon@w_sp_jerrycan', 3000)
                        TaskPlayAnim(PlayerPedId(), 'weapon@w_sp_jerrycan', 'fire', 8.0, 8.0, -1, 1, 0, false, false, false)
                        
                        startCustomProgress('Betanke Boot & überbrücke Zündung...', 5000, function()
                            ClearPedTasks(PlayerPedId())
                            RemoveWeaponFromPed(PlayerPedId(), GetHashKey('WEAPON_PETROLCAN'))
                            
                            SetVehicleEngineOn(escapeBoatEntity, true, true, false)
                            SetVehicleDoorsLocked(escapeBoatEntity, 1)
                            SetVehicleNeedsToBeHotwired(escapeBoatEntity, false)
                            SetVehicleUndriveable(escapeBoatEntity, false)
                            pcall(function() exports['LegacyFuel']:SetFuel(escapeBoatEntity, Config.EscapeBoat.fuel) end)
                            
                            -- GIVE VEHICLE KEYS CLEANLY TO INVENTORY & VEHICLEKEYS SYSTEM
                            local plate = GetVehicleNumberPlateText(escapeBoatEntity)
                            local cleanPlate = string.gsub(plate, "^%s*(.-)%s*$", "%1")
                            local modelName = GetDisplayNameFromVehicleModel(GetEntityModel(escapeBoatEntity))

                            TriggerServerEvent('bw_illegal_entry:server:giveBoatKey', plate)
                            TriggerEvent('vehiclekeys:client:SetOwner', plate)
                            TriggerEvent('vehiclekeys:client:SetOwner', cleanPlate)
                            
                            pcall(function() exports['qs-vehiclekeys']:GiveKeys(plate, modelName, true) end)
                            pcall(function() exports['qs-vehiclekeys']:GiveKeys(cleanPlate, modelName, true) end)

                            -- Keep boat engine running and prevent hotwire prompt
                            CreateThread(function()
                                while chapter1Active and DoesEntityExist(escapeBoatEntity) do
                                    Wait(250)
                                    SetVehicleNeedsToBeHotwired(escapeBoatEntity, false)
                                    if IsPedInVehicle(PlayerPedId(), escapeBoatEntity, false) then
                                        SetVehicleEngineOn(escapeBoatEntity, true, true, false)
                                        SetVehicleNeedsToBeHotwired(escapeBoatEntity, false)
                                    end
                                end
                            end)
                            
                            -- START GTA V NATIVE FORT ZANCUDO MILITARY INTRUDER ALARM
                            if not IsAlarmPlaying("PORT_OF_LS_HEIST_FORT_ZANCUDO_ALARM") then
                                PrepareAlarm("PORT_OF_LS_HEIST_FORT_ZANCUDO_ALARM")
                                StartAlarm("PORT_OF_LS_HEIST_FORT_ZANCUDO_ALARM", true)
                            end

                            -- ALARM CUSTOM BANNER
                            showCustomBanner("ALARM! KARTEL-ANGRIFF!", "Flüchte aufs offene Meer Richtung Baden-Württemberg!", "GEFAHR", "fa-solid fa-triangle-exclamation", "red", 7000)
                            
                            -- SET THIRD OBJECTIVE MAP BLIP: Escape to Sea
                            setObjectiveBlip(vector3(-1605.0, -1040.0, 0.0), 38, 1, "🌊 AUFGABE: Aufs Meer flüchten (Richtung Baden-Württemberg)", true)
                            
                            -- UNFREEZE GUARDS & RUSH ATTACK PLAYER AT BOAT
                            for _, guard in ipairs(spawnedGuards) do
                                if DoesEntityExist(guard) then
                                    FreezeEntityPosition(guard, false)
                                    ClearPedTasks(guard)
                                    TaskGoToEntity(guard, escapeBoatEntity, -1, 2.0, 4.0, 1073741824, 0)
                                    TaskCombatPed(guard, PlayerPedId(), 0, 16)
                                end
                            end
                            
                            -- Spawn 2 additional cartel guards rushing down the rocks
                            local guardModel = GetHashKey(Config.CartelGuards.model)
                            lib.requestModel(guardModel, 3000)
                            local rushGuard1 = CreatePed(4, guardModel, 4825.0, -5140.0, 2.5, 90.0, true, false)
                            local rushGuard2 = CreatePed(4, guardModel, 4830.0, -5135.0, 2.5, 180.0, true, false)
                            for _, rGuard in ipairs({rushGuard1, rushGuard2}) do
                                GiveWeaponToPed(rGuard, GetHashKey('WEAPON_PISTOL'), 250, false, true)
                                snapPedToGround(rGuard)
                                TaskCombatPed(rGuard, PlayerPedId(), 0, 16)
                                table.insert(spawnedGuards, rGuard)
                            end

                            -- SPAWN HOSTILE CARTEL PURSUIT BOAT ON WATER & CHASE PLAYER WITH BOAT NATIVES
                            if Config.PursuitBoat.enabled then
                                local pBoatModel = GetHashKey(Config.PursuitBoat.model)
                                lib.requestModel(pBoatModel, 5000)
                                local pBoat = CreateVehicle(pBoatModel, Config.PursuitBoat.coords.x, Config.PursuitBoat.coords.y, Config.PursuitBoat.coords.z, Config.PursuitBoat.coords.w, true, false)
                                SetVehicleEngineOn(pBoat, true, true, false)
                                SetVehicleForwardSpeed(pBoat, 25.0)
                                table.insert(spawnedProps, pBoat)
                                pursuitBoatEntity = pBoat

                                local pDriver = CreatePed(4, guardModel, Config.PursuitBoat.coords.x, Config.PursuitBoat.coords.y, Config.PursuitBoat.coords.z, 0.0, true, false)
                                local pShooter = CreatePed(4, guardModel, Config.PursuitBoat.coords.x, Config.PursuitBoat.coords.y, Config.PursuitBoat.coords.z, 0.0, true, false)

                                SetPedIntoVehicle(pDriver, pBoat, -1)
                                SetPedIntoVehicle(pShooter, pBoat, 0)
                                SetDriverAbility(pDriver, 1.0)
                                SetDriverAggressiveness(pDriver, 1.0)
                                GiveWeaponToPed(pShooter, GetHashKey('WEAPON_MICROSMG'), 500, false, true)

                                TaskVehicleChase(pDriver, PlayerPedId())
                                TaskBoatMission(pDriver, pBoat, 0, PlayerPedId(), 0.0, 0.0, 0.0, 9, 50.0, 786469, 5.0, 1)
                                TaskCombatPed(pShooter, PlayerPedId(), 0, 16)
                                SetPedKeepTask(pDriver, true)
                                SetPedKeepTask(pShooter, true)

                                pursuitDriverPed = pDriver
                                table.insert(spawnedGuards, pDriver)
                                table.insert(spawnedGuards, pShooter)
                            end
                            
                            -- Put player into driver seat automatically
                            TaskWarpPedIntoVehicle(PlayerPedId(), escapeBoatEntity, -1)
                            
                            -- Set Waypoint to Los Santos Coast
                            SetNewWaypoint(-1605.0, -1040.0)
                        end)
                    end
                else
                    if boatDist >= 3.5 and boatDist < 5.0 then hideCustomPrompt() end
                end
            end

            -- DYNAMIC SPATIAL SIREN VOLUME CONTROL BASED ON DISTANCE FROM CAYO PERICO
            local cayoCenter = vec3(4840.0, -5170.0, 2.0)
            local distFromCayo = #(playerCoords - cayoCenter)

            if hasFoundFuel then
                local maxSirenDist = 800.0
                if distFromCayo < maxSirenDist then
                    local volume = 1.0 - (distFromCayo / maxSirenDist)
                    SendNUIMessage({ action = "setAlarmVolume", volume = volume })
                else
                    SendNUIMessage({ action = "setAlarmVolume", volume = 0.0 })
                end

                -- Keep Kartell Pursuit Boat aggressively chasing player's boat
                if pursuitDriverPed and DoesEntityExist(pursuitDriverPed) and not IsEntityDead(pursuitDriverPed) then
                    TaskVehicleChase(pursuitDriverPed, PlayerPedId())
                    TaskCombatPed(pursuitDriverPed, PlayerPedId(), 0, 16)
                end
            end

            -- Step 3: Check Escape Completion (Reaching Open Ocean / Distance from Cayo)
            if hasFoundFuel and distFromCayo > 1200.0 then
                storyCompleted = true
                hideCustomPrompt()
                
                -- Smooth Cinematic Fade Out while driving into open ocean
                DoScreenFadeOut(1000)
                Wait(1200)

                -- Restore Minimap to Los Santos Map
                SetToggleMinimapHeistIsland(false)
                
                -- Clean up Cayo entities & reset routing bucket back to main world
                cleanupIllegalEntry()
                
                Wait(500)

                -- START CHAPTER 2 STORY QUEST IN LOS SANTOS (WITH FULL COLLISION LOADING)!
                startChapter2()
                break
            end
            
            Wait(sleep)
        end
    end)
end)

-- Developer Commands to quickly restart/test illegal entry sequence
RegisterCommand('testillegal', function()
    cleanupIllegalEntry()
    Wait(500)
    TriggerEvent('bw_illegal_entry:client:startSequence', 'Male')
end, false)

RegisterCommand('testentry', function()
    cleanupIllegalEntry()
    Wait(500)
    TriggerEvent('bw_illegal_entry:client:startSequence', 'Male')
end, false)
