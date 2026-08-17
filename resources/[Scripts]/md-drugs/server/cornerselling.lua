
local DrugDeals = {}
local drugsNames = {}
local soldPeds = {}
local MarketFluctuations = {}

for k, v in pairs(Config.Cornerselling.Drugs) do
    table.insert(drugsNames, k)
    MarketFluctuations[k] = math.random(80, 120) / 100 -- start with random fluctuation
end
GlobalState.DrugNames = drugsNames

GlobalState.MDDrugsLocations = Locations
local RobbedDrugs = {}

local ZoneSales = {}
local BurnedZones = {}

local savedZones = GetResourceKvpString('md_drugs_burnedzones')
if savedZones then
    BurnedZones = json.decode(savedZones) or {}
end

local function getGridId(coords)
    local cfg = Config.Cornerselling.BurnedZones
    if not cfg or not cfg.enabled then return "none", 0, 0 end
    local gridSize = cfg.gridSize or 150.0
    local gridX = math.floor(coords.x / gridSize)
    local gridY = math.floor(coords.y / gridSize)
    local centerX = gridX * gridSize + (gridSize / 2)
    local centerY = gridY * gridSize + (gridSize / 2)
    return gridX .. "_" .. gridY, centerX, centerY
end

-- Fluctuate prices every 10 minutes
CreateThread(function()
    while true do
        Wait(600000) -- 10 minutes
        for k, v in pairs(Config.Cornerselling.Drugs) do
            -- Fluctuate between 0.70 and 1.30 (70% to 130% of base value)
            MarketFluctuations[k] = math.random(70, 130) / 100
        end
    end
end)


local function beingRobbed(source, item, amount, ped)
    local src = source
    Bridge.Inventory.RemoveItem(src, item, amount)
    Bridge.Notify.SendNotify(src, Bridge.Language.Locale('Cornerselling.gotRobbed'), 'error')
    RobbedDrugs[src] = {item = item, amount = amount, ped = ped}
    return true
end

local function getDrugBack(source, item, amount)
    local src = source
    if RobbedDrugs[src] then
        if RobbedDrugs[src].item == item and RobbedDrugs[src].amount == amount then
            Bridge.Inventory.AddItem(src, item, amount)
            Bridge.Notify.SendNotify(src, Bridge.Language.Locale('Cornerselling.gotBack'), 'success')
            RobbedDrugs[src] = nil
            return true
        end
    end
end

Bridge.Callback.Register('md-drugs:server:cornerselling:getAvailableDrugs', function(source, ped)
    local src = source
    local rep = getRep(source, 'cornerselling')
    local priceAdjust = rep.price

    local ped = NetworkGetEntityFromNetworkId(ped)
    local pedCoords = GetEntityCoords(ped)
    if not checkDistance(src, pedCoords, 5.0, 'md-drugs:server:cornerselling:getAvailableDrugs') then
        return false
    end
    
    local cfg = Config.Cornerselling.BurnedZones
    if cfg and cfg.enabled then
        local id = Bridge.Framework.GetPlayerIdentifier(src)
        local gridId = getGridId(pedCoords)
        if BurnedZones[id] and BurnedZones[id][gridId] and BurnedZones[id][gridId] > os.time() then
            -- Zone is burned! Refuse to buy and call police.
            Bridge.Notify.SendNotify(src, 'Das Gebiet ist verbrannt! Die NPCs rufen die Cops!', 'error')
            TriggerClientEvent('md-drugs:client:PoliceCall', src, 100) -- Force police call
            -- Deduct rep
            AddRep(src, 'cornerselling', -(cfg.repLoss or 50))
            return false
        end
    end

    if soldPeds[src] == nil then
        soldPeds[src] = {}
    end

    if soldPeds[src][ped] then
        return false
    end

    for k, v in pairs(Config.Cornerselling.Drugs) do
        local count = Bridge.Inventory.GetItemCount(src, k)
        if count >= 1 then
            local maths = math.random(1,100)
            local robChanceAdjust = 1.0
            if rep.label == 'Corner Boy' then
                robChanceAdjust = 0.8
            elseif rep.label == 'Corner Man' then
                robChanceAdjust = 0.6
            elseif rep.label == 'Dope Peddler' then
                robChanceAdjust = 0.5
            elseif rep.label == 'Drug Supplier' then
                robChanceAdjust = 0.3
            elseif rep.label == 'Drug Pusher' then
                robChanceAdjust = 0.15
            elseif rep.label == 'Drug Lord' then
                robChanceAdjust = 0.05
            end
            
            local currentRobChance = math.floor(Config.Cornerselling.config.robChance * robChanceAdjust)
            
            if maths <= currentRobChance then
                beingRobbed(source, k, count, ped)
                soldPeds[src][ped] = {item = k, amount = count}
                return 'robbed'
            else
                local maxSell = 12
                if rep.label == 'Corner Boy' then
                    maxSell = 20
                elseif rep.label == 'Corner Man' then
                    maxSell = 30
                elseif rep.label == 'Dope Peddler' then
                    maxSell = 45
                elseif rep.label == 'Drug Supplier' then
                    maxSell = 65
                elseif rep.label == 'Drug Pusher' then
                    maxSell = 90
                elseif rep.label == 'Drug Lord' then
                    maxSell = 120
                end
                
                if count > maxSell then count = maxSell end
                local amount = math.random(1, count)
                local fluctuation = MarketFluctuations[k] or 1.0
                local price = (math.random(Config.Cornerselling.Drugs[k]['min'], Config.Cornerselling.Drugs[k]['max']) * amount) * priceAdjust * fluctuation
                DrugDeals[src] = {item = k, amount = amount, price = math.floor(price), ped = ped}
                soldPeds[src][ped] = DrugDeals[src]
                return DrugDeals[src]
            end
        end
    end
    return false
end)

