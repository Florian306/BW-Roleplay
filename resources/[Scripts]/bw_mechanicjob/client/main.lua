local config = require 'config.client'
local sharedConfig = require 'config.shared'

VehicleStatus = {}

-- zone check
local plateZones = {}
local dutyTargetBoxId = 'dutyTarget'
local stashTargetBoxId = 'stashTarget'

-- Exports

---@param plate string
---@return table?
local function getVehicleStatusList(plate)
    return VehicleStatus[plate]
end

---@param plate string
---@param part string
---@return number?
local function getVehicleStatus(plate, part)
    if VehicleStatus[plate] then
        return VehicleStatus[plate][part]
    end
end

local function setVehicleStatus(plate, part, level)
    TriggerServerEvent("vehiclemod:server:updatePart", plate, part, level)
end

exports('GetVehicleStatusList', getVehicleStatusList)
exports('GetVehicleStatus', getVehicleStatus)
exports('SetVehicleStatus', setVehicleStatus)

-- Functions

---@param id string
local function deleteTarget(id)
    if config.useTarget then
        exports.ox_target:removeZone(id)
    else
        if config.targets[id]?.zone then
            config.targets[id].zone:remove()
        end
    end

    config.targets[id] = nil
end

local function registerDutyTarget()
    local coords = sharedConfig.locations.duty
    local boxData = config.targets[dutyTargetBoxId] or {}

    if boxData?.created then
        return
    end

    if QBX.PlayerData.job.type ~= 'mechanic' then
        return
    end

    local label = QBX.PlayerData.job.onduty and locale('labels.sign_off') or locale('labels.sign_in')

    if config.useTarget then
        dutyTargetBoxId = exports.ox_target:addBoxZone({
            coords = coords,
            size = vec3(2.5, 1.5, 1),
            rotation = 338.16,
            debug = config.debugPoly,
            options = {{
                label = label,
                name = dutyTargetBoxId,
                icon = 'fa fa-clipboard',
                distance = 2.0,
                serverEvent = "QBCore:ToggleDuty",
                canInteract = function()
                    return QBX.PlayerData.job.type == 'mechanic'
                end
            }},
        })

        config.targets[dutyTargetBoxId] = {created = true}
    else
        local zone = lib.zones.box({
            coords = coords,
            size = vec3(1.5, 2, 2),
            rotation = 338.16,
            debug = config.debugPoly,
            inside = function()
                if QBX.PlayerData.job.onduty then
                    if IsControlJustPressed(0, 38) then
                        TriggerServerEvent("QBCore:ToggleDuty")
                        Wait(500)
                    end
                end
            end,
            onEnter = function()
                if QBX.PlayerData.job.onduty then
                    lib.showTextUI("[E] " .. label, {position = 'left-center'})
                end
            end,
            onExit = function()
                lib.hideTextUI()
            end,
        })

        config.targets[dutyTargetBoxId] = {created = true, zone = zone}
    end
end

local function registerStashTarget()
    local coords = sharedConfig.locations.stash
    local boxData = config.targets[stashTargetBoxId] or {}

    if boxData?.created then
        return
    end

    if QBX.PlayerData.job.type ~= 'mechanic' then
        return
    end

    if config.useTarget then
        stashTargetBoxId = exports.ox_target:addBoxZone({
            coords = coords,
            size = vec3(1.5, 1.0, 2),
            rotation = 248.41,
            debug = config.debugPoly,
            options = {{
                label = locale('labels.o_stash'),
                name = stashTargetBoxId,
                icon = 'fa fa-archive',
                distance = 2.0,
                event = "qb-mechanicjob:client:target:OpenStash",
                canInteract = function()
                    return QBX.PlayerData.job.onduty and QBX.PlayerData.job.type == 'mechanic'
                end
            }},
        })

        config.targets[stashTargetBoxId] = {created = true}
    else
        local zone = lib.zones.box({
            coords = coords,
            size = vec3(1.5, 1.5, 2),
            rotation = 248.41,
            debug = config.debugPoly,
            inside = function()
                if QBX.PlayerData.job.onduty and QBX.PlayerData.job.type == 'mechanic' then
                    if IsControlJustPressed(0, 38) then
                        TriggerEvent("qb-mechanicjob:client:target:OpenStash")
                        Wait(500)
                    end
                end
            end,
            onEnter = function()
                if QBX.PlayerData.job.onduty and QBX.PlayerData.job.type == 'mechanic' then
                    lib.showTextUI(locale('labels.o_stash'), {position = 'left-center'})
                end
            end,
            onExit = function()
                lib.hideTextUI()
            end,
        })

        config.targets[stashTargetBoxId] = {created = true, zone = zone}
    end
end

local function registerGarageZone()
    local coords = sharedConfig.locations.vehicle
    local veh = cache.vehicle

    lib.zones.box({
        coords = coords.xyz,
        size = vec3(15, 5, 6),
        rotation = 340.0,
        debug = config.debugPoly,
        inside = function()
            if QBX.PlayerData.job.onduty and QBX.PlayerData.job.type == 'mechanic' then
                if IsControlJustPressed(0, 38) then
                    if veh then
                        DeleteVehicle(veh)
                        lib.hideTextUI()
                    else
                        lib.showContext('mechanicVehicles')
                        lib.hideTextUI()
                    end
                    Wait(500)
                end
            end
        end,
        onEnter = function()
            if QBX.PlayerData.job.onduty and QBX.PlayerData.job.type == 'mechanic' then
                local inVehicle = cache.vehicle
                if inVehicle then
                    lib.showTextUI(locale('labels.h_vehicle'), {position = 'left-center'})
                else
                    lib.showTextUI(locale('labels.g_vehicle'), {position = 'left-center'})
                end
            end
        end,
        onExit = function()
            lib.hideTextUI()
        end,
    })
end

local closestPlate = nil

local function destroyVehiclePlateZone(id)
    if not plateZones[id] then
        return
    end

    plateZones[id]:remove()
    plateZones[id] = nil
end

local function registerVehiclePlateZone(id, plate)
    local coords = plate.coords
    local boxData = plate.boxData
    closestPlate = id

    local plateZone = lib.zones.box({
        coords = coords.xyz,
        size = vec3(boxData.width, boxData.length, 4),
        rotation = boxData.heading,
        debug = boxData.debugPoly,
        inside = function()
            if QBX.PlayerData.job.onduty then
                local veh = cache.vehicle
                if plate.AttachedVehicle then
                    if IsControlJustPressed(0, 38) then
                        lib.hideTextUI()
                        lib.showContext('lift')
                    end
                elseif IsControlJustPressed(0, 38) and veh then
                    DoScreenFadeOut(150)
                    Wait(150)
                    plate.AttachedVehicle = veh
                    SetEntityCoords(veh, coords.x, coords.y, coords.z, false, false, false, false)
                    SetEntityHeading(veh, coords.w)
                    FreezeEntityPosition(veh, true)
                    Wait(500)
                    DoScreenFadeIn(150)
                    TriggerServerEvent('qb-vehicletuning:server:SetAttachedVehicle', id, veh)
                    destroyVehiclePlateZone(plate)
                    registerVehiclePlateZone(id, plate)
                end
            end
        end,
        onEnter = function()
            if not QBX.PlayerData.job.onduty then
                return
            end

            if plate.AttachedVehicle then
                lib.showTextUI(locale('labels.o_menu'), {position = 'left-center'})
            elseif cache.vehicle then
                lib.showTextUI(locale('labels.work_v'), {position = 'left-center'})
            end
        end,
        onExit = function()
            lib.hideTextUI()
        end,
    })

    plateZones[id] = plateZone
end

local function setVehiclePlateZones()
    if #sharedConfig.plates > 0 then
        for i = 1, #sharedConfig.plates do
            local plate = sharedConfig.plates[i]
            registerVehiclePlateZone(i, plate)
        end
    else
        print('No vehicle plates configured')
    end
end

local function sendStatusMessage(statusList)
    if not statusList then return end
    local templateStart = '<div class="chat-message normal"><div class="chat-message-body"><strong>{0}:</strong><br><br> '
    local templateEnd = '</div></div>'
    
    local middleStr = ""
    for partName, label in pairs(config.partLabels) do
        local maxVal = sharedConfig.maxStatusValues[partName] or 100.0
        local currentVal = statusList[partName] or maxVal
        local percentage = math.ceil(currentVal)
        if percentage > 100 then
            percentage = math.ceil(currentVal / 10)
        end
        local repairItemLabel = partName
        if sharedConfig.repairCost[partName] and exports.ox_inventory:Items()[sharedConfig.repairCost[partName]] then
            repairItemLabel = exports.ox_inventory:Items()[sharedConfig.repairCost[partName]].label
        end
        middleStr = middleStr .. '<strong>'.. label ..':</strong> ' .. percentage .. '% ('.. repairItemLabel ..')<br>'
    end

    TriggerEvent('chat:addMessage', {
        template = templateStart .. middleStr .. templateEnd,
        args = {locale('labels.veh_status')}
    })
