local sell = false
local inZone = false
local buyers = {}
local activePromise = nil

RegisterNUICallback('submitOffer', function(data, cb)
    SetNuiFocus(false, false)
    if activePromise then
        activePromise:resolve(data.price)
        activePromise = nil
    end
    cb('ok')
end)

RegisterNUICallback('cancelOffer', function(data, cb)
    SetNuiFocus(false, false)
    if activePromise then
        activePromise:resolve(nil)
        activePromise = nil
    end
    cb('ok')
end)

local function openNegotiationUI(item, amount, marketPrice, tolerance)
    activePromise = promise.new()
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'open',
        data = {
            item = item,
            itemLabel = Bridge.Inventory.GetItemInfo(item).label,
            amount = amount,
            marketPrice = marketPrice,
            tolerance = tolerance
        }
    })
    return Citizen.Await(activePromise)
end

local function walkAway(targ)
    FreezeEntityPosition(targ, false)
    ClearPedTasks(targ)
end

local function sellDrug(item, amount, price, targ)
    PoliceCall(20)
    if IsPedInAnyVehicle(PlayerPedId(), true) then
        Bridge.Notify.SendNotify(Bridge.Language.Locale('Cornerselling.inVeh'), 'error')
        walkAway(targ)
        return
    end

    if not progressbar(Bridge.Language.Locale('Cornerselling.selling', Bridge.Inventory.GetItemInfo(item).label, price)) then
        walkAway(targ)
        return
    end
    buyers[targ] = 'sold'
    TriggerServerEvent('md-drugs:server:sellCornerDrugs', item, amount, price, NetworkGetNetworkIdFromEntity(targ))
    walkAway(targ)
 end

local function deny(targ)
    PoliceCall(20)
    buyers[targ] = 'sold'
    if not progressbar(Bridge.Language.Locale('Cornerselling.deny'), 4000, {
		dict = 'anim@amb@casino@brawl@fights@argue@',
		clip = 'arguement_loop_mp_m_brawler_01',
		flag = 49
	}) then return end
    walkAway(targ)
end

local function getClosestPed()
    local coords = GetEntityCoords(PlayerPedId())
    local distance = 10.0
    local pedList = GetGamePool('CPed')
    local closestDistance = 1000.0
    local PED = nil
    for i = 1, #pedList do
        local ped = pedList[i]
        if ped ~= PlayerPedId() then
            local pedCoords = GetEntityCoords(ped)
            local dist = #(coords - pedCoords)
            if dist < closestDistance then
                PED = ped
                closestDistance = dist
            end
        end
    end
    if PED and closestDistance < distance then
        return PED, closestDistance
    else
        return nil
    end
end

local function findPed()
    local targ = nil

    repeat
        Wait(100)
        targ = getClosestPed()
        if IsPedInAnyVehicle(targ, false) or GetEntityHealth(targ) == 0 or not IsPedHuman(targ) then
            targ = nil
        end
        if buyers[targ] then
            targ = nil
        end
        if inZone then
            targ = nil
        end
    until targ ~= nil or sell == false

    if not sell then return end
    buyers[targ] = true

    Bridge.HelpText.ShowHelpText(Bridge.Language.Locale('Cornerselling.wait'))

    repeat
        Wait(1000)
        TaskGoToCoordAnyMeans(targ, GetEntityCoords(PlayerPedId()), 1.0, 0, 0, 0, 0)
    until #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(targ)) < 2.0 or sell == false or inZone

    if not sell then return end

    TaskTurnPedToFaceEntity(targ, PlayerPedId(), -1)
    Bridge.HelpText.HideHelpText()
    CreateThread(function()
        Wait(45000)
        walkAway(targ)
        buyers[targ] = 'sold'
    end)
    return targ
end

local function checkItems()
    local has = false
    for k, v in pairs (GlobalState.DrugNames) do
        if Bridge.Inventory.HasItem(v) then
            has = true
            break
        end
    end
    if not has then
        Bridge.Notify.SendNotify(Bridge.Language.Locale('Cornerselling.nodrugs', 'error'))
        return false
    end
    return true
end

