webhook = ""

if config.selectSignCommand.Permissions.vRP.Enabled or config.resetSignsCommand.Permissions.vRP.Enabled then
    Proxy = module("vrp", "lib/Proxy")
    vRP = Proxy.getInterface("vRP")
end

QBCore = nil
if config.selectSignCommand.Permissions.QBCore.Enabled or config.resetSignsCommand.Permissions.QBCore.Enabled then
    QBCore = exports['qb-core']:GetCoreObject()
end

ESX = nil
if config.selectSignCommand.Permissions.ESX.Enabled or config.resetSignsCommand.Permissions.ESX.Enabled  then
    ESX = exports["es_extended"]:getSharedObject()
end

function UserHasPermission(source, location)

    if not location.EnablePermissions then
        return true
    end

    if location.AcePermissions.Enabled then
        if IsPlayerAceAllowed(source, location.AcePermissions.Permission) then
            return true
        end
    end

    -- ESX Permissions
    if location.ESX.Enabled then
        local xPlayer = ESX.GetPlayerFromId(source)
        if location.ESX.CheckJob.Enabled then
            for k, v in pairs(location.ESX.CheckJob.Jobs) do
                if xPlayer.job.name == v then
                    return true
                end
            end
        end
    end

    -- vRP Permission
    if location.vRP.Enabled then
        if location.vRP.CheckPermission.Enabled then
            for k, v in pairs(location.vRP.CheckPermission.Permissions) do
                if vRP.hasPermission({vRP.getUserId({source}),v}) then
                    return true
                end
            end
        end

        if location.vRP.CheckGroup.Enabled then
            for k, v in pairs(location.vRP.CheckGroup.Groups) do
                if vRP.hasGroup({vRP.getUserId({source}),v}) then
                    return true
                end
            end
        end
    end

    -- QBCore Permission
    if location.QBCore.Enabled then
        local player = QBCore.Functions.GetPlayer(source)
        if location.QBCore.CheckJob.Enabled then
            for k, v in pairs(location.QBCore.CheckJob.Jobs) do
                if player.PlayerData.job.name == v then
                    return true
                end
            end
        end
        if location.QBCore.CheckPermission.Enabled then
            for k, v in pairs(location.QBCore.CheckPermission.Permissions) do
                if QBCore.Functions.HasPermission(source, v) then
                    return true
                end
            end
        end
    end

    if location.QBX.Enabled then
        local player = exports.qbx_core:GetPlayer(source)
        if location.QBX.CheckJob.Enabled then
            for k, v in pairs(location.QBX.CheckJob.Jobs) do
                if player.PlayerData.job.name == v then
                    return true
                end
            end
        end
    end

    return false
end

exports('getSigns', function()
    return locations
end)

--- Fired on the server whenever a gantry sign is updated (player, API, or reset).
--- @param updatedBy number Player server ID, or 0 for API/system updates
--- @param signId number
--- @param laneValues table Lane icon values (e.g. speed_60, red_x, or empty string)
--- @param signText table|nil Text board lines
--- @param signIcon string|nil Text board icon
--- @param streetName string|nil
local function triggerSignUpdatedExternal(updatedBy, signId, laneValues, signText, signIcon, streetName)
    TriggerEvent("SmartMotorways:updateSignExternal", signId, laneValues, signText, signIcon or "No Icon", updatedBy, streetName)
end

if config.resetSignsCommand.enabled then
    RegisterCommand(config.resetSignsCommand.commandName, function(source)
        local source = source
        local permission = UserHasPermission(source, config.resetSignsCommand.Permissions)
        if permission then
            for k, v in pairs(locations) do
                -- Generate empty arrays based on the sign's actual lane count
                local emptySpeedsArray = {}
                local emptyTextArray = {}
                for i = 1, locations[k].lanes do
                    table.insert(emptySpeedsArray, "")
                    table.insert(emptyTextArray, "")
                end
                locations[k].defaultSpeeds = emptySpeedsArray
                locations[k].defaultIcon = "No Icon"
                locations[k].defaultText = emptyTextArray
                TriggerClientEvent("smartmotorways:syncSignsClient", -1, k, emptySpeedsArray, emptyTextArray, "No Icon")
                triggerSignUpdatedExternal(source, k, emptySpeedsArray, emptyTextArray, "No Icon", nil)
                Wait(100)
            end
        end
    end, false)
