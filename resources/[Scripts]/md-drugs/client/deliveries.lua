if not Config.Drugs['deliveries'] then return end
local dealer = {}
local buyer = nil

repeat Wait(100) until GlobalState.MDDrugDealers ~= nil

local function SpawnDealer()
    if #dealer >= 1 then
        for k,v in pairs (dealer) do
            DeletePed(v)
        end
        dealer = {}
    end
    for k,v in pairs(GlobalState.MDDrugDealers) do
        requestModel(v.model)
        dealer[k] = CreatePed(0, v.model, v.coords.x, v.coords.y, v.coords.z-1, v.coords.w, false, false)
        Freeze(dealer[k], true, v.coords.w)
        Bridge.Target.AddLocalEntity(dealer[k], {
            {
                icon = Bridge.Language.Locale('Deliveries.targetGetDelIcon'),
                label = Bridge.Language.Locale('Deliveries.targetGetDel'),
                action = function()
                    TriggerServerEvent('md-drugs:server:requestDelivery', k)
                end,
            },
            {
                icon = "fa-solid fa-truck-ramp-box",
                label = "Großbestellung annehmen",
                action = function()
                    TriggerServerEvent('md-drugs:server:requestWholesaleOrder', k)
                end,
            },
            {
                icon = Bridge.Language.Locale('Deliveries.targetOpenShopIcon'),
                label = Bridge.Language.Locale('Deliveries.targetOpenShop'),
                action = function()
                    local rep = GetRep()
                    local options = {}
                    for m, d in pairs (Config.Deliveries.Recipes) do
                        if rep.dealerrep >= d.minrep then
                            options[#options+1] = {
                                title = Bridge.Inventory.GetItemInfo(d.name).label,
                                description = '$' .. d.price,
                                icon = Bridge.Inventory.GetItemInfo(d.name).image,
                                onSelect = function()
                                    TriggerServerEvent('md-drugs:server:buyItemDealer', m, k)
                                end,
                            }
                        end
                    end
                    Bridge.Menu.Open({
                        id = 'DealerMenu',
                        title = Bridge.Language.Locale('Deliveries.shopHeader'),
                        description = Bridge.Language.Locale('Deliveries.shopHeader'),
                        options = options
                    })
                end,
            }
        })
    end
end

SpawnDealer()

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    TriggerServerEvent('md-drugs:server:requestActiveDelivery')
end)

AddEventHandler('onResourceStart', function(resourceName)
    if (GetCurrentResourceName() ~= resourceName) then return end
    Wait(2000)
    TriggerServerEvent('md-drugs:server:requestActiveDelivery')
end)

AddEventHandler('onResourceStop', function(resourceName)
    if (GetCurrentResourceName() ~= resourceName) then return end
    if buyer then
        DeletePed(buyer)
        buyer = nil
    end
    if deliveryBlip then
        RemoveBlip(deliveryBlip)
        deliveryBlip = nil
    end
end)

RegisterNetEvent('md-drugs:client:RefreshDealers', function()
    SpawnDealer()
end)

local deliveryBlip = nil
local currentDeliveryData = nil

