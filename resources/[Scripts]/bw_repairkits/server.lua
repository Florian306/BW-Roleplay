if not lib then print('^1ox_lib must be started before this resource.^0') return end

local ox_inventory = exports.ox_inventory

exports('repairkit', function(event, item, inventory)
    if event == 'usingItem' then
        -- Trigger client side to attempt repair
        local success = lib.callback.await('bw_repairkits:client:useRepairKit', inventory.id, 'repairkit')
        if success then
            -- Item is consumed
            return true
        else
            -- Item is not consumed (e.g. cancelled progress bar or no vehicle nearby)
            return false
        end
    end
end)

exports('advancedrepairkit', function(event, item, inventory)
    if event == 'usingItem' then
        local success = lib.callback.await('bw_repairkits:client:useRepairKit', inventory.id, 'advancedrepairkit')
        if success then
            return true
        else
            return false
        end
    end
end)

exports('tirekit', function(event, item, inventory)
    if event == 'usingItem' then
        local success = lib.callback.await('bw_repairkits:client:useTireKit', inventory.id, 'tirekit')
        if success then
            return true
        else
            return false
        end
    end
end)
