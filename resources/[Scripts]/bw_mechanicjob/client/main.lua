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
        TriggerServerEvent('bw_mechanicjob:server:consumeItem', part, plate)
        
        if part == "engine" then
            SetVehicleEngineHealth(veh, sharedConfig.maxStatusValues[part])
            TriggerServerEvent("vehiclemod:server:updatePart", plate, "engine", sharedConfig.maxStatusValues[part])
        elseif part == "body" then
            local enhealth = GetVehicleEngineHealth(veh)
            local realFuel = GetVehicleFuelLevel(veh)
            SetVehicleBodyHealth(veh, sharedConfig.maxStatusValues[part])
            TriggerServerEvent("vehiclemod:server:updatePart", plate, "body", sharedConfig.maxStatusValues[part])
            SetVehicleFixed(veh)
            SetVehicleEngineHealth(veh, enhealth)
            if GetVehicleFuelLevel(veh) ~= realFuel then
                SetVehicleFuelLevel(veh, realFuel)
            end
        else
            TriggerServerEvent("vehiclemod:server:updatePart", plate, part, sharedConfig.maxStatusValues[part])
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
            obd_scanner = { label = 'OBD Scanner', icon = 'fas fa-tablet-alt' }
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
                { name = 'obd_scanner', label = 'OBD Scanner', price = 5000, icon = 'fas fa-tablet-alt' }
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