end

local function detachVehicle()
    DoScreenFadeOut(150)
    Wait(150)
    local plate = sharedConfig.plates[closestPlate]
    FreezeEntityPosition(plate.AttachedVehicle, false)
    SetEntityCoords(plate.AttachedVehicle, plate.coords.x, plate.coords.y, plate.coords.z, false, false, false, false)
    SetEntityHeading(plate.AttachedVehicle, plate.coords.w)
    TaskWarpPedIntoVehicle(cache.ped, plate.AttachedVehicle, -1)
    Wait(500)
    DoScreenFadeIn(250)

    plate.AttachedVehicle = nil
    TriggerServerEvent('qb-vehicletuning:server:SetAttachedVehicle', closestPlate, false)

    destroyVehiclePlateZone(closestPlate)
    registerVehiclePlateZone(closestPlate, plate)
end

local function checkStatus()
    local plate = qbx.getVehiclePlate(sharedConfig.plates[closestPlate].AttachedVehicle)
    sendStatusMessage(VehicleStatus[plate])
end

local function repairPart(part)
    local hasEnough = lib.callback.await('qbx_mechanicjob:server:checkForItems', false, part)
    if not hasEnough then
        local itemName = sharedConfig.repairCostAmount[part].item
        local amountRequired = sharedConfig.repairCostAmount[part].costs
        return exports.qbx_core:Notify(locale('notifications.not_enough', exports.ox_inventory:Items()[itemName].label, amountRequired), 'error')
    end

    exports.scully_emotemenu:playEmoteByCommand('mechanic')
    
    -- Minigame (Skillcheck)
    local success = lib.skillCheck({'easy', 'easy', 'medium'}, {'w', 'a', 's', 'd'})
    if not success then
        exports.scully_emotemenu:cancelEmote()
        exports.qbx_core:Notify("Verdammt, das war knapp! Probier es nochmal.", "error")
        return
    end

    if lib.progressBar({
        duration = math.random(5000, 10000),
        label = locale('labels.progress_bar', string.lower(config.partLabels[part] or part)),
        canCancel = true,
        disable = { move = true, car = true, combat = true, mouse = false }
    }) then
        exports.scully_emotemenu:cancelEmote()
        local veh = sharedConfig.plates[closestPlate].AttachedVehicle
        local plate = qbx.getVehiclePlate(veh)
        local success, itemDurability = lib.callback.await('bw_mechanicjob:server:consumeAndGetDurability', false, part, plate)
        if not success then
            exports.qbx_core:Notify("Item nicht mehr gefunden!", "error")
            return
        end
        
        local maxVal = sharedConfig.maxStatusValues[part] or 100.0
        local newHealth = (itemDurability / 100.0) * maxVal
        
        if part == "engine" then
            SetVehicleEngineHealth(veh, newHealth)
            TriggerServerEvent("vehiclemod:server:updatePart", plate, "engine", newHealth)
        elseif part == "body" then
            local enhealth = GetVehicleEngineHealth(veh)
            local realFuel = GetVehicleFuelLevel(veh)
            SetVehicleBodyHealth(veh, newHealth)
            TriggerServerEvent("vehiclemod:server:updatePart", plate, "body", newHealth)
            SetVehicleFixed(veh)
            SetVehicleEngineHealth(veh, enhealth)
            if GetVehicleFuelLevel(veh) ~= realFuel then
                SetVehicleFuelLevel(veh, realFuel)
            end
        else
            TriggerServerEvent("vehiclemod:server:updatePart", plate, part, newHealth)
        end
        exports.qbx_core:Notify(locale('notifications.partrep', config.partLabels[part] or part))
        Wait(250)
        OpenVehicleStatusMenu()
    else
        exports.scully_emotemenu:cancelEmote()
        exports.qbx_core:Notify(locale('notifications.rep_canceled'), "error")
    end
end

local function openPartMenu(data)
    local partName = data.name
    local part = data.parts
    local options = {
        {
            title = partName,
            description = locale('parts_menu.repair_op', exports.ox_inventory:Items()[sharedConfig.repairCostAmount[part].item].label, sharedConfig.repairCostAmount[part].costs),
            onSelect = function()
                repairPart(part)
            end,
        },
    }

    lib.registerContext({
        id = 'part',
        title = locale('parts_menu.menu_header'),
        options = options,
        menu = 'vehicleStatus',
    })

    lib.showContext('part')
end

function OpenVehicleStatusMenu(customPlate)
    local plate
    if type(customPlate) == 'string' then
        plate = customPlate
    else
        plate = qbx.getVehiclePlate(sharedConfig.plates[closestPlate].AttachedVehicle)
    end
    
    if not VehicleStatus[plate] then return end

    local options = {}

    for partName, label in pairs(config.partLabels) do
        if math.ceil(VehicleStatus[plate][partName]) ~= sharedConfig.maxStatusValues[partName] then
            local percentage = math.ceil(VehicleStatus[plate][partName])
            if percentage > 100 then
                percentage = math.ceil(VehicleStatus[plate][partName]) / 10
            end
            options[#options+1] = {
                title = label,
                description = locale('parts_menu.status', percentage),
                onSelect = function()
                    openPartMenu({
                        name = label,
                        parts = partName
                    })
                end,
                arrow = true,
            }
        else
            local percentage = math.ceil(sharedConfig.maxStatusValues[partName])
            if percentage > 100 then
                percentage = math.ceil(sharedConfig.maxStatusValues[partName]) / 10
            end
            options[#options+1] = {
                title = label,
                description = locale('parts_menu.status', percentage),
                onSelect = OpenVehicleStatusMenu,
                arrow = true,
            }
        end
    end

    lib.registerContext({
        id = 'vehicleStatus',
        title = locale('labels.status'),
        options = options,
    })

    lib.showContext('vehicleStatus')
end

local function resetClosestVehiclePlate()
    destroyVehiclePlateZone(closestPlate)
    registerVehiclePlateZone(closestPlate, sharedConfig.plates[closestPlate])
end

local function spawnListVehicle(model)
    local netId = lib.callback.await('qbx_mechanicjob:server:spawnVehicle', false, model, sharedConfig.locations.vehicle, true)
    local timeout = 100
    while not NetworkDoesEntityExistWithNetworkId(netId) and timeout > 0 do
        Wait(10)
        timeout -= 1
    end
    local veh = NetworkGetEntityFromNetworkId(netId)
    SetVehicleNumberPlateText(veh, "MECH"..tostring(math.random(1000, 9999)))
    SetVehicleFuelLevel(veh, 100.0)
    TaskWarpPedIntoVehicle(cache.ped, veh, -1)
    TriggerEvent("vehiclekeys:client:SetOwner", qbx.getVehiclePlate(veh))
    SetVehicleEngineOn(veh, true, true, false)
end

local function createBlip()
    local blip = AddBlipForCoord(sharedConfig.locations.exit.x, sharedConfig.locations.exit.y, sharedConfig.locations.exit.z)
    SetBlipSprite(blip, 446)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, 0.7)
    SetBlipColour(blip, 0)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(locale('labels.job_blip'))
    EndTextCommandSetBlipName(blip)
end

-- Events

AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    createBlip()
    registerGarageZone()
    registerDutyTarget()
    registerStashTarget()
    setVehiclePlateZones()
    if QBX.PlayerData.job.onduty and QBX.PlayerData.type == 'mechanic' then
        TriggerServerEvent("QBCore:ToggleDuty")
    end

    lib.callback('qb-vehicletuning:server:GetAttachedVehicle', false, function(plates)
        for k, v in pairs(plates) do
            sharedConfig.plates[k].AttachedVehicle = v.AttachedVehicle
        end
    end)

    lib.callback('qb-vehicletuning:server:GetDrivingDistances', false, function(retval)
        DrivingDistance = retval
    end)
end)