local function Cornersell()
    if inZone then sell = false return end

    if not sell then
        return
    end

    local hasDrugs = checkItems()
    if not hasDrugs then
        sell = false
        return
    end

    Bridge.HelpText.ShowHelpText(Bridge.Language.Locale('Cornerselling.searching'))

    local targ = findPed()
    local data = Bridge.Callback.Trigger('md-drugs:server:cornerselling:getAvailableDrugs', NetworkGetNetworkIdFromEntity(targ))
    if data == false then
        sell = false
        return
    end

    if data == 'robbed' then
        TaskGoStraightToCoord(targ, -1858.232910, -1242.395630, 8.60510, 100.0, -1, 0.0, 0.0)
        SetPedMoveRateOverride(targ, 10.0)
        local got = false
        Bridge.Target.AddLocalEntity(targ, {
            {
                label = Bridge.Language.Locale('Cornerselling.targetTakeBack'),
                icon = Bridge.Language.Locale("Cornerselling.targetTakeBackIcon"),
                action =   function()
                    got = true
                    TriggerServerEvent('md-drugs:server:getBackRobbed',  NetworkGetNetworkIdFromEntity(targ))
                    Cornersell()
                end,
                canInteract = function()
                    if IsEntityDead(targ) and not got then
                        return true
                    end
                end,
            }
        })
        targets[#targets+1] = targ
    else
        Bridge.Anim.RequestDict("rcmme_tracey1")
        TaskStartScenarioInPlace(targ, "WORLD_HUMAN_STAND_IMPATIENT_UPRIGHT", 0, false)
        FreezeEntityPosition(targ, true)
        Bridge.Target.AddLocalEntity(targ, {
            {
                label = Bridge.Language.Locale('Cornerselling.targetSell'),
                icon = Bridge.Language.Locale("Cornerselling.targetSellIcon"),
                action =   function()
                    local rep = GetRep()
                    local repPoints = (rep.cornerselling and rep.cornerselling.rep) or 0
                    local wholesaleChance = math.random(1, 100)
                    local triggerWholesale = (repPoints >= 500 and wholesaleChance <= 20) -- 20% chance if rep >= 500

                    local marketPricePerGram = math.floor(data.price / data.amount)

                    if triggerWholesale then
                        local orderAmount = math.random(30, 70)
                        local totalPrice = math.floor(marketPricePerGram * orderAmount * 1.30)
                        
                        local confirm = lib.alertDialog({
                            header = 'Großbestellungs-Angebot',
                            content = ('Der Kunde flüstert: "Hey, ich brauche eine große Menge. Kannst du mir eine Lieferung von %dx %s an einen sicheren Ort bringen? Ich zahle dir %d € dafür. Du hast 2 Stunden Zeit."'):format(orderAmount, Bridge.Inventory.GetItemInfo(data.item).label, totalPrice),
                            centered = true,
                            cancel = true,
                            labels = {
                                confirm = 'Deal annehmen',
                                cancel = 'Lieber normal verkaufen'
                            }
                        })

                        if confirm == 'confirm' then
                            TriggerServerEvent('md-drugs:server:cornerselling:createWholesaleOrder', data.item)
                            deny(targ)
                            walkAway(targ)
                            Cornersell()
                            return
                        end
                    end
                    local repCurrent = GetRep()
                    local repPointsCurrent = (repCurrent.cornerselling and repCurrent.cornerselling.rep) or 0
                    
                    -- Calculate markup tolerance based on reputation points
                    local tolerance = 1.0
                    if repPointsCurrent >= 240 and repPointsCurrent < 600 then
                        tolerance = 1.10 -- 10% extra price markup accepted
                    elseif repPointsCurrent >= 600 and repPointsCurrent < 1200 then
                        tolerance = 1.20 -- 20% extra price markup accepted
                    elseif repPointsCurrent >= 1200 and repPointsCurrent < 1800 then
                        tolerance = 1.35 -- 35% extra price markup accepted
                    elseif repPointsCurrent >= 1800 and repPointsCurrent < 2400 then
                        tolerance = 1.50 -- 50% extra price markup accepted
                    elseif repPointsCurrent >= 2400 and repPointsCurrent < 4800 then
                        tolerance = 1.75 -- 75% extra price markup accepted
                    elseif repPointsCurrent >= 4800 then
                        tolerance = 2.00 -- 100% extra price markup accepted (double price!)
                    end

                    local playerPricePerGram = openNegotiationUI(data.item, data.amount, marketPricePerGram, tolerance)

                    if not playerPricePerGram then
                        deny(targ)
                        walkAway(targ)
                        Cornersell()
                        return
                    end

                    local totalPrice = playerPricePerGram * data.amount


                    -- Calculate buying probability based on price ratio adjusted by tolerance
                    local ratio = playerPricePerGram / marketPricePerGram
                    local adjustedRatio = ratio / tolerance
                    local chance = 0
                    if adjustedRatio <= 1.0 then
                        chance = 100
                    elseif adjustedRatio <= 1.2 then
                        chance = 75
                    elseif adjustedRatio <= 1.5 then
                        chance = 45
                    else
                        chance = 15
                    end

                    if math.random(1, 100) <= chance then
                        exports.qbx_core:Notify(('Der Kunde hat dein Angebot von %d € (%d €/g) akzeptiert!'):format(totalPrice, playerPricePerGram), 'success')
                        TriggerServerEvent('md-drugs:server:cornerselling:updateDealPrice', totalPrice)
                        Wait(100)
                        sellDrug(data.item, data.amount, totalPrice, targ)
                    else
                        exports.qbx_core:Notify('Der Preis ist dem Kunden zu hoch! Er hat das Geschäft abgelehnt.', 'error')
                        deny(targ)
                        walkAway(targ)
                    end
                    Cornersell()
                end,
                canInteract = function()
                    if buyers[targ] ~= 'sold' and sell then
                        return true
                    end
                end,
            },
            {
                label = Bridge.Language.Locale('Cornerselling.targetDeny'),
                icon = Bridge.Language.Locale("Cornerselling.targetDenyIcon"),
                action = function()
                    deny(targ)
                    walkAway(targ)
                    Cornersell()
                end,
                canInteract = function()
                    if buyers[targ] == true and sell then
                        return true
                    end
                end
            }
        })
        targets[#targets+1] = targ
    end
end

RegisterNetEvent('md-drugs:client:cornerselling', function()
    if inZone then
        Bridge.Notify.SendNotify(Bridge.Language.Locale('Cornerselling.inNoSellZone'), 'error')
        return
    end
    if sell then
        sell = false
        Bridge.HelpText.HideHelpText()
        Bridge.Notify.SendNotify(Bridge.Language.Locale('Cornerselling.stopped'), 'error')
    else
        sell = true
        Bridge.Notify.SendNotify(Bridge.Language.Locale('Cornerselling.start'), 'success')
        Cornersell()
    end
end)

CreateThread(function()
    for k, v in pairs (Config.Cornerselling.noSellZones) do
        Bridge.Point.Register(
        'MDDRUGNOSELLZONE'..k,
        v.loc,
        ((v.width or 10.0) + (v.length or 10.0)) / 2,
        nil,
        function()
           inZone = true
        end,
        function(point, data)
           inZone = false
        end
    )
    end
end)

RegisterNetEvent('md-drugs:client:cornersellCommand', function()
    ExecuteCommand('cornersell')
end)

local activeBurnedBlips = {}

RegisterNetEvent('md-drugs:client:addBurnedZoneBlip', function(gridId, x, y, radius, cooldownSecs)
    if activeBurnedBlips[gridId] then
        RemoveBlip(activeBurnedBlips[gridId])
    end
    
    local blip = AddBlipForRadius(x, y, 0.0, radius)
    SetBlipColour(blip, 1) -- Red
    SetBlipAlpha(blip, 128)
    
    activeBurnedBlips[gridId] = blip
    
    -- Cleanup thread
    CreateThread(function()
        Wait(cooldownSecs * 1000)
        if activeBurnedBlips[gridId] then
            RemoveBlip(activeBurnedBlips[gridId])
            activeBurnedBlips[gridId] = nil
        end
    end)
end)