Bridge.Callback.Register('md-drugs:server:hasDrugs', function(source)
    for k, v in pairs(Config.Cornerselling.Drugs) do
        if Bridge.Inventory.HasItem(source, k) then
            return true
        end
    end
    return false
end)

local function csCheck(src, item, amount, price)
    local isIn = false
    for k, v in pairs (Config.Cornerselling.Drugs) do
        if item == k then
            isIn = true
        end
    end

    if not isIn then return false end
    if DrugDeals[src] then
        if DrugDeals[src].item == item and DrugDeals[src].amount == amount and DrugDeals[src].price == price then
            return true
        end
    end
    return false
end

RegisterNetEvent('md-drugs:server:sellCornerDrugs', function(item, amount, price, peds)
    local src = source

    if not csCheck(src, item, amount, price) then
        return
    end

    local ped = NetworkGetEntityFromNetworkId(peds)
    local pedCoords = GetEntityCoords(ped)
    if not checkDistance(src, pedCoords, 5.0, 'md-drugs:server:sellCornerDrugs') then
        return
    end

    if not soldPeds[src] or not soldPeds[src][ped] then
        return
    end

    if not Bridge.Inventory.RemoveItem(src, item, amount) then
        Bridge.Notify.SendNotify(src, Bridge.Language.Locale('Cornerselling.notEnough'), 'error')
        DrugDeals[src] = nil
        return
    end

    AddRep(src, 'cornerselling', Config.Cornerselling.Drugs[item].rep * amount * 5)
    DrugDeals[src] = nil

    if Config.Cornerselling.config.MarkedBills then
        Bridge.Inventory.AddItem(src, 'markedbills', price, nil, {worth = price})
    elseif Config.Cornerselling.config.CustomItem ~= '' then
        Bridge.Inventory.AddItem(src, Config.Cornerselling.config.CustomItem, price)
    else
        Bridge.Framework.AddAccountBalance(src, 'cash', price)
    end
    
    local cfg = Config.Cornerselling.BurnedZones
    if cfg and cfg.enabled then
        local id = Bridge.Framework.GetPlayerIdentifier(src)
        local gridId, cX, cY = getGridId(pedCoords)
        
        if not ZoneSales[id] then ZoneSales[id] = {} end
        if not BurnedZones[id] then BurnedZones[id] = {} end
        
        ZoneSales[id][gridId] = (ZoneSales[id][gridId] or 0) + 1
        
        if ZoneSales[id][gridId] >= (cfg.maxSales or 10) then
            local cooldownSecs = (cfg.cooldownMins or 60) * 60
            BurnedZones[id][gridId] = os.time() + cooldownSecs
            ZoneSales[id][gridId] = 0 -- reset sales counter
            
            SetResourceKvp('md_drugs_burnedzones', json.encode(BurnedZones))
            
            Bridge.Notify.SendNotify(src, 'Dieses Gebiet ist jetzt zu heiß! (Verbrannt)', 'error')
            TriggerClientEvent('md-drugs:client:PoliceCall', src, 100)
            
            -- Tell client to draw a blip
            TriggerClientEvent('md-drugs:client:addBurnedZoneBlip', src, gridId, cX, cY, cfg.gridSize or 150.0, cooldownSecs)
        end
    end
end)