RegisterNetEvent('bw_mechanicjob:client:usePartItem', function(part, condition, slot, itemName)
    local player = exports.qbx_core:GetPlayerData()
    if player.job.name ~= "mechanic" then
        return exports.qbx_core:Notify("Du bist kein Mechaniker!", 'error')
    end

    local coords = GetEntityCoords(cache.ped)
    local veh = lib.getClosestVehicle(coords, 3.0, false)
    if not veh then
        return exports.qbx_core:Notify("Kein Fahrzeug in der Nähe!", 'error')
    end
    
    local distance = #(coords - GetEntityCoords(veh))
    if distance > 4.0 then
        return exports.qbx_core:Notify("Fahrzeug ist zu weit entfernt!", 'error')
    end

    local hoodParts = {
        ['engine'] = true,
        ['radiator'] = true,
        ['alternator'] = true,
        ['battery'] = true,
        ['sparkplugs'] = true,
        ['electronics'] = true,
        ['fuelpump'] = true,
        ['turbo'] = true,
        ['drivebelt'] = true,
        ['airfilter'] = true,
        ['waterpump'] = true,
    }

    if hoodParts[part] and GetVehicleDoorAngleRatio(veh, 4) == 0.0 then
        return exports.qbx_core:Notify("Die Motorhaube muss geöffnet sein!", 'error')
    end

    exports.scully_emotemenu:playEmoteByCommand('mechanic')
    
    -- Minigame (Skillcheck)
    local success = lib.skillCheck({'easy', 'easy', 'medium'}, {'w', 'a', 's', 'd'})
    if not success then
        exports.scully_emotemenu:cancelEmote()
        exports.qbx_core:Notify("Verdammt, das war knapp! Probier es nochmal.", "error")
        return
    end

    if lib.progressBar({
        duration = math.random(5000, 10000),
        label = 'Baue ' .. (config.partLabels[part] or part) .. ' ein...',
        canCancel = true,
        disable = { move = true, car = true, combat = true, mouse = false }
    }) then
        exports.scully_emotemenu:cancelEmote()
        TriggerServerEvent('bw_mechanicjob:server:consumeSpecificItem', itemName, slot)
        
        local plate = qbx.getVehiclePlate(veh)
        local maxVal = sharedConfig.maxStatusValues[part] or 100
        
        -- Condition is out of 100 (e.g. 20-100).
        -- We need to scale it to maxVal (Engine/Body are out of 1000, rest out of 100)
        local newLevel = (condition / 100.0) * maxVal

        if part == "engine" then
            SetVehicleEngineHealth(veh, newLevel)
            TriggerServerEvent("vehiclemod:server:updatePart", plate, "engine", newLevel)
        elseif part == "body" then
            -- body isn't in partsMapping right now, but just in case
            local enhealth = GetVehicleEngineHealth(veh)
            local realFuel = GetVehicleFuelLevel(veh)
            SetVehicleBodyHealth(veh, newLevel)
            TriggerServerEvent("vehiclemod:server:updatePart", plate, "body", newLevel)
            SetVehicleFixed(veh)
            SetVehicleEngineHealth(veh, enhealth)
            if GetVehicleFuelLevel(veh) ~= realFuel then
                SetVehicleFuelLevel(veh, realFuel)
            end
        else
            TriggerServerEvent("vehiclemod:server:updatePart", plate, part, newLevel)
        end
        exports.qbx_core:Notify(locale('notifications.partrep', config.partLabels[part] or part))
    else
        exports.scully_emotemenu:cancelEmote()
        exports.qbx_core:Notify(locale('notifications.rep_canceled'), "error")
    end
end)

AddEventHandler('QBCore:Client:OnPlayerLoaded', function()
    createBlip()
    registerGarageZone()
    registerDutyTarget()
    registerStashTarget()
    setVehiclePlateZones()
    if QBX.PlayerData.job.onduty and QBX.PlayerData.type == 'mechanic' then
        TriggerServerEvent("QBCore:ToggleDuty")
    end

    lib.callback('qb-vehicletuning:server:GetAttachedVehicle', false, function(plates)
        for k, v in pairs(plates) do
            sharedConfig.plates[k].AttachedVehicle = v.AttachedVehicle
        end
    end)

    lib.callback('qb-vehicletuning:server:GetDrivingDistances', false, function(retval)
        DrivingDistance = retval
    end)
end)

local function updateJobActions()
    deleteTarget(dutyTargetBoxId)
    deleteTarget(stashTargetBoxId)
    
     Wait(2000) -- wait 2s to preventing bug on zone creation interator
    
    if QBX.PlayerData.job.type == 'mechanic' then
        registerDutyTarget()
    
        if not QBX.PlayerData.job.onduty then return end
        registerStashTarget()
    end
end

RegisterNetEvent('QBCore:Client:OnJobUpdate', updateJobActions)

RegisterNetEvent('QBCore:Client:SetDuty', updateJobActions)

RegisterNetEvent('qb-vehicletuning:client:SetAttachedVehicle', function(veh, key)
    sharedConfig.plates[key].AttachedVehicle = veh
end)

RegisterNetEvent('vehiclemod:client:setVehicleStatus', function(plate, status)
    VehicleStatus[plate] = status
end)

RegisterNetEvent('vehiclemod:client:fixEverything', function()
    local veh = cache.vehicle
    if not veh then
        exports.qbx_core:Notify(locale('notifications.not_vehicle'), "error")
        return
    end

    if IsThisModelABicycle(GetEntityModel(veh)) or cache.seat ~= -1 then
        exports.qbx_core:Notify(locale('notifications.wrong_seat'), "error")
    end

    local plate = qbx.getVehiclePlate(veh)
    TriggerServerEvent("vehiclemod:server:fixEverything", plate)
end)

RegisterNetEvent('vehiclemod:client:setPartLevel', function(part, level)
    local veh = cache.vehicle
    if not veh then
        exports.qbx_core:Notify(locale('notifications.not_vehicle'), "error")
        return
    end

    if IsThisModelABicycle(GetEntityModel(veh)) or cache.seat ~= -1 then
        exports.qbx_core:Notify(locale('notifications.wrong_seat'), "error")
        return
    end

    local plate = qbx.getVehiclePlate(veh)
    if part == "engine" then
        SetVehicleEngineHealth(veh, level)
        TriggerServerEvent("vehiclemod:server:updatePart", plate, "engine", GetVehicleEngineHealth(veh))
    elseif part == "body" then
        SetVehicleBodyHealth(veh, level)
        TriggerServerEvent("vehiclemod:server:updatePart", plate, "body", GetVehicleBodyHealth(veh))
    else
        TriggerServerEvent("vehiclemod:server:updatePart", plate, part, level)
    end
end)

AddEventHandler('qb-mechanicjob:client:target:OpenStash', function()
    exports.ox_inventory:openInventory('stash', {id = 'mechanicstash'})
end)

-- Static menus

local function registerLiftMenu()
    lib.registerContext({
        id = 'lift',
        title = locale('lift_menu.header_menu'),
        onExit = resetClosestVehiclePlate,
        options = {
            {
                title = locale('lift_menu.header_vehdc'),
                description = locale('lift_menu.desc_vehdc'),
                onSelect = detachVehicle,
            },
            {
                title = locale('lift_menu.header_stats'),
                description = locale('lift_menu.desc_stats'),
                onSelect = checkStatus,
            },
            {
                title = locale('lift_menu.header_parts'),
                description = locale('lift_menu.desc_parts'),
                arrow = true,
                onSelect = OpenVehicleStatusMenu,
            }
        }
    })
end

local function registerVehicleListMenu()
    local options = {}
    for k, v in pairs(config.vehicles) do
        options[#options + 1] = {
            title = v,
            description = locale('labels.vehicle_title', v),
            onSelect = function()
                spawnListVehicle(k)
            end,
        }
    end

    lib.registerContext({
        id = 'mechanicVehicles',
        title = locale('labels.vehicle_list'),
        options = options,
    })
end

registerLiftMenu()
registerVehicleListMenu()

