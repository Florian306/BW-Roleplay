-- ============================================================================
-- CARD NUI CALLBACKS
-- ============================================================================

RegisterNUICallback('checkAtBank', function(data, cb)
    local result = lib.callback.await('banking:server:checkAtBank', false)
    cb(result or {success = false})
end)

RegisterNUICallback('blockCard', function(data, cb)
    if not data.cardNumber then 
        cb({success = false, error = 'missing_card_number'})
        return
    end
    
    lib.callback('banking:server:blockCard', false, function(success, error)
        if success then
            cb({success = true})
        else
            cb({success = false, error = error or 'error_generic'})
        end
    end, data.cardNumber, data.block)
end)

RegisterNUICallback('requestPinReset', function(data, cb)
    if not data.cardNumber then 
        cb({success = false, error = 'missing_card_number'})
        return
    end
    
    -- Check if player is at Pacific Bank
    local playerCoords = GetEntityCoords(PlayerPedId())
    local pacificBank = vector3(253.30, 222.84, 106.28) -- Pacific Standard Bank
    local distance = #(playerCoords - pacificBank)
    
    if distance < 5.0 then
        cb({success = true})
    else
        cb({success = false, error = 'not_at_bank'})
    end
end)

