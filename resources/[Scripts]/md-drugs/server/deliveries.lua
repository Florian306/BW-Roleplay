if not Config.Drugs['deliveries'] then return end

local drugDeliveryItem = {
    {item = 'coke_brick', amount = 1},
    {item = 'weed_brick', amount = 1},
}
local Dealers = {}
local activeWholesale = {}

CreateThread(function()
    MySQL.query.await('ALTER TABLE deliveriesdealer MODIFY itemdata LONGTEXT', {})
    MySQL.query.await('ALTER TABLE deliveriesdealer MODIFY location LONGTEXT', {})

    local dealers = MySQL.query.await('SELECT * FROM dealers', {})
    if #dealers > 0 then
        for i = 1, #dealers do
            local coords = json.decode(dealers[i].coords)
            Dealers[#Dealers + 1] = {
                coords = vector4(coords.x, coords.y, coords.z, coords.w or 180.0),
                model = dealers[i].model or 'a_m_m_skater_01',
            }
        end
        GlobalState.MDDrugDealers = Dealers
    else
        MySQL.insert('INSERT INTO dealers (model, coords, createdby) VALUES (?, ?, ?)', {'a_m_m_skater_01', json.encode(vector4(1915.68, 154.22, 155.41, 6.88)), 'default'})
        Dealers[#Dealers + 1] = {
            coords = vector4(1915.68, 154.22, 155.41, 6.88),
            model = 'a_m_m_skater_01',
        }
        GlobalState.MDDrugDealers = Dealers
    end
end)

RegisterCommand('newdealer', function(source, args, rawCommand)
    local src = source
    if not IsPlayerAceAllowed(src, "command") then
        return
    end
    local model = args[1] or 'a_m_m_skater_01'
    local coords, heading = GetEntityCoords(GetPlayerPed(src)), GetEntityHeading(GetPlayerPed(src))
    local vec = vector4(coords.x, coords.y, coords.z, heading)
    MySQL.query.await('INSERT INTO dealers (model, coords, createdby) VALUES (?, ?, ?)', {model, json.encode(vec), Bridge.Framework.GetPlayerIdentifier(src)})
    Dealers[#Dealers + 1] = {
        coords = vec,
        model = model,
    }
    GlobalState.MDDrugDealers = Dealers
    Wait(1000)
    TriggerClientEvent('md-drugs:client:RefreshDealers', -1)
end, false)

TriggerClientEvent('chat:addSuggestion', -1, '/newdealer', 'Spawns a new delivery dealer at your location.', {
    { name="model", help="Ped model to use (optional)." }
})

RegisterNetEvent('md-drugs:server:buyItemDealer', function(item, dealerId)
    local src = source
    if not Dealers[dealerId] then return end
    if not checkDistance(src, Dealers[dealerId].coords, 5.0, 'md-drugs:server:buyItemDealer') then
        return
    end
    local itemExists = Config.Deliveries.Recipes[item]

    if not itemExists then
        Bridge.Prints.Warn(Bridge.Language.Locale('Deliveries.itemDoesntExist', Bridge.Framework.GetPlayerIdentifier(src), item))
        return
    end
    if Bridge.Framework.RemoveAccountBalance(src, 'cash', itemExists.price) then
       Bridge.Inventory.AddItem(src, itemExists.name, 1)
    else
        Bridge.Notify.Error(src, Bridge.Language.Locale('Deliveries.purchase_fail_funds'))
    end
end)

local active = {}
CreateThread(function()
    while true do
        Wait(60000) -- Check every 1 minute
        local currentTime = os.time()
        for id, data in pairs(activeWholesale) do
            if currentTime > data.timestop then
                activeWholesale[id] = nil
                MySQL.query.await('DELETE FROM deliveriesdealer WHERE cid = ?', {id})
                
                local Player = exports.qbx_core:GetPlayerByCitizenId(id)
                if Player then
                    exports.qbx_core:Notify(Player.PlayerData.source, 'Deine Großbestellung ist abgelaufen!', 'error')
                    TriggerClientEvent('md-drugs:client:cancelDelivery', Player.PlayerData.source)
                end
            end
        end
        for id, data in pairs(active) do
            if currentTime > data.timestop then
                active[id] = nil
                MySQL.query.await('DELETE FROM deliveriesdealer WHERE cid = ?', {id})
                
                local Player = exports.qbx_core:GetPlayerByCitizenId(id)
                if Player then
                    exports.qbx_core:Notify(Player.PlayerData.source, 'Deine Lieferung ist abgelaufen!', 'error')
                    TriggerClientEvent('md-drugs:client:cancelDelivery', Player.PlayerData.source)
                end
            end
        end
    end
end)