end

RegisterCommand(config.selectSignCommand.commandName, function(source)
    local source = source
    local permission = UserHasPermission(source, config.selectSignCommand.Permissions)
    if permission then
        TriggerClientEvent("smartmotorways:selectSign", source)
    end
end, false)


RegisterNetEvent("smartmotorways:updateSign", function(signId, newLaneValues, streetName, signText, signIcon)
    local source = source
    if UserHasPermission(source, config.selectSignCommand.Permissions) then
        
        locations[signId].defaultSpeeds = newLaneValues
        -- Generate empty text array based on sign's lane count if not provided
        if signText then
            locations[signId].defaultText = signText
        else
            local emptyTextArray = {}
            for i = 1, locations[signId].lanes do
                table.insert(emptyTextArray, "")
            end
            locations[signId].defaultText = emptyTextArray
        end

        locations[signId].defaultIcon = signIcon or "No Icon"

        SaveResourceFile(GetCurrentResourceName(), "locations.json", json.encode(locations, {indent = true}), -1)

        TriggerClientEvent("smartmotorways:syncSignsClient", -1, signId, newLaneValues, signText, signIcon)
        triggerSignUpdatedExternal(source, signId, newLaneValues, locations[signId].defaultText, signIcon, streetName)
        if config.logging.enabled then
            discordLog(source, signId, newLaneValues, streetName)
        end
    end
end)

RegisterNetEvent("SmartMotorways:apiUpdateSign")
AddEventHandler("SmartMotorways:apiUpdateSign", function(signId, speeds, signText, signIcon)
    if tonumber(source) == nil then
        local resolvedSignId = tonumber(signId)
        if resolvedSignId == nil or type(locations[resolvedSignId]) ~= "table" then
            return
        end

        locations[resolvedSignId].speeds = speeds

        TriggerClientEvent("smartmotorways:syncSignsClient", -1, resolvedSignId, speeds, signText, signIcon)
        triggerSignUpdatedExternal(0, resolvedSignId, speeds, signText, signIcon, nil)
    end
end)

RegisterNetEvent("SmartMotorways:apiResetSign")
AddEventHandler("SmartMotorways:apiResetSign", function(signId)
    if tonumber(source) == nil then
        -- Generate empty arrays based on sign's actual lane count
        local emptySpeedsArray = {}
        local emptyTextArray = {}
        for i = 1, locations[signId].lanes do
            table.insert(emptySpeedsArray, "")
            table.insert(emptyTextArray, "")
        end
        locations[signId].defaultSpeeds = emptySpeedsArray
        locations[signId].defaultIcon = "No Icon"
        locations[signId].defaultText = emptyTextArray
        TriggerClientEvent("smartmotorways:syncSignsClient", -1, signId, emptySpeedsArray, emptyTextArray, nil)
        triggerSignUpdatedExternal(0, signId, emptySpeedsArray, emptyTextArray, "No Icon", nil)
    end
end)


function discordLog(source, signId, signData, streetName)
    local value = ""
    for line = 1, #signData do
        value = value .. "\n" .. signData[line] 
    end
    local embed = {
          {
              ["fields"] = {
                {
                    ["name"] = "**Player:**",
                    ["value"] = GetPlayerName(source),
                    ["inline"] = true
                },
                {
                    ["name"] = "**Sign ID:**",
                    ["value"] = signId,
                    ["inline"] = true
                },
                {
                    ["name"] = "**Street Name:**",
                    ["value"] = tostring(streetName),
                    ["inline"] = false
                },
                {
                    ["name"] = "**Sign Data:**",
                    ["value"] = value,
                    ["inline"] = false
                },
              },
              ["color"] = config.logging.colour,
              ["title"] = config.logging.title,
              ["description"] = "",
              ["footer"] = {
                  ["text"] = "Timestamp: "..os.date(config.logging.dateFormat),
                  ["icon_url"] = config.logging.footerIcon,
              },
              ["thumbnail"] = {
                  ["url"] = config.logging.icon,
              },
          }
    }
    PerformHttpRequest(webhook, function(err, text, headers) end, 'POST', json.encode({username = config.logging.displayName, embeds = embed}), { ['Content-Type'] = 'application/json' })
end