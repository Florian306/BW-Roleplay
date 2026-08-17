local QBCore = exports['qb-core']:GetCoreObject()
local myHeight = 180
local myScale = 1.0
local hasScaleApplied = false

-- Function to calculate scale from height (180cm = 1.0)
local function getScaleFromHeight(height)
    if not height or type(height) ~= "number" then return 1.0 end
    return height / 180.0
end

local function length(v)
    return math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
end

local function applyEntityMatrix(ped, scale)
    local right, forward, up, pos = GetEntityMatrix(ped)
    
    local rLen = length(right)
    local fLen = length(forward)
    local uLen = length(up)
    
    -- Prevent division by zero if vectors are somehow 0 (e.g. during spawn)
    if rLen == 0 or fLen == 0 or uLen == 0 then return end
    
    right = (right / rLen) * scale
    forward = (forward / fLen) * scale
    up = (up / uLen) * scale
    
    SetEntityMatrix(ped, right, forward, up, pos)
end

local function promptForHeight()
    local dialog = lib.inputDialog('Körpergröße festlegen', {
        {
            type = 'number',
            label = 'Körpergröße (in cm)',
            description = 'Wie groß ist dein Charakter? (140 - 220)',
            required = true,
            min = 140,
            max = 220,
            default = 180
        }
    })

    if not dialog or not dialog[1] then
        -- User closed it, prompt again
        Wait(1000)
        return promptForHeight()
    end

    local height = tonumber(dialog[1])
    lib.callback.await('bw_pedscale:server:saveHeight', false, height)
    
    myHeight = height
    myScale = getScaleFromHeight(myHeight)
    lib.notify({title = 'Erfolg', description = 'Körpergröße auf ' .. height .. 'cm festgelegt.', type = 'success'})
end

local function applyScaleLoop()
    CreateThread(function()
        while true do
            Wait(0)
            local ped = PlayerPedId()
            
            if myScale ~= 1.0 then
                if IsPedInAnyVehicle(ped, false) or IsPedFalling(ped) or IsPedRagdoll(ped) then
                    if hasScaleApplied then
                        applyEntityMatrix(ped, 1.0)
                        hasScaleApplied = false
                    end
                else
                    applyEntityMatrix(ped, myScale)
                    hasScaleApplied = true
                end
            else
                if hasScaleApplied then
                    applyEntityMatrix(ped, 1.0)
                    hasScaleApplied = false
                end
            end
        end
    end)
end

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    Wait(5000) -- Wait for appearance to load
    local PlayerData = QBCore.Functions.GetPlayerData()
    
    print("[bw_pedscale] Player loaded. Metadata height: " .. tostring(PlayerData.metadata.height))
    if not PlayerData.metadata.height or PlayerData.metadata.height == 0 then
        promptForHeight()
    else
        myHeight = PlayerData.metadata.height
        myScale = getScaleFromHeight(myHeight)
        print("[bw_pedscale] Loaded existing height: " .. tostring(myHeight) .. " -> Scale: " .. tostring(myScale))
    end
end)

RegisterNetEvent('bw_pedscale:client:updateHeight', function(newHeight)
    myHeight = newHeight
    myScale = getScaleFromHeight(myHeight)
    print("[bw_pedscale] Height updated via event: " .. tostring(myHeight) .. " -> Scale: " .. tostring(myScale))
end)

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        Wait(1000)
        local PlayerData = QBCore.Functions.GetPlayerData()
        if PlayerData and PlayerData.metadata and PlayerData.metadata.height then
            myHeight = PlayerData.metadata.height
            myScale = getScaleFromHeight(myHeight)
            print("[bw_pedscale] Script restarted. Recovered height: " .. tostring(myHeight))
        end
    end
end)

-- Start the loop automatically
applyScaleLoop()
