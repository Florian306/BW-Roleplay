-- ============================================================================
-- UniCore Banking - Client Interactions (ox_target)
-- ============================================================================

local bankZones = {}
local atmZones = {}

-- ============================================================================
-- BANK INTERACTIONS
-- ============================================================================

CreateThread(function()
    -- Wait for ox_target to be ready
    while not exports.ox_target do
        Wait(100)
    end

    -- Create bank interactions
    for i, bank in ipairs(Config.Locations.Banks) do
        local zoneId = 'bank_' .. i

        exports.ox_target:addSphereZone({
            coords = bank.coords,
            radius = Config.Interaction.Distance,
            options = {
                {
                    name = zoneId,
                    icon = 'fas fa-university',
                    label = L('open_banking'),
                    onSelect = function()
                        Banking.Client.OpenBanking(false, nil) -- false = not an ATM, nil = auto-detect bank
                    end
                }
            }
        })

        bankZones[#bankZones + 1] = zoneId

        -- Create blip if enabled
        if bank.blip and bank.blip.enabled then
            local blip = AddBlipForCoord(bank.coords.x, bank.coords.y, bank.coords.z)
            SetBlipSprite(blip, bank.blip.sprite or Config.Interaction.BlipSprite)
            SetBlipDisplay(blip, 4)
            SetBlipScale(blip, bank.blip.scale or Config.Interaction.BlipScale)
            SetBlipColour(blip, bank.blip.color or Config.Interaction.BlipColor)
            SetBlipAsShortRange(blip, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentString(bank.blip.label or bank.name)
            EndTextCommandSetBlipName(blip)
        end
    end

    Banking.Info('Created', #bankZones, 'bank interactions')
end)

-- ============================================================================
-- ATM INTERACTIONS
-- ============================================================================

local LocalATMs = {}

RegisterNetEvent('unicore_banking:client:receiveActiveATMs', function(atms)
    LocalATMs = {}
    for id, atm in pairs(atms) do
        if atm.isPreplaced then
            local key = string.format("atm_%.2f_%.2f", atm.coords.x, atm.coords.y)
            LocalATMs[key] = atm
        end
    end
end)

CreateThread(function()
    local _ESX = ESX
    if GetResourceState('es_extended') == 'started' then
        while not _ESX.IsPlayerLoaded() do Wait(500) end
    else
        while not LocalPlayer.state.isLoggedIn do Wait(500) end
    end
    TriggerServerEvent('unicore_banking:server:requestActiveATMs')
end)

local function GetATMDataForEntity(entity)
    if not entity or entity == 0 then return nil end
    -- 1. Try StateBag (player-placed ATMs have this due to OneSync)
    local succ, stateBag = pcall(function() return Entity(entity).state end)
    if succ and stateBag and stateBag.atmData then
        return stateBag.atmData
    end
    -- 2. Try LocalATMs cache (static map props / pre-placed ATMs)
    local coords = GetEntityCoords(entity)
    local key = string.format("atm_%.2f_%.2f", coords.x, coords.y)
    return LocalATMs[key]
end

CreateThread(function()
    -- Wait for ox_target to be ready
    while not exports.ox_target do
        Wait(100)
    end
    Wait(500) -- Small delay to ensure all Configs are parsed

    print("[Banking DEBUG] Config.ATMTycoon present in interactions:", Config.ATMTycoon ~= nil,
        Config.ATMTycoon and Config.ATMTycoon.Enabled)

    -- Add ATM model interactions
    for _, model in ipairs(Config.Locations.ATMModels) do
        local options = {
            {
                name = 'atm_interact',
                icon = 'fas fa-credit-card',
                label = L('open_banking'),
                onSelect = function(data)
                    local atmData = GetATMDataForEntity(data.entity)
                    local atmId = atmData and atmData.id or nil

                    -- Check if player has card
                    Banking.Client.HasCard(function(hasCard)
                        if hasCard then
                            Banking.Client.OpenBanking(true, false, atmId) -- true = isAtm, false = isAtBank
                        end
                    end)
                end
            }
        }

        if Config.ATMTycoon and Config.ATMTycoon.Enabled then
            table.insert(options, {
                name = 'buy_atm',
                icon = 'fas fa-shopping-cart',
                label = 'ATM Kaufen', -- Wir fügen den Preis gleich client-seitig hartcodiert ein
                canInteract = function(entity, distance, coords, name)
                    return GetATMDataForEntity(entity) == nil
                end,
                onSelect = function(data)
                    print("[Banking DEBUG] 'ATM Kaufen' clicked. Preparing to send event.")
                    local entity = data.entity
                    local coords = GetEntityCoords(entity)
                    local heading = GetEntityHeading(entity)
                    local pData = {
                        x = coords.x,
                        y = coords.y,
                        z = coords.z,
                        h = heading,
                        model = GetEntityModel(entity)
                    }
                    print("[Banking DEBUG] Triggering unicore_banking:server:buyPreplacedATM with data:",
                        json.encode(pData))
                    TriggerServerEvent('unicore_banking:server:buyPreplacedATM', pData)
                end
            })

            table.insert(options, {
                name = 'manage_atm',
                icon = 'fas fa-cogs',
                label = 'ATM Verwalten',
                canInteract = function(entity, distance, coords, name)
                    local atmData = GetATMDataForEntity(entity)
                    if not atmData then return false end

                    local _ESX = ESX
                    local PlayerData = _ESX.GetPlayerData()
                    return PlayerData.identifier == atmData.owner
                end,
                onSelect = function(data)
                    local atmData = GetATMDataForEntity(data.entity)
                    if not atmData then return end

                    -- Check if player is the owner
                    local _ESX = ESX
                    local PlayerData = _ESX.GetPlayerData()
                    if PlayerData.identifier ~= atmData.owner then
                        lib.notify({ type = 'error', description = 'Dieser Automat gehört dir nicht!' })
                        return
                    end

                    SetNuiFocus(true, true)
                    SendNUIMessage({
                        action = "openAtmManagement",
                        atmData = atmData
                    })
                end
            })

            -- Geldkassette einlegen (wenn Spieler Besitzer ist)
            table.insert(options, {
                name = 'insert_cassette',
                icon = 'fas fa-money-bill-wave',
                label = 'Geldkassette einlegen',
                distance = 1.5,
                canInteract = function(entity, distance, coords, name)
                    local atmData = GetATMDataForEntity(entity)
                    if not atmData then return false end

                    local _ESX = ESX
                    local PlayerData = _ESX.GetPlayerData()
                    return PlayerData.identifier == atmData.owner
                end,
                onSelect = function(data)
                    local atmData = GetATMDataForEntity(data.entity)
                    if not atmData then return end

                    TriggerServerEvent('unicore_banking:server:insertCassette', atmData.id)
                end
            })
        end

        exports.ox_target:addModel(model, options)
    end

    Banking.Info('Created ATM interactions for models')
end)

-- ============================================================================
-- CLEANUP
-- ============================================================================

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end

    -- Remove all zones
    for _, zoneId in ipairs(bankZones) do
        exports.ox_target:removeZone(zoneId)
    end


    -- Remove model interactions
    for _, model in ipairs(Config.Locations.ATMModels) do
        exports.ox_target:removeModel(model, 'atm_interact')
    end
end)

-- ============================================================================
-- ATM TYCOON EVENTS
-- ============================================================================

RegisterNetEvent('unicore_banking:client:atmStateUpdate', function(atmData)
    if atmData.isPreplaced then
        -- Update the local cache for pre-placed machines
        local key = string.format("atm_%.2f_%.2f", atmData.coords.x, atmData.coords.y)
        LocalATMs[key] = atmData
    else
        -- For player-placed ATMs, we can also try to update the local entity state if it exists
        local coords = atmData.coords
        local searchString = vector3(coords.x, coords.y, coords.z)

        local pool = GetGamePool('CObject')
        for i = 1, #pool do
            local ent = pool[i]
            if GetEntityModel(ent) == atmData.model then
                local entCoords = GetEntityCoords(ent)
                local dist = #(entCoords - searchString)

                if dist < 1.0 then
                    Entity(ent).state.atmData = atmData
                    break
                end
            end
        end
    end
end)

RegisterNUICallback('focusOff', function(data, cb)
    SetNuiFocus(false, false)
    if cb then cb('ok') end
end)

RegisterNUICallback('atmTycoonAction', function(data, cb)
    local action = data.action
    local atmId = data.atmId

    if action == 'fill' then
        local input = lib.inputDialog('Bargeld Einlegen', {
            { type = 'number', label = 'Betrag', description = 'Wie viel Bargeld soll in den Automaten gelegt werden?', required = true, icon = 'money-bill-wave' }
        })
        if input and input[1] then
            TriggerServerEvent('unicore_banking:server:atmTycoonAction', 'fill', atmId, input[1])
        end
    elseif action == 'withdraw' then
        local input = lib.inputDialog('Bargeld Entnehmen', {
            { type = 'number', label = 'Betrag', description = 'Wie viel Bargeld soll aus dem Automaten entnommen werden?', required = true, icon = 'hand-holding-usd' }
        })
        if input and input[1] then
            TriggerServerEvent('unicore_banking:server:atmTycoonAction', 'withdraw', atmId, input[1])
        end
    elseif action == 'fee' then
        local input = lib.inputDialog('Gebühr Ändern', {
            { type = 'number', label = 'Prozentsatz (%)', description = 'Die gewählte Abhebegebühr von 0.0% bis 15.0%', min = 0.0, max = 15.0, step = 0.1, required = true, icon = 'percent' }
        })
        if input and input[1] then
            TriggerServerEvent('unicore_banking:server:atmTycoonAction', 'fee', atmId, input[1])
        end
    end

    if cb then cb('ok') end
end)
