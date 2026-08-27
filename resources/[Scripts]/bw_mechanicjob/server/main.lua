local config = require 'config.server'
local sharedConfig = require 'config.shared'
local vehicleStatus = {}
local vehicleDrivingDistance = {}

MySQL.ready(function()
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS `mechanic_history` (
            `id` int(11) NOT NULL AUTO_INCREMENT,
            `plate` varchar(50) NOT NULL,
            `mechanic_name` varchar(100) NOT NULL,
            `part_repaired` varchar(50) NOT NULL,
            `date` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (`id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS `tuev_reports` (
            `id` int(11) NOT NULL AUTO_INCREMENT,
            `plate` varchar(50) NOT NULL,
            `mechanic_name` varchar(100) NOT NULL,
            `date` varchar(50) NOT NULL,
            `expires` varchar(50) NOT NULL,
            `brakes` varchar(50),
            `engine` varchar(50),
            `lights` BOOLEAN,
            `emissions` BOOLEAN,
            `notes` TEXT,
            `passed` BOOLEAN DEFAULT TRUE,
            PRIMARY KEY (`id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
    pcall(function() MySQL.query.await('ALTER TABLE tuev_reports ADD COLUMN passed BOOLEAN DEFAULT TRUE') end)
end)

local stash = {
    id = 'mechanicstash',
    label = locale('labels.stash'),
    slots = 500,
    weight = 4000000,
    owner = false,
    groups = {mechanic = 0},
    coords = sharedConfig.locations.stash
}
CreateThread(function()
    while GetResourceState('ox_inventory') ~= 'started' do Wait(100) end
    Wait(1000)
    pcall(function()
        exports.ox_inventory:RegisterStash(stash.id, stash.label, stash.slots, stash.weight, stash.owner, stash.groups, stash.coords)
    end)
end)

-- Functions

local function isVehicleOwned(plate)
    local count = MySQL.scalar.await('SELECT count(*) from player_vehicles WHERE plate = ?', {plate})
    return count > 0
end

local function getVehicleStatus(plate)
    local result = MySQL.query.await('SELECT status FROM player_vehicles WHERE plate = ?', {plate})
    if result[1] and result[1].status then
        return json.decode(result[1].status)
    end
end

local function isAuthorized(citizenId)
    for i = 1, #config.authorizedIds do
        if config.authorizedIds[i] == citizenId then
            return true
        end
    end
    return false
end

-- Callbacks

lib.callback.register('qb-vehicletuning:server:GetDrivingDistances', function()
    return vehicleDrivingDistance
end)

lib.callback.register('qb-vehicletuning:server:IsVehicleOwned', function(_, plate)
    return MySQL.scalar.await('SELECT 1 from player_vehicles WHERE plate = ?', {plate})
end)

lib.callback.register('qb-vehicletuning:server:GetAttachedVehicle', function()
    return sharedConfig.plates
end)

lib.callback.register('qbx_mechanicjob:server:spawnVehicle', function(source, vehicleName, vehicleCoords)
	local netId = qbx.spawnVehicle({
        model = joaat(vehicleName),
        spawnSource = vehicleCoords,
        warp = GetPlayerPed(source)
    })
	return netId
end)

lib.callback.register('bw_mechanicjob:server:GetTuevArchive', function(source, plate)
    if not plate then return {} end
    local result = MySQL.query.await('SELECT * FROM tuev_reports WHERE plate = ? ORDER BY id DESC LIMIT 10', {plate})
    return result or {}
end)

lib.callback.register('bw_mechanicjob:server:GetHistory', function(source, plate)
    if not plate then return {} end
    local result = MySQL.query.await('SELECT mechanic_name, part_repaired, date FROM mechanic_history WHERE plate = ? ORDER BY date DESC LIMIT 20', {plate})
    return result or {}
end)

lib.callback.register('bw_mechanicjob:server:GetSocietyBalance', function(source)
    local balance = 0
    if GetResourceState('unicore_banking') == 'started' then
        balance = exports.unicore_banking:GetAccountBalance('mechanic')
    elseif GetResourceState('qbx_management') == 'started' then
        balance = exports['qbx_management']:GetAccount('mechanic')
    end
    return balance or 0
end)

lib.callback.register('qbx_mechanicjob:server:checkForItems', function(source, part)
    local itemName = sharedConfig.repairCostAmount[part].item
    local amountRequired = sharedConfig.repairCostAmount[part].costs
    local amount = exports.ox_inventory:Search(source, 'count', itemName)
    return amount >= amountRequired
end)

lib.callback.register('bw_mechanicjob:server:consumeAndGetDurability', function(source, part, plate)
    local itemName = sharedConfig.repairCostAmount[part].item
    local amountRequired = sharedConfig.repairCostAmount[part].costs
    local items = exports.ox_inventory:Search(source, 1, itemName)
    
    if not items or not next(items) then return false, 100.0 end
    
    local totalAmount = 0
    for _, item in pairs(items) do
        totalAmount = totalAmount + item.count
    end
    if totalAmount < amountRequired then return false, 100.0 end

    -- Get the first slot
    local slot, itemData = next(items)
    local durability = itemData.metadata and itemData.metadata.durability or 100.0
    
    -- Consume here so we ensure we consume the specific one we read the durability from
    exports.ox_inventory:RemoveItem(source, itemName, amountRequired, nil, slot)
    
    if plate then
        local Player = exports.qbx_core:GetPlayer(source)
        if Player then
            local mechanicName = Player.PlayerData.charinfo.firstname .. ' ' .. Player.PlayerData.charinfo.lastname
            MySQL.insert('INSERT INTO mechanic_history (plate, mechanic_name, part_repaired) VALUES (?, ?, ?)', {
                plate, mechanicName, part
            })
        end
    end
    
    return true, durability
end)

RegisterNetEvent('bw_mechanicjob:server:issueTuev', function(data)
    local src = source
    local Player = exports.qbx_core:GetPlayer(src)
    if not Player then return end
    
    local mechanicName = Player.PlayerData.charinfo.firstname .. ' ' .. Player.PlayerData.charinfo.lastname
    local dateStr = os.date('%d.%m.%Y')
    
    -- Calculate expiry date (1 month from now)
    local t = os.time()
    t = t + (30 * 24 * 60 * 60) -- Add 30 days
    local expiresStr = os.date('%d.%m.%Y', t)
    
    local passed = data.passed
    if passed == nil then passed = true end
    
    local metadata = {
        plate = data.plate,
        mechanic_name = mechanicName,
        date = dateStr,
        expires = expiresStr,
        brakes = data.brakes,
        engine = data.engine,
        lights = data.lights,
        emissions = data.emissions,
        notes = data.notes,
        passed = passed,
        description = 'Gutachten für Kennzeichen: ' .. data.plate
    }
    
    -- Speichere in der Datenbank für das Archiv
    MySQL.insert.await('INSERT INTO tuev_reports (plate, mechanic_name, date, expires, brakes, engine, lights, emissions, notes, passed) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)', {
        data.plate, mechanicName, dateStr, expiresStr, data.brakes, data.engine, data.lights, data.emissions, data.notes, passed
    })
    
    exports.ox_inventory:AddItem(src, 'tuev_bericht', 1, metadata)
end)

-- Events

RegisterNetEvent('qb-vehicletuning:server:SaveVehicleProps', function(vehicleProps)
    if not isVehicleOwned(vehicleProps.plate) then return end

    MySQL.update.await('UPDATE player_vehicles SET mods = ? WHERE plate = ?', {json.encode(vehicleProps), vehicleProps.plate})
end)

RegisterNetEvent('bw_mechanicjob:server:updateVehicleProperties', function(netId, props)
    local veh = NetworkGetEntityFromNetworkId(netId)
    if veh and veh ~= 0 then
        Entity(veh).state.vehicleProperties = props
    end
end)

RegisterNetEvent('bw_mechanicjob:server:syncWheelHealth', function(netId, wheelIndex, health)
    TriggerClientEvent('bw_mechanicjob:client:syncWheelHealth', -1, netId, wheelIndex, health)
end)

RegisterNetEvent('bw_mechanicjob:server:giveItem', function(itemName)
    local src = source
    exports.ox_inventory:AddItem(src, itemName, 1)
end)

RegisterNetEvent('vehiclemod:server:setupVehicleStatus', function(plate, engineHealth, bodyHealth)
    if not plate or type(plate) ~= 'string' then return end
    engineHealth = engineHealth or 1000.0
    bodyHealth = bodyHealth or 1000.0

    local statusInfo = vehicleStatus[plate] or getVehicleStatus(plate) or
        {
            engine = engineHealth,
            body = bodyHealth,
            radiator = sharedConfig.maxStatusValues.radiator,
            axle = sharedConfig.maxStatusValues.axle,
            brakes = sharedConfig.maxStatusValues.brakes,
            clutch = sharedConfig.maxStatusValues.clutch,
            fuel = sharedConfig.maxStatusValues.fuel,
            oil = sharedConfig.maxStatusValues.oil,
            oilQuality = 100.0
        }

    for k, v in pairs(sharedConfig.maxStatusValues) do
        if statusInfo[k] == nil then
            statusInfo[k] = v
        end
    end
    
    if statusInfo.oilQuality == nil then
        statusInfo.oilQuality = 100.0
    end

    vehicleStatus[plate] = statusInfo
    TriggerClientEvent("vehiclemod:client:setVehicleStatus", -1, plate, statusInfo)
end)

RegisterNetEvent('qb-vehicletuning:server:UpdateDrivingDistance', function(amount, plate)
    if not plate or type(plate) ~= 'string' then return end
    vehicleDrivingDistance[plate] = amount
    TriggerClientEvent('qb-vehicletuning:client:UpdateDrivingDistance', -1, vehicleDrivingDistance[plate], plate)
    local result = MySQL.query.await('SELECT plate FROM player_vehicles WHERE plate = ?', {plate})
    if not result[1] then return end

    MySQL.update.await('UPDATE player_vehicles SET drivingdistance = ? WHERE plate = ?', {amount, plate})
end)

RegisterNetEvent('qb-vehicletuning:server:LoadStatus', function(veh, plate) -- Used in old qb-garages
    if not plate or type(plate) ~= 'string' then return end
    vehicleStatus[plate] = veh
    TriggerClientEvent("vehiclemod:client:setVehicleStatus", -1, plate, veh)
end)

RegisterNetEvent('vehiclemod:server:updatePart', function(plate, part, level)
    if not vehicleStatus[plate] then return end

    local maxLevel = (part == "engine" or part == "body") and 1000 or 100
    vehicleStatus[plate][part] = level < 0 and 0 or level > maxLevel and maxLevel or level
    TriggerClientEvent("vehiclemod:client:setVehicleStatus", -1, plate, vehicleStatus[plate])
end)

RegisterNetEvent('qb-vehicletuning:server:SetPartLevel', function(plate, part, level)
    if not vehicleStatus[plate] then return end

    vehicleStatus[plate][part] = level
    TriggerClientEvent("vehiclemod:client:setVehicleStatus", -1, plate, vehicleStatus[plate])
end)

RegisterNetEvent('vehiclemod:server:fixEverything', function(plate)
    if not vehicleStatus[plate] then return end

    for k, v in pairs(sharedConfig.maxStatusValues) do
        vehicleStatus[plate][k] = v
    end

    TriggerClientEvent("vehiclemod:client:setVehicleStatus", -1, plate, vehicleStatus[plate])
end)

RegisterNetEvent('vehiclemod:server:saveStatus', function(plate) -- Used in old qb-garages
    if not vehicleStatus[plate] then return end

    MySQL.update.await('UPDATE player_vehicles SET status = ? WHERE plate = ?', { json.encode(vehicleStatus[plate]), plate })
end)

RegisterNetEvent('qb-vehicletuning:server:SetAttachedVehicle', function(k, veh)
    if not sharedConfig.plates[k] then return end

    sharedConfig.plates[k].AttachedVehicle = veh
    TriggerClientEvent('qb-vehicletuning:client:SetAttachedVehicle', -1, veh, k)
end)

lib.cron.new('*/3 * * * *', function()
    for _, plate in pairs(sharedConfig.plates) do
        if plate.AttachedVehicle then
            local veh = plate.AttachedVehicle
            if not DoesEntityExist(veh) then
                plate.AttachedVehicle = nil
            end
        end
    end
end)

exports.qbx_core:CreateUseableItem('obd_scanner', function(source, item)
    TriggerClientEvent('bw_mechanicjob:client:useOBDScannerEvent', source)
end)

local partsMapping = {
    ['car_engineblock'] = 'engine',
    ['car_radiator'] = 'radiator',
    ['car_axle'] = 'axle',
    ['car_brakes'] = 'brakes',
    ['car_clutch'] = 'clutch',
    ['car_body'] = 'body',
    ['car_fueltank'] = 'fuel',
    -- New items mapping
    ['car_transmission'] = 'transmission',
    ['car_suspension'] = 'suspension',
    ['car_battery'] = 'battery',
    ['car_alternator'] = 'alternator',
    ['car_sparkplugs'] = 'sparkplugs',
    ['car_exhaust'] = 'exhaust',
    ['car_steering'] = 'steering',
    ['car_electronics'] = 'electronics',
    ['car_fuelpump'] = 'fuelpump',
    ['car_turbo'] = 'turbo',
    ['car_drivebelt'] = 'drivebelt',
    ['car_airfilter'] = 'airfilter',
    ['car_waterpump'] = 'waterpump',
}

for itemName, part in pairs(partsMapping) do
    exports.qbx_core:CreateUseableItem(itemName, function(source, item)
        local condition = item.metadata and item.metadata.durability or 100
        TriggerClientEvent('bw_mechanicjob:client:usePartItem', source, part, condition, item.slot, itemName)
    end)
end

exports.qbx_core:CreateUseableItem('car_tire', function(source, item)
    local durability = item.metadata and item.metadata.durability or 100.0
    TriggerClientEvent('bw_mechanicjob:client:useTireItem', source, false, durability, item.slot)
end)

exports.qbx_core:CreateUseableItem('tirekit', function(source, item)
    TriggerClientEvent('bw_mechanicjob:client:useTireItem', source, true, 100.0, item.slot)
end)

exports.qbx_core:CreateUseableItem('motor_oil', function(source, item)
    local durability = item.metadata and item.metadata.durability or 100.0
    TriggerClientEvent('bw_mechanicjob:client:useMotorOil', source, item.slot, false, durability)
end)

exports.qbx_core:CreateUseableItem('motor_oil_recycled', function(source, item)
    local durability = item.metadata and item.metadata.durability or 100.0
    TriggerClientEvent('bw_mechanicjob:client:useMotorOil', source, item.slot, true, durability)
end)

exports.qbx_core:CreateUseableItem('oil_filter', function(source, item)
    local durability = item.metadata and item.metadata.durability or 100.0
    TriggerClientEvent('bw_mechanicjob:client:useOilFilter', source, item.slot, durability)
end)

exports.qbx_core:CreateUseableItem('oil_absorbent', function(source, item)
    TriggerClientEvent('bw_mechanicjob:client:useOilAbsorbent', source, item.slot)
end)

RegisterNetEvent('bw_mechanicjob:server:giveItem', function(itemName, amount)
    local src = source
    exports.ox_inventory:AddItem(src, itemName, amount or 1)
end)

exports('tuev_bericht', function(event, item, inventory, slot, data)
    if event == 'usingItem' then
        -- Hole das komplette Item inkl. Metadaten direkt aus dem Inventar Slot
        local slotData = exports.ox_inventory:GetSlot(inventory.id, slot)
        local metadata = slotData and slotData.metadata or {}
        
        print("tuev_bericht ueber ox_inventory server export benutzt! source:", inventory.id, "slotData:", json.encode(slotData))
        TriggerClientEvent('bw_mechanicjob:client:openTuev', inventory.id, metadata)
        return false -- Verhindere, dass das Item verschwindet
    end
end)

RegisterNetEvent('bw_mechanicjob:server:consumeSpecificItem', function(itemName, slot)
    local src = source
    exports.ox_inventory:RemoveItem(src, itemName, 1, nil, slot)
end)

RegisterNetEvent('bw_mechanicjob:server:sellOilWaste', function()
    local src = source
    local items = exports.ox_inventory:Search(src, 1, 'oil_waste')
    if items and next(items) then
        local slot, item = next(items)
        local quality = item.metadata and item.metadata.quality or 50.0
        exports.ox_inventory:RemoveItem(src, 'oil_waste', 1, nil, slot)
        
        -- Price based on quality: Max €150 (if quality 100), Min €30 (if quality 0)
        local payout = math.floor(30 + ((quality / 100) * 120))
        exports.ox_inventory:AddItem(src, 'black_money', payout)
        TriggerClientEvent('ox_lib:notify', src, { type = 'success', description = 'Du hast 1 Fass Altöl für €'..payout..' Schwarzgeld verkauft.' })
    else
        TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Du hast kein Altöl.' })
    end
end)

RegisterNetEvent('bw_mechanicjob:server:dumpOilWaste', function()
    local src = source
    local amount = exports.ox_inventory:Search(src, 'count', 'oil_waste')
    if amount > 0 then
        exports.ox_inventory:RemoveItem(src, 'oil_waste', 1)
        local payout = 15
        exports.ox_inventory:AddItem(src, 'cash', payout)
        TriggerClientEvent('ox_lib:notify', src, { type = 'success', description = 'Du hast 1 Fass Altöl legal entsorgt und €'..payout..' Prämie erhalten.' })
    else
        TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Du hast kein Altöl.' })
    end
end)

RegisterNetEvent('bw_mechanicjob:server:recycleOilWaste', function()
    local src = source
    local amount = exports.ox_inventory:Search(src, 'count', 'oil_waste')
    if amount > 0 then
        exports.ox_inventory:RemoveItem(src, 'oil_waste', 1)
        exports.ox_inventory:AddItem(src, 'motor_oil_recycled', 1)
        TriggerClientEvent('ox_lib:notify', src, { type = 'success', description = 'Altöl gefiltert! Du hast 1x Recyceltes Motoröl erhalten.' })
    else
        TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Du hast kein Altöl.' })
    end
end)

-- Commands

lib.addCommand('setvehiclestatus', {
    help = 'Set Vehicle Status',
    params = {
        {
            name = 'part',
            type = 'string',
            help = 'Type The Part You Want To Edit',
        },
        {
            name = 'amount',
            type = 'number',
            help = 'The Percentage Fixed',
        },
    },
    restricted = 'group.god'
}, function(source, args)
    local part = args.part:lower()
    local level = args.amount
    TriggerClientEvent("vehiclemod:client:setPartLevel", source, part, level)
end)

lib.addCommand('setmechanic', {
    help = 'Give Someone The Mechanic job',
    params = {
        {
            name = 'target',
            type = 'playerId',
            help = 'ID Of The Player',
        },
    },
}, function(source, args)
    local player = exports.qbx_core:GetPlayer(source)

    if isAuthorized(player.PlayerData.citizenid) then
        if args.target then
            local targetData = exports.qbx_core:GetPlayer(args.target)
            if targetData then
                targetData.Functions.SetJob("mechanic")
                TriggerClientEvent('QBCore:Notify', targetData.PlayerData.source, "You Were Hired As An Autocare Employee!")
                TriggerClientEvent('QBCore:Notify', source, "You have (" .. targetData.PlayerData.charinfo.firstname .. ") Hired As An Autocare Employee!")
            end
        else
            TriggerClientEvent('QBCore:Notify', source, "You Must Provide A Player ID!")
        end
    else
        TriggerClientEvent('QBCore:Notify', source, "You Cannot Do This!", "error")
    end
end)

lib.addCommand('firemechanic', {
    help = 'Fire A Mechanic',
    params = {
        {
            name = 'target',
            type = 'playerId',
            help = 'ID Of The Player',
        },
    },
}, function(source, args)
    local player = exports.qbx_core:GetPlayer(source)

    if isAuthorized(player.PlayerData.citizenid) then
        if args.target then
            local TargetData = exports.qbx_core:GetPlayer(args.target)
            if TargetData then
                if TargetData.PlayerData.job.name == "mechanic" then
                    TargetData.Functions.SetJob("unemployed")
                    TriggerClientEvent('QBCore:Notify', TargetData.PlayerData.source,  "You Were Fired As An Autocare Employee!")
                    TriggerClientEvent('QBCore:Notify', source, "You have (" .. TargetData.PlayerData.charinfo.firstname .. ") Fired As Autocare Employee!")
                else
                    TriggerClientEvent('QBCore:Notify', source, "Youre Not An Employee of Autocare!", "error")
                end
            end
        else
            TriggerClientEvent('QBCore:Notify', source, "You Must Provide A Player ID!", "error")
        end
    else
        TriggerClientEvent('QBCore:Notify', source, "You Cannot Do This!", "error")
    end
end)
RegisterNetEvent('bw_mechanicjob:server:SendBill', function(targetId, amount, reason)
    local src = source
    local Player = exports.qbx_core:GetPlayer(src)
    
    if not Player or Player.PlayerData.job.name ~= 'mechanic' then return end
    
    local Target = exports.qbx_core:GetPlayer(targetId)
    if not Target then
        TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Spieler nicht gefunden!' })
        return
    end
    
    if GetResourceState('qs-smartphone') == 'started' then
        -- qs-smartphone billing
        TriggerEvent('qs-smartphone:server:sendNewAppBill', src, targetId, amount, reason, 'mechanic')
        TriggerClientEvent('ox_lib:notify', src, { type = 'success', description = 'Rechnung erfolgreich versendet!' })
    else
        -- Fallback: direct deduction
        if Target.Functions.RemoveMoney('bank', amount, 'mechanic-bill') then
            -- Try to add to society
            if GetResourceState('unicore_banking') == 'started' then
                exports.unicore_banking:AddMoney('mechanic', amount, 'Rechnung: ' .. reason)
            elseif GetResourceState('qbx_management') == 'started' then
                exports['qbx_management']:AddMoney('mechanic', amount)
            end
            TriggerClientEvent('ox_lib:notify', src, { type = 'success', description = 'Rechnung bezahlt!' })
            TriggerClientEvent('ox_lib:notify', targetId, { type = 'inform', description = 'Rechnung über $' .. amount .. ' bezahlt.' })
        else
            TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Der Kunde hat nicht genug Geld!' })
            TriggerClientEvent('ox_lib:notify', targetId, { type = 'error', description = 'Du hast nicht genug Geld für die Mechaniker-Rechnung!' })
        end
    end
end)

lib.callback.register('bw_mechanicjob:server:GetSocietyBalance', function(source)
    local balance = 0
    if GetResourceState('unicore_banking') == 'started' then
        balance = exports.unicore_banking:GetAccountBalance('mechanic')
    elseif GetResourceState('qbx_management') == 'started' then
        balance = exports['qbx_management']:GetAccount('mechanic')
    end
    return balance or 0
end)

RegisterNetEvent('bw_mechanicjob:server:BuyPart', function(itemName, price)
    local src = source
    local Player = exports.qbx_core:GetPlayer(src)
    if not Player or Player.PlayerData.job.name ~= 'mechanic' then return end
    
    local balance = 0
    local paid = false
    
    -- Check society balance and deduct
    if GetResourceState('unicore_banking') == 'started' then
        balance = exports.unicore_banking:GetAccountBalance('mechanic')
        if balance >= price then
            exports.unicore_banking:RemoveMoney('mechanic', price, 'Einkauf: ' .. itemName)
            paid = true
        end
    elseif GetResourceState('qbx_management') == 'started' then
        balance = exports['qbx_management']:GetAccount('mechanic')
        if balance >= price then
            exports['qbx_management']:RemoveMoney('mechanic', price)
            paid = true
        end
    end
    
    if paid then
        exports.ox_inventory:AddItem(src, itemName, 1)
        TriggerClientEvent('ox_lib:notify', src, { type = 'success', description = 'Teil erfolgreich bestellt!' })
    else
        TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Nicht genug Geld in der Firmenkasse!' })
    end
end)

lib.callback.register('bw_mechanicjob:server:GetHistory', function(source, plate)
    if not plate then return {} end
    local result = MySQL.query.await('SELECT mechanic_name, part_repaired, date FROM mechanic_history WHERE plate = ? ORDER BY date DESC LIMIT 20', {plate})
    return result or {}
end)