RegisterNetEvent('md-drugs:client:setLocation', function(data)
    currentDeliveryData = data
    if buyer then
        DeletePed(buyer)
    end
    if deliveryBlip then
        RemoveBlip(deliveryBlip)
        deliveryBlip = nil
    end
    lib.hideTextUI()

    local coord = data.coords
    SetNewWaypoint(coord.x, coord.y)
    
    deliveryBlip = AddBlipForCoord(coord.x, coord.y, coord.z)
    SetBlipSprite(deliveryBlip, 501)
    SetBlipColour(deliveryBlip, 2) -- Green
    SetBlipScale(deliveryBlip, 1.0)
    SetBlipRoute(deliveryBlip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("Drogen Lieferung")
    EndTextCommandSetBlipName(deliveryBlip)

    requestModel("g_m_y_famdnf_01") 
    buyer = CreatePed(0, "g_m_y_famdnf_01",coord.x, coord.y, coord.z-1, coord.w, true, false)
    Freeze(buyer, true, coord.w)
    SetEntityAsMissionEntity(buyer, true, true)
    
    Entity(buyer).state:set('md_drugs_buyer', {
        dealerCid = data.dealerCid,
        dealerName = data.dealerName
    }, true)

    Bridge.Target.AddLocalEntity(buyer  ,  {
        {
            icon = Bridge.Language.Locale('Deliveries.targetHandOffIcon'),
            label = Bridge.Language.Locale('Deliveries.targetHandOff'),
            action = function()
                if not currentDeliveryData then return end
                local amountInInv = exports.ox_inventory:Search('count', currentDeliveryData.item)
                
                SetNuiFocus(true, true)
                local remainingSeconds = currentDeliveryData.timestop - GetCloudTimeAsInt()
                local remainingMinutes = math.floor(remainingSeconds / 60)
                local timeDisplay = remainingMinutes > 0 and ("Noch " .. remainingMinutes .. " Min.") or "Abgelaufen!"

                SendNUIMessage({
                    action = 'openDelivery',
                    data = {
                        itemLabel = Bridge.Inventory.GetItemInfo(currentDeliveryData.item).label or currentDeliveryData.item,
                        orderAmount = currentDeliveryData.amount,
                        deliveredAmount = currentDeliveryData.delivered or 0,
                        inventoryAmount = amountInInv,
                        totalPrice = currentDeliveryData.price,
                        timeLeft = timeDisplay
                    }
                })
            end,
        }
    })
end)

RegisterNUICallback('submitDelivery', function(data, cb)
    SetNuiFocus(false, false)
    if not currentDeliveryData then return cb('ok') end
    TriggerServerEvent('md-drugs:server:giveDeliveryItems', data.amount)
    cb('ok')
end)

RegisterNUICallback('cancelDelivery', function(data, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNetEvent('md-drugs:client:updateDeliveryProgress', function(newDelivered)
    if currentDeliveryData then
        currentDeliveryData.delivered = newDelivered
    end
end)

RegisterNetEvent('md-drugs:client:finishDelivery', function()
    if buyer then
        DeletePed(buyer)
        buyer = nil
    end
    if deliveryBlip then
        RemoveBlip(deliveryBlip)
        deliveryBlip = nil
    end
    lib.hideTextUI()
    currentDeliveryData = nil
end)

RegisterNetEvent('md-drugs:client:cancelDelivery', function()
    if buyer then
        DeletePed(buyer)
        buyer = nil
    end
    if deliveryBlip then
        RemoveBlip(deliveryBlip)
        deliveryBlip = nil
    end
    currentDeliveryData = nil
    SendNUIMessage({
        action = 'close'
    })
    SetNuiFocus(false, false)
end)

local interrogationCooldowns = {}

function attemptInterrogation(entity, netId, stateData, minChance, maxChance)
    local chance = math.random(minChance, maxChance)
    if math.random(1, 100) <= chance then
        exports.qbx_core:Notify("Käufer: 'Bitte tut mir nichts! Ein Typ namens " .. stateData.dealerName .. " bringt mir das Zeug!'", "success", 10000)
        TriggerServerEvent('md-drugs:server:startDealerTracker', stateData.dealerCid)
        Entity(entity).state:set('md_drugs_buyer', nil, true)
    else
        exports.qbx_core:Notify("Käufer: 'Fick euch, ich sag euch gar nichts!'", "error")
        interrogationCooldowns[netId] = GetGameTimer() + 30000
    end
end

function openInterrogationMenu(entity)
    local netId = NetworkGetNetworkIdFromEntity(entity)
    if interrogationCooldowns[netId] and GetGameTimer() < interrogationCooldowns[netId] then
        exports.qbx_core:Notify("Der Käufer verweigert momentan jede Aussage! (Warte kurz)", "error")
        return
    end

    local stateData = Entity(entity).state.md_drugs_buyer
    if not stateData then return end

    lib.registerContext({
        id = 'buyer_interrogation',
        title = 'Verhör: Drogenkäufer',
        options = {
            {
                title = 'Auf die freundliche Tour',
                description = 'Wer bringt dir das Zeug?',
                icon = 'comments',
                onSelect = function() attemptInterrogation(entity, netId, stateData, 5, 20) end
            },
            {
                title = 'Gefängnis androhen',
                description = 'Rede oder ab in den Bau!',
                icon = 'gavel',
                onSelect = function() attemptInterrogation(entity, netId, stateData, 30, 60) end
            },
            {
                title = 'Gewalt androhen',
                description = 'Schlagstock zücken',
                icon = 'hand-fist',
                onSelect = function() attemptInterrogation(entity, netId, stateData, 50, 85) end
            },
            {
                title = 'Bestechen ($500)',
                description = 'Geld anbieten',
                icon = 'money-bill',
                onSelect = function() attemptInterrogation(entity, netId, stateData, 85, 100) end
            }
        }
    })
    lib.showContext('buyer_interrogation')
end

CreateThread(function()
    exports.ox_target:addGlobalPed({
        {
            icon = 'fa-solid fa-handcuffs',
            label = 'Käufer verhören',
            groups = 'police',
            canInteract = function(entity)
                return Entity(entity).state.md_drugs_buyer ~= nil
            end,
            onSelect = function(data)
                openInterrogationMenu(data.entity)
            end
        }
    })
end)

RegisterNetEvent('md-drugs:client:pingDealer', function(coords)
    local pingBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(pingBlip, 161)
    SetBlipColour(pingBlip, 1) -- Red
    SetBlipScale(pingBlip, 1.2)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("Tracker: Drogendealer")
    EndTextCommandSetBlipName(pingBlip)
    
    SetTimeout(10000, function()
        if DoesBlipExist(pingBlip) then
            RemoveBlip(pingBlip)
        end
    end)
end)