RegisterNetEvent('bw_mechanicjob:client:useOBDScannerEvent', function()
    local ped = cache.ped
    if QBX.PlayerData.job.type ~= 'mechanic' then
        exports.qbx_core:Notify("Du hast keine Ahnung, wie dieses Gerät funktioniert.", "error")
        return
    end
    
    local coords = GetEntityCoords(ped)
    local vehicle = lib.getClosestVehicle(coords, 3.0, false)
    if not vehicle then
        exports.qbx_core:Notify("Kein Fahrzeug in der Nähe.", "error")
        return
    end

    TaskStartScenarioInPlace(ped, "WORLD_HUMAN_STAND_MOBILE", 0, true)
    
    local success = lib.progressBar({
        duration = 3000,
        label = 'Lese Fahrzeugdaten aus...',
        useWhileDead = false,
        canCancel = true,
        disable = { car = true, move = true, combat = true }
    })
    
    ClearPedTasks(ped)
    
    if success then
        local plate = qbx.getVehiclePlate(vehicle)
        if not VehicleStatus[plate] then
            TriggerServerEvent("vehiclemod:server:setupVehicleStatus", plate, GetVehicleEngineHealth(vehicle), GetVehicleBodyHealth(vehicle))
            Wait(500)
        end
        local partsData = {}
        local icons = {
            engine = 'fas fa-car-side',
            body = 'fas fa-car',
            radiator = 'fas fa-fan',
            axle = 'fas fa-cogs',
            brakes = 'fas fa-circle-notch',
            clutch = 'fas fa-compact-disc',
            fuel = 'fas fa-gas-pump',
            oil = 'fas fa-oil-can',
            transmission = 'fas fa-cog',
            suspension = 'fas fa-compress-arrows-alt',
            battery = 'fas fa-car-battery',
            alternator = 'fas fa-bolt',
            sparkplugs = 'fas fa-plug',
            exhaust = 'fas fa-wind',
            steering = 'fas fa-steering-wheel',
            electronics = 'fas fa-microchip',
            fuelpump = 'fas fa-gas-pump',
            turbo = 'fas fa-tachometer-alt',
            drivebelt = 'fas fa-bacon',
            airfilter = 'fas fa-filter',
            oilfilter = 'fas fa-filter',
            waterpump = 'fas fa-water'
        }
        
        for partName, label in pairs(config.partLabels) do
            local maxVal = sharedConfig.maxStatusValues[partName] or 100.0
            local currentVal = VehicleStatus[plate][partName] or maxVal
            
            local percentage = math.ceil(currentVal)
            if percentage > 100 then
                percentage = math.ceil(currentVal / 10)
            end
            
            table.insert(partsData, {
                name = partName,
                label = label,
                percentage = percentage,
                icon = icons[partName] or 'fas fa-cogs'
            })
        end
        
        local numWheels = GetVehicleNumberOfWheels(vehicle)
        local wheelBones = {
            [0] = "Vorne Links",
            [1] = "Vorne Rechts",
            [2] = "Mitte Links",
            [3] = "Mitte Rechts",
            [4] = "Hinten Links",
            [5] = "Hinten Rechts",
        }
        for i = 0, numWheels - 1 do
            local wheelHealth = GetVehicleWheelHealth(vehicle, i)
            local percentage = math.ceil((wheelHealth / 1000.0) * 100.0)
            if percentage < 0 then percentage = 0 end
            
            local label = "Reifen (" .. (wheelBones[i] or "Extra") .. ")"
            
            table.insert(partsData, {
                name = 'tire_' .. i,
                label = label,
                percentage = percentage,
                icon = 'fas fa-truck-monster'
            })
        end

        local shopItemMeta = {
            car_engineblock = { label = 'Motorblock', icon = 'fas fa-car-side' },
            car_axle = { label = 'Antriebswelle', icon = 'fas fa-cogs' },
            car_clutch = { label = 'Kupplung', icon = 'fas fa-compact-disc' },
            car_body = { label = 'Karosserie', icon = 'fas fa-car' },
            car_radiator = { label = 'Kühler', icon = 'fas fa-fan' },
            car_fueltank = { label = 'Kraftstofftank', icon = 'fas fa-gas-pump' },
            car_brakes = { label = 'Bremsen', icon = 'fas fa-circle-notch' },
            motor_oil = { label = 'Motoröl', icon = 'fas fa-oil-can' },
            car_transmission = { label = 'Getriebe', icon = 'fas fa-cog' },
            car_suspension = { label = 'Federung', icon = 'fas fa-compress-arrows-alt' },
            car_battery = { label = 'Autobatterie', icon = 'fas fa-car-battery' },
            car_alternator = { label = 'Lichtmaschine', icon = 'fas fa-bolt' },
            car_sparkplugs = { label = 'Zündkerzen', icon = 'fas fa-plug' },
            car_exhaust = { label = 'Auspuff', icon = 'fas fa-wind' },
            car_steering = { label = 'Lenkgetriebe', icon = 'fas fa-steering-wheel' },
            car_electronics = { label = 'Fahrzeugelektronik', icon = 'fas fa-microchip' },
            car_fuelpump = { label = 'Kraftstoffpumpe', icon = 'fas fa-gas-pump' },
            car_turbo = { label = 'Turbolader', icon = 'fas fa-tachometer-alt' },
            car_drivebelt = { label = 'Keilriemen', icon = 'fas fa-bacon' },
            car_airfilter = { label = 'Luftfilter', icon = 'fas fa-filter' },
            car_waterpump = { label = 'Wasserpumpe', icon = 'fas fa-water' },
            obd_scanner = { label = 'OBD Scanner', icon = 'fas fa-tablet-alt' },
            oil_filter = { label = 'Ölfilter', icon = 'fas fa-filter' }
        }

        local shopItems = {}
        local file = LoadResourceFile('ef_shops', 'config/shop_items.lua')
        if file then
            local func = load(file)
            if func then
                local shopItemsData = func()
                if shopItemsData and shopItemsData.mechanic then
                    for _, item in ipairs(shopItemsData.mechanic) do
                        local meta = shopItemMeta[item.name] or { label = item.name, icon = 'fas fa-box' }
                        table.insert(shopItems, {
                            name = item.name,
                            price = item.price,
                            label = meta.label,
                            icon = meta.icon
                        })
                    end
                end
            end
        end
        
        -- Fallback to hardcoded if ef_shops fails
        if #shopItems == 0 then
            shopItems = {
                { name = 'car_engineblock', label = 'Motorblock', price = 8000, icon = 'fas fa-car-side' },
                { name = 'car_axle', label = 'Antriebswelle', price = 5000, icon = 'fas fa-cogs' },
                { name = 'car_clutch', label = 'Kupplung', price = 4000, icon = 'fas fa-compact-disc' },
                { name = 'car_body', label = 'Karosserie', price = 3500, icon = 'fas fa-car' },
                { name = 'car_radiator', label = 'Kühler', price = 3000, icon = 'fas fa-fan' },
                { name = 'car_fueltank', label = 'Kraftstofftank', price = 3000, icon = 'fas fa-gas-pump' },
                { name = 'car_brakes', label = 'Bremsen', price = 2500, icon = 'fas fa-circle-notch' },
                { name = 'motor_oil', label = 'Motoröl', price = 250, icon = 'fas fa-oil-can' },
                { name = 'oil_filter', label = 'Ölfilter', price = 150, icon = 'fas fa-filter' },
                { name = 'obd_scanner', label = 'OBD Scanner', price = 5000, icon = 'fas fa-tablet-alt' },
                { name = 'car_transmission', label = 'Getriebe', price = 6000, icon = 'fas fa-cog' },
                { name = 'car_suspension', label = 'Federung', price = 4500, icon = 'fas fa-compress-arrows-alt' },
                { name = 'car_battery', label = 'Autobatterie', price = 1500, icon = 'fas fa-car-battery' },
                { name = 'car_alternator', label = 'Lichtmaschine', price = 2200, icon = 'fas fa-bolt' },
                { name = 'car_sparkplugs', label = 'Zündkerzen', price = 800, icon = 'fas fa-plug' },
                { name = 'car_exhaust', label = 'Auspuff', price = 2500, icon = 'fas fa-wind' },
                { name = 'car_steering', label = 'Lenkgetriebe', price = 3200, icon = 'fas fa-steering-wheel' },
                { name = 'car_electronics', label = 'Fahrzeugelektronik', price = 5000, icon = 'fas fa-microchip' },
                { name = 'car_fuelpump', label = 'Kraftstoffpumpe', price = 1800, icon = 'fas fa-gas-pump' },
                { name = 'car_turbo', label = 'Turbolader', price = 7500, icon = 'fas fa-tachometer-alt' },
                { name = 'car_drivebelt', label = 'Keilriemen', price = 900, icon = 'fas fa-bacon' },
                { name = 'car_airfilter', label = 'Luftfilter', price = 600, icon = 'fas fa-filter' },
                { name = 'car_waterpump', label = 'Wasserpumpe', price = 2100, icon = 'fas fa-water' }
            }
        end
        
        local societyBalance = lib.callback.await('bw_mechanicjob:server:GetSocietyBalance', false)
        local history = lib.callback.await('bw_mechanicjob:server:GetHistory', false, plate)
        local tuevArchive = lib.callback.await('bw_mechanicjob:server:GetTuevArchive', false, plate)
        local charinfo = exports.qbx_core:GetPlayerData().charinfo
        local mechanicName = charinfo.firstname .. ' ' .. charinfo.lastname

        SetNuiFocus(true, true)
        SendNUIMessage({
            action = 'openTablet',
            plate = plate,
            parts = partsData,
            shopItems = shopItems,
            societyBalance = societyBalance,
            history = history,
            tuevArchive = tuevArchive,
            mechanicName = mechanicName
        })
    end
end)

local currentDipstickVeh = nil

