local sharedConfig = require 'config.shared'

local ox_inventory = exports.ox_inventory

function NewMetaDataLicense(src, itemName)
    local newMetaDataItem = ox_inventory:Search(src, 1, itemName)
    for _, v in pairs(newMetaDataItem) do --luacheck: ignore
        newMetaDataItem = v
        break
    end
    newMetaDataItem.metadata.mugShot = lib.callback.await('um-idcard:client:callBack:getMugShot', src)
    ox_inventory:SetMetadata(src, newMetaDataItem.slot, newMetaDataItem.metadata)
end

RegisterNetEvent('um-idcard:server:sendData', function(src, item, metadata)
    if metadata.mugShot then
        local source = src

        lib.callback('um-idcard:client:callBack:getClosestPlayer', src, function(player)
            if player ~= 0 then
                TriggerClientEvent('um-idcard:client:notifyOx', src, {
                    title = 'You showed your idcard',
                    desc = 'You are showing your ID Card to the closest player',
                    icon = 'id-card',
                    iconColor = 'green'
                })

                src = player
            end

            local pData = exports.qbx_core:GetPlayer(source).PlayerData
            local data = {
                firstname = metadata.firstname or pData.charinfo.firstname,
                lastname = metadata.lastname or pData.charinfo.lastname,
                birthdate = metadata.birthdate or pData.charinfo.birthdate,
                nationality = metadata.nationality or pData.charinfo.nationality,
                sex = metadata.sex or (pData.charinfo.gender == 0 and 'Male' or 'Female'),
                citizenid = metadata.citizenid or pData.citizenid,
                cardtype = item or "id_card",
                mugShot = metadata.mugShot,
                type = metadata.type
            }

            TriggerClientEvent('um-idcard:client:sendData', src, data)
        end)

        TriggerClientEvent('um-idcard:client:startAnim', src, item)
    else
        NewMetaDataLicense(src, item)
    end
end)

for k,_ in pairs(sharedConfig.licenses) do
    CreateRegisterItem(k)
end