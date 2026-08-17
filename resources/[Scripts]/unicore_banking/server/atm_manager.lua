-- ============================================================================
-- UniCore Banking - Player Owned ATMs (ATM Tycoon)
-- Server-side Manager
-- ============================================================================

if not Config.ATMTycoon or not Config.ATMTycoon.Enabled then return end

-- Store loaded ATMs in memory
-- Key: ATM ID (from DB), Value: Table { ent = entityId, data = rowData }
local ActiveATMs = {}

-- ============================================================================
-- [1] INITIALIZATION & LOADING
-- ============================================================================

-- Load all ATMs from the database and spawn them in the world
local function LoadPlayerATMs()
    MySQL.Async.fetchAll('SELECT * FROM player_atms', {}, function(results)
        if not results then return end

        local count = 0
        for i = 1, #results do
            local row = results[i]

            -- Decode JSON string columns
            local coords = json.decode(row.coords)
            local upgrades = json.decode(row.upgrades or '{}')
            local businessShare = json.decode(row.business_share or '{}')

            -- Prepare the runtime state object for the ATM
            local atmState = {
                id = row.id,
                owner = row.citizenid,
                cash = row.current_cash,
                fee = row.fee_percentage,
                isPreplaced = (row.is_preplaced == 1),
                model = tonumber(row.prop_model) or GetHashKey(row.prop_model),
                coords = coords, -- {x, y, z, h}
                upgrades = upgrades,
                shares = businessShare
            }

            if row.is_preplaced == 1 then
                -- For pre-placed ATMs, we DO NOT spawn a new object.
                -- We wait for clients/ox_target to interact with the existing map prop.
                -- We just keep the state in memory.
                ActiveATMs[row.id] = { ent = nil, data = atmState, coords = vector3(coords.x, coords.y, coords.z) }
                count = count + 1
            else
                -- For player-placed ATMs, we spawn the object server-side (OneSync)
                local model = GetHashKey(row.prop_model)
                local entityId = CreateObjectNoOffset(model, coords.x, coords.y, coords.z, true, true, false)

                if entityId and entityId ~= 0 then
                    SetEntityHeading(entityId, coords.h)
                    FreezeEntityPosition(entityId, true)

                    -- Use StateBags to sync data to all clients automatically
                    -- This avoids the need for constant callbacks when just looking at the ATM
                    Entity(entityId).state.atmData = atmState

                    ActiveATMs[row.id] = {
                        ent = entityId,
                        data = atmState,
                        coords = vector3(coords.x, coords.y, coords
                            .z)
                    }
                    count = count + 1
                else
                    print('^1[UniCore Banking] ERROR: Failed to spawn player ATM ID: ' .. tostring(row.id) .. '^0')
                end
            end
        end
        print('^2[UniCore Banking] ATM Tycoon: Loaded ' .. count .. ' player-owned ATMs.^0')
    end)
end

-- Start loading after a short delay to ensure OneSync/Dependencies are ready
Citizen.CreateThread(function()
    Citizen.Wait(2000)
    LoadPlayerATMs()
end)

-- ============================================================================
-- [2] API EXPORTS FOR OTHER SCRIPTS
-- ============================================================================

-- Returns the ATM state by DB ID
function GetATMData(id)
    if ActiveATMs[id] then
        return ActiveATMs[id].data
    end
    return nil
end

-- Checks if an ATM has enough cash, deducts it and pays the owner fee
function ProcessATMDeduction(atmId, withdrawAmount)
    local atm = ActiveATMs[atmId]
    if not atm then return false, "ATM_NOT_FOUND" end

    local state = atm.data

    if state.cash < withdrawAmount then
        return false, "INSUFFICIENT_ATM_CASH"
    end

    -- Calculate fee
    local feeAmount = math.floor(withdrawAmount * (state.fee / 100))
    local totalDeduction = withdrawAmount -- The ATM loses the full physical cash amount

    -- Deduct from physical ATM
    state.cash = state.cash - withdrawAmount

    -- Update Database
    MySQL.Async.execute('UPDATE player_atms SET current_cash = ? WHERE id = ?', { state.cash, atmId })

    -- Update StateBag if it's a spawned entity
    if atm.ent and DoesEntityExist(atm.ent) then
        Entity(atm.ent).state.atmData = state
    end

    -- TODO: Add money to the owner's bank account (feeAmount)
    -- We will implement the payment injection in transactions.lua next
    if feeAmount > 0 then
        -- AddTransaction(ownerAccount, ..., feeAmount, 'atm_fee', ...)
    end

    return true, feeAmount
end

-- Export the functions for use in transactions.lua
exports('GetATMData', GetATMData)
exports('ProcessATMDeduction', ProcessATMDeduction)

-- Allow clients to request the current state of pre-placed ATMs (since they lack StateBags)
RegisterNetEvent('unicore_banking:server:requestActiveATMs', function()
    local src = source
    local atmList = {}
    for id, atmData in pairs(ActiveATMs) do
        atmList[id] = atmData.data
    end
    TriggerClientEvent('unicore_banking:client:receiveActiveATMs', src, atmList)
end)