RegisterNetEvent('md-drugs:server:getBackRobbed', function(peds) 
    local src = source
    local tabl = RobbedDrugs[src]
    if tabl == nil then return end
    local ped = NetworkGetEntityFromNetworkId(peds)
    if ped ~= tabl.ped then return end
    if not checkDistance(src, GetEntityCoords(ped), 5.0, 'md-drugs:server:getBackRobbed') then
        return
     end
    getDrugBack(src, tabl.item, tabl.amount)
    RobbedDrugs[src] = nil
end)


RegisterCommand('cornersell', function(source, args, raw)
    local src = source
    if #Bridge.Framework.GetPlayersByJob('police') < Config.Cornerselling.config.policeRequired then
        Bridge.Notify.SendNotify(src, Bridge.Language.Locale('Cornerselling.notEnoughCops', Config.Cornerselling.config.policeRequired - #Bridge.Framework.GetPlayersByJob('police')), 'error')
        return
    end
    
    -- Sync existing burned zones for this player on start
    local cfg = Config.Cornerselling.BurnedZones
    if cfg and cfg.enabled then
        local id = Bridge.Framework.GetPlayerIdentifier(src)
        if BurnedZones[id] then
            for gridId, expTime in pairs(BurnedZones[id]) do
                local remaining = expTime - os.time()
                if remaining > 0 then
                    local parts = {}
                    for p in gridId:gmatch("[^_]+") do table.insert(parts, tonumber(p)) end
                    if #parts == 2 then
                        local gridSize = cfg.gridSize or 150.0
                        local cX = parts[1] * gridSize + (gridSize / 2)
                        local cY = parts[2] * gridSize + (gridSize / 2)
                        TriggerClientEvent('md-drugs:client:addBurnedZoneBlip', src, gridId, cX, cY, gridSize, remaining)
                    end
                else
                    BurnedZones[id][gridId] = nil
                end
            end
            SetResourceKvp('md_drugs_burnedzones', json.encode(BurnedZones))
        end
    end

    TriggerClientEvent('md-drugs:client:cornerselling', src)
end, false)

TriggerClientEvent('chat:addSuggestion', -1, '/cornersell', Bridge.Language.Locale('Cornerselling.comDes'))

RegisterServerEvent('md-drugs:server:cornerselling:stop', function()
    local src = source
    if DrugDeals[src] then
        DrugDeals[src] = nil
    end
end)

RegisterNetEvent('md-drugs:server:cornerselling:updateDealPrice', function(newPrice)
    local src = source
    if DrugDeals[src] then
        DrugDeals[src].price = newPrice
        if soldPeds[src] and soldPeds[src][DrugDeals[src].ped] then
            soldPeds[src][DrugDeals[src].ped].price = newPrice
        end
    end
end)

RegisterCommand('drugrep', function(source, args, raw)
    local src = source
    local rep = getRep(src, 'cornerselling')
    local dealerRep = getRep(src, 'dealerrep')
    
    if rep and dealerRep then
        exports.qbx_core:Notify(src, ('Dein Ruf auf der Straße:\nRang: %s\nRuf-Punkte (Cornersell): %d\nRuf-Punkte (Dealer): %d'):format(rep.label, rep.rep, dealerRep.rep), 'success')
    else
        exports.qbx_core:Notify(src, 'Dein Ruf konnte nicht geladen werden!', 'error')
    end
end, false)

TriggerClientEvent('chat:addSuggestion', -1, '/drugrep', 'Zeige deinen aktuellen Ruf im Drogenhandel an.')