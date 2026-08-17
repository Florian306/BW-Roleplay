local insurancePed = nil

-- Blip erstellen
CreateThread(function()
    local blip = AddBlipForCoord(Config.Ped.coords.x, Config.Ped.coords.y, Config.Ped.coords.z)
    SetBlipSprite(blip, Config.Ped.blip.sprite)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, Config.Ped.blip.scale)
    SetBlipColour(blip, Config.Ped.blip.color)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(Config.Ped.blip.label)
    EndTextCommandSetBlipName(blip)
end)

-- NPC Spawnen
CreateThread(function()
    local model = Config.Ped.model
    RequestModel(model)
    while not HasModelLoaded(model) do
        Wait(50)
    end

    insurancePed = CreatePed(4, model, Config.Ped.coords.x, Config.Ped.coords.y, Config.Ped.coords.z - 1.0, Config.Ped.coords.w, false, true)
    SetEntityHeading(insurancePed, Config.Ped.coords.w)
    FreezeEntityPosition(insurancePed, true)
    SetEntityInvincible(insurancePed, true)
    SetBlockingOfNonTemporaryEvents(insurancePed, true)
    SetModelAsNoLongerNeeded(model)

    -- Target hinzufügen
    exports.ox_target:addLocalEntity(insurancePed, {
        {
            name = 'bw_taxes:openMenu',
            icon = 'fas fa-file-invoice-dollar',
            label = 'Versicherungen verwalten',
            onSelect = function()
                TriggerServerEvent('bw_taxes:server:openMenu')
            end
        }
    })
end)

-- NUI Events
RegisterNetEvent('bw_taxes:client:openMenu', function(data)
    SendNUIMessage({
        action = 'open',
        krankenStatus = data.krankenStatus,
        kostenKranken = Config.Versicherung.kranken.kosten,
        kostenFahrzeug = Config.Versicherung.fahrzeug.kostenProFahrzeug,
        fahrzeuge = data.fahrzeuge
    })
    SetNuiFocus(true, true)
end)

RegisterNUICallback('close', function(_, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('toggleKranken', function(data, cb)
    TriggerServerEvent('bw_taxes:server:toggleKranken', data.state)
    cb('ok')
end)

RegisterNUICallback('toggleFahrzeug', function(data, cb)
    TriggerServerEvent('bw_taxes:server:toggleFahrzeug', data.plate, data.state)
    cb('ok')
end)

-- Resource Cleanup
AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    if insurancePed and DoesEntityExist(insurancePed) then
        DeleteEntity(insurancePed)
    end
end)