RegisterNUICallback('closeTablet', function(data, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('closeTuev', function(data, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('sendBill', function(data, cb)
    if data.target and data.amount and data.reason then
        TriggerServerEvent('bw_mechanicjob:server:SendBill', data.target, data.amount, data.reason)
        exports.qbx_core:Notify("Rechnung gesendet!", "success")
    end
    cb('ok')
end)

RegisterNUICallback('issueTuev', function(data, cb)
    if data.plate then
        TriggerServerEvent('bw_mechanicjob:server:issueTuev', data)
        exports.qbx_core:Notify("TÜV Gutachten erfolgreich ausgestellt!", "success")
    end
    cb('ok')
end)

RegisterNUICallback('reIssueTuev', function(data, cb)
    if data.plate then
        TriggerServerEvent('bw_mechanicjob:server:issueTuev', data)
        exports.qbx_core:Notify("Gutachten aus dem Archiv kopiert!", "success")
    end
    cb('ok')
end)

RegisterNUICallback('buyPart', function(data, cb)
    if data.item and data.price then
        TriggerServerEvent('bw_mechanicjob:server:BuyPart', data.item, data.price)
    end
    cb('ok')
end)

RegisterNetEvent('bw_mechanicjob:client:openTuev', function(metadata)
    print("bw_mechanicjob:client:openTuev aufgerufen mit metadata:", json.encode(metadata))
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'openTuevDocument',
        metadata = metadata
    })
end)

RegisterNUICallback('triggerOilDipstick', function(data, cb)
    SetNuiFocus(false, false)
    TriggerEvent('bw_mechanicjob:client:useOilDipstick')
    cb('ok')
end)

RegisterNetEvent('bw_mechanicjob:client:useOilDipstick', function(targetVeh)
    local coords = GetEntityCoords(cache.ped)
    local veh = targetVeh or lib.getClosestVehicle(coords, 3.0, false)
    if not veh then
        return exports.qbx_core:Notify("Kein Fahrzeug in der Nähe!", 'error')
    end
    
    currentDipstickVeh = veh
    
    local plate = qbx.getVehiclePlate(veh)
    local oilPercent = 100.0
    local oilQuality = 100.0
    if VehicleStatus and VehicleStatus[plate] then
        if VehicleStatus[plate].oil then oilPercent = VehicleStatus[plate].oil end
        if VehicleStatus[plate].oilQuality then oilQuality = VehicleStatus[plate].oilQuality end
    end

    if GetVehicleDoorAngleRatio(veh, 4) == 0.0 then
        return exports.qbx_core:Notify("Die Motorhaube muss geöffnet sein!", 'error')
    end
    
    exports.scully_emotemenu:playEmoteByCommand('mechanic4')
    
    if lib.progressBar({
        duration = 4000,
        label = 'Ölstand prüfen...',
        canCancel = true,
        disable = { move = true, car = true, combat = true, mouse = false }
    }) then
        exports.scully_emotemenu:cancelEmote()
        local liters = (oilPercent / 100.0) * 5.0
        
        local currentTemp = 20.0
        if VehicleOilTemps and VehicleOilTemps[plate] then
            currentTemp = VehicleOilTemps[plate]
        end
        
        local pd = QBX and QBX.PlayerData or exports.qbx_core:GetPlayerData()
        local isMechanic = pd and pd.job and pd.job.name == 'mechanic'
        
        SetNuiFocus(true, true)
        SendNUIMessage({
            action = 'openOilDipstick',
            liters = liters,
            percent = oilPercent,
            temperature = currentTemp,
            quality = oilQuality,
            isMechanic = isMechanic
        })
    else
        exports.scully_emotemenu:cancelEmote()
    end
end)

RegisterNetEvent('bw_mechanicjob:client:useMotorOil', function(slot, isRecycled, durability)
    local veh = lib.getClosestVehicle(GetEntityCoords(cache.ped), 3.0, false)
    if not veh then
        return exports.qbx_core:Notify("Kein Fahrzeug in der Nähe!", 'error')
    end
    
    if GetVehicleDoorAngleRatio(veh, 4) == 0.0 then
        return exports.qbx_core:Notify("Die Motorhaube muss geöffnet sein!", 'error')
    end
    
    exports.scully_emotemenu:playEmoteByCommand('mechanic')
    
    if lib.progressBar({
        duration = 6000,
        label = 'Öl nachfüllen (1L)...',
        canCancel = true,
        disable = { move = true, car = true, combat = true, mouse = false }
    }) then
        exports.scully_emotemenu:cancelEmote()
        local itemName = isRecycled and 'motor_oil_recycled' or 'motor_oil'
        TriggerServerEvent('bw_mechanicjob:server:consumeSpecificItem', itemName, slot)
        
        local plate = qbx.getVehiclePlate(veh)
        local currentOil = 100.0
        local currentQuality = 100.0
        
        if VehicleStatus and VehicleStatus[plate] then
            if VehicleStatus[plate].oil then currentOil = VehicleStatus[plate].oil end
            if VehicleStatus[plate].oilQuality then currentQuality = VehicleStatus[plate].oilQuality end
        end
        
        -- Refill 1L (20%)
        local newOil = currentOil + 20.0
        if newOil > 100.0 then newOil = 100.0 end
        
        -- Weighted average for quality
        -- Formula: (oldVolume * oldQuality + 20 * fillQuality) / newVolume
        local fillQuality = durability or (isRecycled and 65.0 or 100.0)
        local addedQuality = 20.0 * fillQuality
        local oldQualityTotal = currentOil * currentQuality
        local newQuality = (oldQualityTotal + addedQuality) / newOil
        
        if newQuality > 100.0 then newQuality = 100.0 end
        
        TriggerServerEvent('qb-vehicletuning:server:SetPartLevel', plate, 'oil', newOil)
        TriggerServerEvent('qb-vehicletuning:server:SetPartLevel', plate, 'oilQuality', newQuality)
        
        -- Force local update so UI reflects it immediately
        if not VehicleStatus[plate] then VehicleStatus[plate] = {} end
        VehicleStatus[plate]['oil'] = newOil
        VehicleStatus[plate]['oilQuality'] = newQuality
        
        exports.qbx_core:Notify("Motoröl nachgefüllt!", 'success')
        if newOil > 100.0 then
            exports.qbx_core:Notify("Motor überfüllt! Das könnte Probleme verursachen.", "error")
        end
    else
        exports.scully_emotemenu:cancelEmote()
    end
end)

RegisterNetEvent('bw_mechanicjob:client:useOilFilter', function(slot, durability)
    local veh = lib.getClosestVehicle(GetEntityCoords(cache.ped), 3.0, false)
    if not veh then
        return exports.qbx_core:Notify("Kein Fahrzeug in der Nähe!", 'error')
    end
    
    if GetVehicleDoorAngleRatio(veh, 4) == 0.0 then
        return exports.qbx_core:Notify("Die Motorhaube muss geöffnet sein!", 'error')
    end
    
    exports.scully_emotemenu:playEmoteByCommand('mechanic')
    
    if lib.progressBar({
        duration = 5000,
        label = 'Ölfilter wechseln...',
        canCancel = true,
        disable = { move = true, car = true, combat = true, mouse = false }
    }) then
        exports.scully_emotemenu:cancelEmote()
        TriggerServerEvent('bw_mechanicjob:server:consumeSpecificItem', 'oil_filter', slot)
        
        local plate = qbx.getVehiclePlate(veh)
        
        local newHealth = durability or 100.0
        TriggerServerEvent('qb-vehicletuning:server:SetPartLevel', plate, 'oilfilter', newHealth)
        
        if not VehicleStatus[plate] then VehicleStatus[plate] = {} end
        VehicleStatus[plate]['oilfilter'] = newHealth
        
        exports.qbx_core:Notify("Ölfilter gewechselt!", 'success')
    else
        exports.scully_emotemenu:cancelEmote()
    end
end)

RegisterNetEvent('bw_mechanicjob:client:useOilAbsorbent', function(slot)
    local coords = GetEntityCoords(cache.ped)
    
    exports.scully_emotemenu:playEmoteByCommand('clean')
    
    if lib.progressBar({
        duration = 5000,
        label = 'Ölfleck aufkehren...',
        canCancel = true,
        disable = { move = true, car = false, combat = true, mouse = false }
    }) then
        exports.scully_emotemenu:cancelEmote()
        TriggerServerEvent('bw_mechanicjob:server:consumeSpecificItem', 'oil_absorbent', slot)
        
        -- Remove decals in a 3.0m radius just in case
        RemoveDecalsInRange(coords.x, coords.y, coords.z, 3.0)
        
        -- Stop any looped oil PTFX nearby
        if OilPuddles then
            for i = #OilPuddles, 1, -1 do
                local puddle = OilPuddles[i]
                if #(coords - puddle.coords) < 5.0 then
                    StopParticleFxLooped(puddle.handle, false)
                    table.remove(OilPuddles, i)
                end
            end
        end
        
        -- Delete any oil slick props nearby (fallback)
        local prop = GetClosestObjectOfType(coords.x, coords.y, coords.z, 5.0, joaat('p_oil_slick_01'), false, false, false)
        if prop ~= 0 then
            DeleteEntity(prop)
        end
        
        TriggerServerEvent('bw_mechanicjob:server:giveItem', 'oil_waste', 1)
        exports.qbx_core:Notify("Fleck entfernt. Altöl eingesammelt.", 'success')
    else
        exports.scully_emotemenu:cancelEmote()
    end
end)

-- Global ox_target for checking oil
CreateThread(function()
    exports.ox_target:addGlobalVehicle({
        {
            name = 'remove_tire',
            icon = 'fas fa-wrench',
            label = 'Rad abmontieren',
            distance = 1.5,
            bones = {
                'wheel_lf', 'wheel_rf', 'wheel_lm1', 'wheel_rm1', 
                'wheel_lr', 'wheel_rr', 'wheel_lm2', 'wheel_rm2', 
                'wheel_lm3', 'wheel_rm3'
            },
            canInteract = function(entity, distance, coords, name, bone)
                if IsPedInAnyVehicle(cache.ped, false) then return false end
                
                local boneNames = {
                    'wheel_lf', 'wheel_rf', 'wheel_lm1', 'wheel_rm1',
                    'wheel_lr', 'wheel_rr', 'wheel_lm2', 'wheel_rm2',
                    'wheel_lm3', 'wheel_rm3'
                }
                
                local closestBoneName = nil
                local closestDist = 999.0
                for _, bName in ipairs(boneNames) do
                    local bIdx = GetEntityBoneIndexByName(entity, bName)
                    if bIdx ~= -1 then
                        local wheelPos = GetWorldPositionOfEntityBone(entity, bIdx)
                        local dist = #(coords - wheelPos)
                        if dist < closestDist then
                            closestDist = dist
                            closestBoneName = bName
                        end
                    end
                end
                
                if not closestBoneName or closestDist > 1.5 then return false end
                
                local map = {
                    ['wheel_lf'] = 0, ['wheel_rf'] = 1, ['wheel_lm1'] = 2, ['wheel_rm1'] = 3,
                    ['wheel_lr'] = 4, ['wheel_rr'] = 5, ['wheel_lm2'] = 6, ['wheel_rm2'] = 7,
                    ['wheel_lm3'] = 8, ['wheel_rm3'] = 9
                }
                
                local wheelIdx = map[closestBoneName]
                if not wheelIdx then return false end
                
                if IsVehicleTyreBurst(entity, wheelIdx, true) then return false end
                
                local pd = QBX and QBX.PlayerData or exports.qbx_core:GetPlayerData()
                local isMechanic = pd and pd.job and pd.job.name == 'mechanic'
                
                local hasCarjack = exports.ox_inventory:Search('count', 'carjack') > 0
                return isMechanic or hasCarjack
            end,
            onSelect = function(data)
                TriggerEvent('bw_mechanicjob:client:removeTire', data.entity, data.coords, data.bone)
            end
        },
        {
            name = 'check_oil_level',
            icon = 'fas fa-oil-can',
            label = 'Ölstand prüfen',
            distance = 2.0,
            canInteract = function(entity, distance, coords, name, bone)
                return not IsPedInAnyVehicle(cache.ped, false) and GetVehicleDoorAngleRatio(entity, 4) > 0.0
            end,
            onSelect = function(data)
                TriggerEvent('bw_mechanicjob:client:useOilDipstick', data.entity)
            end
        },
        {
            name = 'drain_oil',
            icon = 'fas fa-tint-slash',
            label = 'Öl ablassen',
            distance = 2.0,
            canInteract = function(entity, distance, coords, name, bone)
                local pd = QBX and QBX.PlayerData or exports.qbx_core:GetPlayerData()
                return pd and pd.job and pd.job.name == 'mechanic' and not IsPedInAnyVehicle(cache.ped, false) and GetVehicleDoorAngleRatio(entity, 4) > 0.0
            end,
            onSelect = function(data)
                local veh = data.entity
                local coords = GetEntityCoords(veh)
                local plate = qbx.getVehiclePlate(veh)
                local currentOil = VehicleStatus[plate] and VehicleStatus[plate].oil or 100.0
                
                if currentOil <= 0.0 then
                    return exports.qbx_core:Notify("Es ist kein Öl mehr im Motorgehäuse!", "error")
                end
                
                exports.scully_emotemenu:playEmoteByCommand('mechanic')
                
                if lib.progressBar({
                    duration = 8000,
                    label = 'Öl wird abgelassen...',
                    canCancel = true,
                    disable = { move = true, car = true, combat = true, mouse = false }
                }) then
                    exports.scully_emotemenu:cancelEmote()
                    
                    local hasPan = exports.ox_inventory:Search('count', 'oil_pan') > 0
                    
                    if not hasPan then
                        -- Puddle!
                        local boneIndex = GetEntityBoneIndexByName(veh, 'engine')
                        local engineCoords = GetWorldPositionOfEntityBone(veh, boneIndex)
                        if engineCoords == vector3(0,0,0) then engineCoords = coords end
                        
                        -- Get ground Z properly
                        local foundGround, groundZ = GetGroundZFor_3dCoord(engineCoords.x, engineCoords.y, engineCoords.z, false)
                        if not foundGround then groundZ = engineCoords.z - 0.9 end
                        
                        -- Use a looped particle effect for a realistic oil puddle
                        RequestNamedPtfxAsset('core')
                        local timeout = 0
                        while not HasNamedPtfxAssetLoaded('core') do
                            Wait(1)
                            timeout = timeout + 1
                            if timeout > 500 then break end
                        end
                        UseParticleFxAsset('core')
                        
                        local ptfxHandle = StartParticleFxLoopedAtCoord(
                            'ent_sht_oil',
                            engineCoords.x, engineCoords.y, groundZ,
                            0.0, 0.0, 0.0,
                            1.5, false, false, false, false
                        )
                        
                        -- Store the handle in the global oil puddles table so we can clean it up
                        if not OilPuddles then OilPuddles = {} end
                        table.insert(OilPuddles, { handle = ptfxHandle, coords = engineCoords })
                        
                        print('[OilSystem] Spawned oil puddle PTFX handle:', ptfxHandle, 'at', engineCoords.x, engineCoords.y, groundZ)
                        
                        exports.qbx_core:Notify("Du hast das Altöl auf den Boden laufen lassen! Umweltsünder!", 'error')
                    else
                        exports.qbx_core:Notify("Altöl sicher in der Wanne aufgefangen.", 'success')
                        local plate = qbx.getVehiclePlate(veh)
                        local currentQuality = VehicleStatus[plate] and VehicleStatus[plate]['oilQuality'] or 100.0
                        TriggerServerEvent('bw_mechanicjob:server:giveItem', 'oil_waste', 1, { quality = currentQuality })
                    end
                    
                    local plate = qbx.getVehiclePlate(veh)
                    TriggerServerEvent('qb-vehicletuning:server:SetPartLevel', plate, 'oil', 0.0)
                    TriggerServerEvent('qb-vehicletuning:server:SetPartLevel', plate, 'oilQuality', 0.0)
                    
                    -- Force local update so UI reflects it immediately
                    if not VehicleStatus[plate] then VehicleStatus[plate] = {} end
                    VehicleStatus[plate]['oil'] = 0.0
                    VehicleStatus[plate]['oilQuality'] = 0.0
                else
                    exports.scully_emotemenu:cancelEmote()
                end
            end
        },
        {
            name = 'check_wheel',
            icon = 'fas fa-search',
            label = 'Reifen prüfen',
            distance = 2.0,
            canInteract = function(entity, distance, coords, name, bone)
                if IsPedInAnyVehicle(cache.ped, false) then return false end
                return true
            end,
            onSelect = function(data)
                local veh = data.entity
                local playerCoords = GetEntityCoords(cache.ped)
                
                local closestWheel = -1
                local closestDist = 999.0
                
                local boneNames = {
                    'wheel_lf', 'wheel_rf', 'wheel_lm1', 'wheel_rm1',
                    'wheel_lr', 'wheel_rr', 'wheel_lm2', 'wheel_rm2',
                    'wheel_lm3', 'wheel_rm3'
                }
                
                local closestBoneName = nil
                
                for _, boneName in ipairs(boneNames) do
                    local boneIdx = GetEntityBoneIndexByName(veh, boneName)
                    if boneIdx ~= -1 then
                        local wheelPos = GetWorldPositionOfEntityBone(veh, boneIdx)
                        local dist = #(playerCoords - wheelPos)
                        if dist < closestDist then
                            closestDist = dist
                            closestBoneName = boneName
                        end
                    end
                end
                
                if closestBoneName and closestDist < 3.0 then
                    local numWheels = GetVehicleNumberOfWheels(veh)
                    if numWheels == 4 then
                        local map = {['wheel_lf'] = 0, ['wheel_rf'] = 1, ['wheel_lr'] = 2, ['wheel_rr'] = 3}
                        closestWheel = map[closestBoneName] or -1
                    elseif numWheels == 6 then
                        local map = {['wheel_lf'] = 0, ['wheel_rf'] = 1, ['wheel_lm1'] = 2, ['wheel_rm1'] = 3, ['wheel_lr'] = 4, ['wheel_rr'] = 5}
                        closestWheel = map[closestBoneName] or -1
                    else
                        local map = {
                            ['wheel_lf'] = 0, ['wheel_rf'] = 1, ['wheel_lm1'] = 2, ['wheel_rm1'] = 3,
                            ['wheel_lr'] = 4, ['wheel_rr'] = 5, ['wheel_lm2'] = 6, ['wheel_rm2'] = 7
                        }
                        closestWheel = map[closestBoneName] or -1
                    end
                end
                
                if closestWheel ~= -1 then
                    local wheelHealth = GetVehicleWheelHealth(veh, closestWheel)
                    local percentage = math.ceil((wheelHealth / 1000.0) * 100.0)
                    if percentage < 0 then percentage = 0 end
                    
                    if IsVehicleTyreBurst(veh, closestWheel, false) then
                        percentage = 0
                    end
                    
                    if percentage <= 0 then
                        exports.qbx_core:Notify("Dieser Reifen ist komplett zerstört (Geplatzt)!", "error")
                    elseif percentage <= 5 then
                        exports.qbx_core:Notify("Zustand: " .. percentage .. "% - Sollte bald gewechselt werden.", "warning")
                    else
                        exports.qbx_core:Notify("Zustand: " .. percentage .. "% - Alles in Ordnung.", "success")
                    end
                else
                    exports.qbx_core:Notify("Du stehst nicht nah genug an einem Reifen!", "error")
                end
            end
        },
        {
            name = 'replace_wheel',
            icon = 'fas fa-wrench',
            label = 'Reifen wechseln',
            distance = 2.0,
            canInteract = function(entity, distance, coords, name, bone)
                if IsPedInAnyVehicle(cache.ped, false) then return false end
                return true
            end,
            onSelect = function(data)
                local veh = data.entity
                TriggerEvent('bw_mechanicjob:client:useTireItem', veh)
            end
        }
    })
end)

CreateThread(function()
    -- 1. Illegaler NPC (Verkauf)
    local npcModel = joaat('s_m_y_dockwork_01')
    if not HasModelLoaded(npcModel) then
        lib.requestModel(npcModel, 5000)
    end
    
    local npcCoords = sharedConfig.locations.oilNPC
    local oilNPC = CreatePed(4, npcModel, npcCoords.x, npcCoords.y, npcCoords.z, npcCoords.w, false, true)
    SetEntityInvincible(oilNPC, true)
    FreezeEntityPosition(oilNPC, true)
    SetBlockingOfNonTemporaryEvents(oilNPC, true)
    
    exports.ox_target:addLocalEntity(oilNPC, {
        {
            name = 'sell_oil_waste',
            icon = 'fas fa-money-bill',
            label = 'Altöl verkaufen (Illegal)',
            onSelect = function()
                TriggerServerEvent('bw_mechanicjob:server:sellOilWaste')
            end
        }
    })
    
    -- 2. Legale Entsorgung
    exports.ox_target:addBoxZone({
        coords = sharedConfig.locations.oilDump,
        size = vec3(4.0, 4.0, 4.0),
        rotation = 0.0,
        debug = true, -- DEBUG TRUE to see the box
        options = {
            {
                name = 'dump_oil_waste',
                icon = 'fas fa-trash',
                label = 'Altöl legal entsorgen ($15)',
                onSelect = function()
                    TriggerServerEvent('bw_mechanicjob:server:dumpOilWaste')
                end
            }
        }
    })
    
    -- 3. Zentrifuge (Werkstatt)
    exports.ox_target:addBoxZone({
        coords = sharedConfig.locations.oilCentrifuge,
        size = vec3(4.0, 4.0, 4.0),
        rotation = 0.0,
        debug = true, -- DEBUG TRUE to see the box
        options = {
            {
                name = 'recycle_oil_waste',
                icon = 'fas fa-recycle',
                label = 'Altöl filtern',
                onSelect = function()
                    if lib.progressBar({
                        duration = 10000,
                        label = 'Filtert Altöl...',
                        useWhileDead = false,
                        canCancel = true,
                        disable = { move = true, car = true, combat = true, mouse = false },
                        anim = { dict = 'mini@repair', clip = 'fixing_a_ped' }
                    }) then
                        TriggerServerEvent('bw_mechanicjob:server:recycleOilWaste')
                    end
                end
            }
        }
    })
end)

RegisterNetEvent('bw_mechanicjob:client:useTireItem', function(targetVeh, isSpare, durability, slot)
    local ped = cache.ped
    if IsPedInAnyVehicle(ped, false) then return end
    
    local veh = targetVeh
    if type(veh) ~= 'number' or not DoesEntityExist(veh) then
        local coords = GetEntityCoords(ped)
        veh = lib.getClosestVehicle(coords, 3.0, false)
    end
    
    if not veh or not DoesEntityExist(veh) then
        return exports.qbx_core:Notify("Kein Fahrzeug in der Nähe!", "error")
    end
    
    local playerCoords = GetEntityCoords(ped)
    local closestWheel = -1
    local closestDist = 999.0
    
    local boneNames = {
        'wheel_lf', 'wheel_rf', 'wheel_lm1', 'wheel_rm1',
        'wheel_lr', 'wheel_rr', 'wheel_lm2', 'wheel_rm2',
        'wheel_lm3', 'wheel_rm3'
    }
    
    local closestBoneName = nil
    
    for _, boneName in ipairs(boneNames) do
        local boneIdx = GetEntityBoneIndexByName(veh, boneName)
        if boneIdx ~= -1 then
            local wheelPos = GetWorldPositionOfEntityBone(veh, boneIdx)
            local dist = #(playerCoords - wheelPos)
            if dist < closestDist then
                closestDist = dist
                closestBoneName = boneName
            end
        end
    end
    
    if closestBoneName and closestDist < 3.0 then
        local numWheels = GetVehicleNumberOfWheels(veh)
        if numWheels == 4 then
            local map = {['wheel_lf'] = 0, ['wheel_rf'] = 1, ['wheel_lr'] = 2, ['wheel_rr'] = 3}
            closestWheel = map[closestBoneName] or -1
        elseif numWheels == 6 then
            local map = {['wheel_lf'] = 0, ['wheel_rf'] = 1, ['wheel_lm1'] = 2, ['wheel_rm1'] = 3, ['wheel_lr'] = 4, ['wheel_rr'] = 5}
            closestWheel = map[closestBoneName] or -1
        else
            local map = {
                ['wheel_lf'] = 0, ['wheel_rf'] = 1, ['wheel_lm1'] = 2, ['wheel_rm1'] = 3,
                ['wheel_lr'] = 4, ['wheel_rr'] = 5, ['wheel_lm2'] = 6, ['wheel_rm2'] = 7
            }
            closestWheel = map[closestBoneName] or -1
        end
    end
    
    if closestWheel == -1 then
        return exports.qbx_core:Notify("Du stehst an keinem Rad!", "error")
    end
    
    local props = lib.getVehicleProperties(veh)
    local isWheelMissing = props and props.tyres and (props.tyres[tostring(closestWheel)] == 2 or props.tyres[closestWheel] == 2)
    
    if not isWheelMissing then
        return exports.qbx_core:Notify("Du musst das alte Rad zuerst abmontieren!", "error")
    end

    local hasCarjack = exports.ox_inventory:Search('count', 'carjack') > 0
    if not hasCarjack then
        return exports.qbx_core:Notify("Du brauchst einen Wagenheber (carjack)!", "error")
    end
    
    local hasTire = exports.ox_inventory:Search('count', 'car_tire') > 0
    local hasSpare = exports.ox_inventory:Search('count', 'tirekit') > 0
    
    if not hasTire and not hasSpare then
        return exports.qbx_core:Notify("Du hast keinen Autoreifen (car_tire) oder Ersatzreifen (tirekit)!", "error")
    end
    
    local pd = QBX and QBX.PlayerData or exports.qbx_core:GetPlayerData()
    local isMechanic = pd and pd.job and pd.job.name == 'mechanic'
    
    local itemToUse = 'tirekit'
    if isSpare ~= nil then
        itemToUse = isSpare and 'tirekit' or 'car_tire'
    else
        if hasTire and isMechanic then
            itemToUse = 'car_tire'
        elseif hasTire and not isMechanic then
            itemToUse = 'car_tire'
        end
    end
    
    local newHealth = (durability or 100.0) * 10.0 -- scale 100% to 1000.0
    
    exports.scully_emotemenu:playEmoteByCommand('mechanic')
    
    if lib.progressBar({
        duration = 8000,
        label = 'Rad wird montiert...',
        canCancel = true,
        disable = { move = true, car = true, combat = true, mouse = false }
    }) then
        exports.scully_emotemenu:cancelEmote()
        TriggerServerEvent('bw_mechanicjob:server:consumeSpecificItem', itemToUse, slot)
        
        if not NetworkHasControlOfEntity(veh) then
            NetworkRequestControlOfEntity(veh)
            local timeout = 2000
            while not NetworkHasControlOfEntity(veh) and timeout > 0 do
                Wait(100)
                timeout = timeout - 100
            end
        end
        
        local netId = NetworkGetEntityIsNetworked(veh) and NetworkGetNetworkIdFromEntity(veh) or nil
        if netId then
            TriggerServerEvent('bw_mechanicjob:server:syncWheelHealth', netId, closestWheel, newHealth)
        else
            -- Cache vehicle damage state before SetVehicleFixed
            local engineHealth = GetVehicleEngineHealth(veh)
            local bodyHealth = GetVehicleBodyHealth(veh)
            local fuelLevel = GetVehicleFuelLevel(veh)
            local dirtLevel = GetVehicleDirtLevel(veh)
            
            local brokenDoors = {}
            for i = 0, 5 do
                if IsVehicleDoorDamaged(veh, i) then brokenDoors[i] = true end
            end
            
            local brokenWindows = {}
            for i = 0, 7 do
                if not IsVehicleWindowIntact(veh, i) then brokenWindows[i] = true end
            end
            
            local brokenTires = {}
            for i = 0, 7 do
                if i ~= closestWheel and IsVehicleTyreBurst(veh, i, false) then
                    brokenTires[i] = IsVehicleTyreBurst(veh, i, true)
                end
            end
            
            -- Fix the vehicle to restore the broken off wheel
            SetVehicleFixed(veh)
            
            -- Restore vehicle damage state
            SetVehicleEngineHealth(veh, engineHealth)
            SetVehicleBodyHealth(veh, bodyHealth)
            SetVehicleFuelLevel(veh, fuelLevel)
            SetVehicleDirtLevel(veh, dirtLevel)
            
            for door, _ in pairs(brokenDoors) do
                SetVehicleDoorBroken(veh, door, true)
            end
            for window, _ in pairs(brokenWindows) do
                SmashVehicleWindow(veh, window)
            end
            for tire, completely in pairs(brokenTires) do
                SetVehicleTyreBurst(veh, tire, completely, 1000.0)
            end
            
            SetVehicleWheelHealth(veh, closestWheel, newHealth)
        end
        
        -- Fix Qbox/Ox_lib state sync so it doesn't pop again
        local props = lib.getVehicleProperties(veh)
        if props and props.tyres then
            props.tyres[tostring(closestWheel)] = nil
            props.tyres[closestWheel] = nil
            lib.setVehicleProperties(veh, props)
            
            if NetworkGetEntityIsNetworked(veh) then
                local netId = NetworkGetNetworkIdFromEntity(veh)
                TriggerServerEvent('bw_mechanicjob:server:updateVehicleProperties', netId, props)
                
                -- Also save to DB for Qbox persistence
                TriggerServerEvent('qb-vehicletuning:server:SaveVehicleProps', props)
            end
        end
        
        exports.qbx_core:Notify("Reifen erfolgreich gewechselt!", "success")
        TriggerEvent('bw_mechanicjob:client:openTablet')
    else
        exports.scully_emotemenu:cancelEmote()
    end
end)

RegisterNetEvent('bw_mechanicjob:client:syncWheelHealth', function(netId, wheelIndex, health)
    if NetworkDoesNetworkIdExist(netId) then
        local veh = NetworkGetEntityFromNetworkId(netId)
        if veh and veh ~= 0 then
            -- Cache vehicle damage state before SetVehicleFixed
            local engineHealth = GetVehicleEngineHealth(veh)
            local bodyHealth = GetVehicleBodyHealth(veh)
            local fuelLevel = GetVehicleFuelLevel(veh)
            local dirtLevel = GetVehicleDirtLevel(veh)
            
            local brokenDoors = {}
            for i = 0, 5 do
                if IsVehicleDoorDamaged(veh, i) then brokenDoors[i] = true end
            end
            
            local brokenWindows = {}
            for i = 0, 7 do
                if not IsVehicleWindowIntact(veh, i) then brokenWindows[i] = true end
            end
            
            local brokenTires = {}
            for i = 0, 7 do
                if i ~= wheelIndex and IsVehicleTyreBurst(veh, i, false) then
                    brokenTires[i] = IsVehicleTyreBurst(veh, i, true)
                end
            end
            
            -- Fix the vehicle to restore the broken off wheel
            SetVehicleFixed(veh)
            
            -- Restore vehicle damage state
            SetVehicleEngineHealth(veh, engineHealth)
            SetVehicleBodyHealth(veh, bodyHealth)
            SetVehicleFuelLevel(veh, fuelLevel)
            SetVehicleDirtLevel(veh, dirtLevel)
            
            for door, _ in pairs(brokenDoors) do
                SetVehicleDoorBroken(veh, door, true)
            end
            for window, _ in pairs(brokenWindows) do
                SmashVehicleWindow(veh, window)
            end
            for tire, completely in pairs(brokenTires) do
                SetVehicleTyreBurst(veh, tire, completely, 1000.0)
            end
            
            SetVehicleWheelHealth(veh, wheelIndex, health + 0.0)
        end
    end
end)

RegisterNetEvent('bw_mechanicjob:client:removeTire', function(veh, coords, boneName)
    local hasCarjack = exports.ox_inventory:Search('count', 'carjack') > 0
    if not hasCarjack then
        return exports.qbx_core:Notify("Du brauchst einen Wagenheber (carjack)!", "error")
    end
    
    local map = {
        ['wheel_lf'] = 0, ['wheel_rf'] = 1, ['wheel_lm1'] = 2, ['wheel_rm1'] = 3,
        ['wheel_lr'] = 4, ['wheel_rr'] = 5, ['wheel_lm2'] = 6, ['wheel_rm2'] = 7,
        ['wheel_lm3'] = 8, ['wheel_rm3'] = 9
    }
    
    local wheelIdx = map[boneName]
    
    if not wheelIdx then
        local closestBoneName = nil
        local closestDist = 999.0
        for bName, _ in pairs(map) do
            local bIdx = GetEntityBoneIndexByName(veh, bName)
            if bIdx ~= -1 then
                local wheelPos = GetWorldPositionOfEntityBone(veh, bIdx)
                local dist = #(coords - wheelPos)
                if dist < closestDist then
                    closestDist = dist
                    closestBoneName = bName
                end
            end
        end
        if closestBoneName then wheelIdx = map[closestBoneName] end
    end
    
    if not wheelIdx then return end
    
    exports.scully_emotemenu:playEmoteByCommand('mechanic')
    
    if lib.progressBar({
        duration = 6000,
        label = 'Rad wird abmontiert...',
        canCancel = true,
        disable = { move = true, car = true, combat = true, mouse = false }
    }) then
        exports.scully_emotemenu:cancelEmote()
        
        if not NetworkHasControlOfEntity(veh) then
            NetworkRequestControlOfEntity(veh)
            local timeout = 2000
            while not NetworkHasControlOfEntity(veh) and timeout > 0 do
                Wait(100)
                timeout = timeout - 100
            end
        end
        
        -- Break off the wheel visually (removes rim + rubber)
        BreakOffVehicleWheel(veh, wheelIdx, false, true, true, false)
        
        -- Sync state over Qbox persistence to not immediately restore the wheel
        local props = lib.getVehicleProperties(veh)
        if props and props.tyres then
            props.tyres[tostring(wheelIdx)] = 2
            props.tyres[wheelIdx] = 2
            lib.setVehicleProperties(veh, props)
            
            if NetworkGetEntityIsNetworked(veh) then
                local netId = NetworkGetNetworkIdFromEntity(veh)
                TriggerServerEvent('bw_mechanicjob:server:updateVehicleProperties', netId, props)
                TriggerServerEvent('qb-vehicletuning:server:SaveVehicleProps', props)
            end
        end
        
        -- Give player the old tire
        TriggerServerEvent('bw_mechanicjob:server:giveItem', 'old_car_tire')
        
        exports.qbx_core:Notify("Rad erfolgreich abmontiert!", "success")
    else
        exports.scully_emotemenu:cancelEmote()
    end
end)