CreateThread(function()
    local deliveries = MySQL.query.await('SELECT * FROM deliveriesdealer', {})
    if deliveries and #deliveries > 0 then
        for i = 1, #deliveries do
            local itemdata = json.decode(deliveries[i].itemdata)
            local location = json.decode(deliveries[i].location)
            if itemdata.isWholesale then
                activeWholesale[deliveries[i].cid] = {
                    coords = vector4(location.x, location.y, location.z, location.w or 180.0),
                    item = itemdata.item,
                    amount = itemdata.amount,
                    price = itemdata.price,
                    delivered = itemdata.delivered or 0,
                    dealerCid = deliveries[i].cid,
                    dealerName = itemdata.dealerName or "Unbekannt",
                    timestop = deliveries[i].maxtime,
                    timeString = os.date('%H:%M', deliveries[i].maxtime)
                }
            else
                active[deliveries[i].cid] = {
                    coords = vector4(location.x, location.y, location.z, location.w or 180.0),
                    item = itemdata.item,
                    amount = itemdata.amount,
                    timestop = deliveries[i].maxtime,
                }
            end
        end
    end
end)

RegisterNetEvent('md-drugs:server:requestDelivery', function(dealerId)
    local src = source
    if not Dealers[dealerId] then return end
    if not checkDistance(src, Dealers[dealerId].coords, 5.0, 'md-drugs:server:requestDelivery') then
        return
    end
    local id = Bridge.Framework.GetPlayerIdentifier(src)
    if active[id] then
        local currentTime = os.time()
        if currentTime > active[id].timestop then
            Bridge.Notify.SendNotify(src, Bridge.Language.Locale('Deliveries.slowAf'), 'error')
            active[id] = nil
            return
        end
        Bridge.Notify.SendNotify(src, Bridge.Language.Locale('Deliveries.alreadyDelivering'), 'error')
        TriggerClientEvent('md-drugs:client:setLocation', src, active[id])
        return
    end
    local deliveryLoc = Config.Deliveries.Locations.dropOff[math.random(1, #Config.Deliveries.Locations.dropOff)]
    local item = drugDeliveryItem[math.random(1, #drugDeliveryItem)]
    active[id] = {
        coords = deliveryLoc.coords,
        item = item.item,
        amount = item.amount,
        timestop = os.time() + (15 * 60),
    }
    MySQL.query.await('INSERT INTO deliveriesdealer (cid, itemdata, maxtime, location) VALUES (?, ?, ?, ?)', {
       id, 
        json.encode({item = item.item, amount = item.amount}),
        active[id].timestop,
        json.encode({x = deliveryLoc.coords.x, y = deliveryLoc.coords.y, z = deliveryLoc.coords.z, w = deliveryLoc.coords.w or 180.0}),
    })
    Bridge.Inventory.AddItem(src, item.item, item.amount)
    TriggerClientEvent('md-drugs:client:setLocation', src, active[id])
end)

RegisterNetEvent('md-drugs:server:requestWholesaleOrder', function(dealerId)
    local src = source
    if not Dealers[dealerId] then return end
    if not checkDistance(src, Dealers[dealerId].coords, 5.0, 'md-drugs:server:requestWholesaleOrder') then
        return
    end

    local id = Bridge.Framework.GetPlayerIdentifier(src)
    if active[id] or activeWholesale[id] then
        return exports.qbx_core:Notify(src, 'Du hast bereits eine aktive Lieferung!', 'error')
    end

    local rep = getRep(src, 'cornerselling')
    if rep.rep < 500 then
        return exports.qbx_core:Notify(src, 'Du hast nicht genug Ruf auf der Straße (min. 500 Ruf)! Verticke erst etwas mehr Gras an Ecken.', 'error')
    end

    -- Find a drug type that the player has at least 20 of
    local selectedDrug = nil
    local count = 0
    for k, v in pairs(Config.Cornerselling.Drugs) do
        local qty = Bridge.Inventory.GetItemCount(src, k)
        if qty >= 20 then
            selectedDrug = k
            count = qty
            break
        end
    end

    if not selectedDrug then
        return exports.qbx_core:Notify(src, 'Du hast keine Drogen in Großmengen dabei! (min. 20x derselben Droge)', 'error')
    end

    -- Cap order amount between 20 and min(count, 80)
    local orderAmount = math.random(20, math.min(count, 80))
    local deliveryLoc = Config.Deliveries.Locations.dropOff[math.random(1, #Config.Deliveries.Locations.dropOff)]

    local pricePerItem = math.random(Config.Cornerselling.Drugs[selectedDrug].min, Config.Cornerselling.Drugs[selectedDrug].max)
    local totalPrice = math.floor(pricePerItem * orderAmount * 1.25) -- 25% bulk bonus!

    activeWholesale[id] = {
        coords = deliveryLoc.coords,
        item = selectedDrug,
        amount = orderAmount,
        price = totalPrice,
        timestop = os.time() + (120 * 60) -- 2 hours duration
    }

    MySQL.query.await('INSERT INTO deliveriesdealer (cid, itemdata, maxtime, location) VALUES (?, ?, ?, ?)', {
        id, 
        json.encode({item = selectedDrug, amount = orderAmount, isWholesale = true, price = totalPrice}),
        activeWholesale[id].timestop,
        json.encode({x = deliveryLoc.coords.x, y = deliveryLoc.coords.y, z = deliveryLoc.coords.z, w = deliveryLoc.coords.w or 180.0}),
    })

    exports.qbx_core:Notify(src, ('Der Dealer hat eine Großbestellung für dich: Bringe %dx %s zu dem markierten Kunden. Payout: %d €! Zeit: 2 Stunden'):format(orderAmount, Bridge.Inventory.GetItemInfo(selectedDrug).label, totalPrice), 'success')

    TriggerClientEvent('md-drugs:client:setLocation', src, activeWholesale[id])
end)

RegisterNetEvent('md-drugs:server:giveDeliveryItems', function(amount)
    local src = source
    local id = Bridge.Framework.GetPlayerIdentifier(src)
    amount = tonumber(amount)

    -- 1. Check for Wholesale delivery first
    if activeWholesale[id] then
        if not checkDistance(src, activeWholesale[id].coords, 5.0, 'md-drugs:server:giveDeliveryItems') then
            return
        end

        local itemLabel = Bridge.Inventory.GetItemInfo(activeWholesale[id].item).label
        local delivered = activeWholesale[id].delivered or 0
        local needed = activeWholesale[id].amount - delivered
        
        if not amount then amount = needed end
        if amount > needed then amount = needed end
        if amount <= 0 then return end

        if not Bridge.Inventory.RemoveItem(src, activeWholesale[id].item, amount) then
            exports.qbx_core:Notify(src, ('Du hast nicht genug %s dabei! Du brauchst mindestens %dx.'):format(itemLabel, amount), 'error')
            return
        end

        activeWholesale[id].delivered = delivered + amount

        if activeWholesale[id].delivered >= activeWholesale[id].amount then
            Bridge.Framework.AddAccountBalance(src, 'cash', activeWholesale[id].price)
            AddRep(src, 'cornerselling', 25) -- Large cornerselling rep bonus!
            exports.qbx_core:Notify(src, ('Großbestellung komplett übergeben! Du hast %d € erhalten.'):format(activeWholesale[id].price), 'success')

            activeWholesale[id] = nil
            MySQL.query.await('DELETE FROM deliveriesdealer WHERE cid = ?', {id})
            TriggerClientEvent('md-drugs:client:finishDelivery', src)
        else
            exports.qbx_core:Notify(src, ('Teillieferung: %dx abgegeben. Es fehlen noch %dx.'):format(amount, activeWholesale[id].amount - activeWholesale[id].delivered), 'success')
            local itemdata = {
                item = activeWholesale[id].item, 
                amount = activeWholesale[id].amount, 
                isWholesale = true, 
                price = activeWholesale[id].price,
                delivered = activeWholesale[id].delivered,
                dealerName = activeWholesale[id].dealerName
            }
            MySQL.query.await('UPDATE deliveriesdealer SET itemdata = ? WHERE cid = ?', {json.encode(itemdata), id})
            TriggerClientEvent('md-drugs:client:updateDeliveryProgress', src, activeWholesale[id].delivered)
        end
        return
    end

    -- 2. Normal Delivery fallback
    if not active[id] then
        return
    end
    if not checkDistance(src, active[id].coords, 5.0, 'md-drugs:server:giveDeliveryItems') then
        return
    end

    if not Bridge.Inventory.RemoveItem(src, active[id].item, active[id].amount) then
        Bridge.Notify.Error(src, Bridge.Language.Locale('Deliveries.deliveryFailed'))
        return
    end

    Bridge.Notify.SendNotify(src, Bridge.Language.Locale('Deliveries.delivery_success'), 'success') 
    AddRep(src, 'dealerrep', 1)
    active[id] = nil
    MySQL.query.await('DELETE FROM deliveriesdealer WHERE cid = ?', {id})
end)

RegisterNetEvent('md-drugs:server:cornerselling:createWholesaleOrder', function(drugItem)
    local src = source
    local id = Bridge.Framework.GetPlayerIdentifier(src)
    
    if active[id] or activeWholesale[id] then
        return exports.qbx_core:Notify(src, 'Du hast bereits eine aktive Lieferung!', 'error')
    end

    local orderAmount = math.random(30, 70)
    local deliveryLoc = Config.Deliveries.Locations.dropOff[math.random(1, #Config.Deliveries.Locations.dropOff)]

    local rep = getRep(src, 'cornerselling')
    local priceAdjust = rep.price or 1.0

    local pricePerItem = math.random(Config.Cornerselling.Drugs[drugItem].min, Config.Cornerselling.Drugs[drugItem].max)
    local totalPrice = math.floor(pricePerItem * priceAdjust * orderAmount * 1.30) -- 30% bulk bonus + reputation!

    local Player = exports.qbx_core:GetPlayer(src)
    local charName = Player and Player.PlayerData.charinfo and (Player.PlayerData.charinfo.firstname .. ' ' .. Player.PlayerData.charinfo.lastname) or "Unbekannt"

    activeWholesale[id] = {
        coords = deliveryLoc.coords,
        item = drugItem,
        amount = orderAmount,
        price = totalPrice,
        dealerCid = id,
        dealerName = charName,
        timestop = os.time() + (120 * 60), -- 2 hours duration
        timeString = os.date('%H:%M', os.time() + (120 * 60))
    }

    MySQL.query.await('INSERT INTO deliveriesdealer (cid, itemdata, maxtime, location) VALUES (?, ?, ?, ?)', {
        id, 
        json.encode({item = drugItem, amount = orderAmount, isWholesale = true, price = totalPrice, dealerName = charName}),
        activeWholesale[id].timestop,
        json.encode({x = deliveryLoc.coords.x, y = deliveryLoc.coords.y, z = deliveryLoc.coords.z, w = deliveryLoc.coords.w or 180.0}),
    })

    exports.qbx_core:Notify(src, ('Großbestellung gestartet: Bringe %dx %s zu dem markierten Treffpunkt. Zeitlimit: 2 Stunden! Payout: %d €'):format(orderAmount, Bridge.Inventory.GetItemInfo(drugItem).label, totalPrice), 'success')

    TriggerClientEvent('md-drugs:client:setLocation', src, activeWholesale[id])
end)

RegisterNetEvent('md-drugs:server:requestActiveDelivery', function()
    local src = source
    local id = Bridge.Framework.GetPlayerIdentifier(src)
    if activeWholesale[id] then
        if os.time() < activeWholesale[id].timestop then
            TriggerClientEvent('md-drugs:client:setLocation', src, activeWholesale[id])
        else
            activeWholesale[id] = nil
            MySQL.query.await('DELETE FROM deliveriesdealer WHERE cid = ?', {id})
        end
    elseif active[id] then
        if os.time() < active[id].timestop then
            TriggerClientEvent('md-drugs:client:setLocation', src, active[id])
        else
            active[id] = nil
            MySQL.query.await('DELETE FROM deliveriesdealer WHERE cid = ?', {id})
        end
    end
end)

RegisterNetEvent('md-drugs:server:startDealerTracker', function(dealerCid)
    local src = source
    local Player = exports.qbx_core:GetPlayerByCitizenId(dealerCid)
    if not Player then return end
    
    local dealerSrc = Player.PlayerData.source
    exports.qbx_core:Notify(src, 'Tracker aktiviert! Du erhältst nun alle 60 Sekunden ein Ping-Signal.', 'success')
    
    CreateThread(function()
        -- Ping immediately, then loop
        while activeWholesale[dealerCid] do
            local ped = GetPlayerPed(dealerSrc)
            if ped and ped ~= 0 then
                local coords = GetEntityCoords(ped)
                TriggerClientEvent('md-drugs:client:pingDealer', src, coords)
            end
            Wait(60000)
        end
    end)
end)