-- ============================================================================
-- SALARY DETECTION SYSTEM (No Core Modifications Required)
-- ============================================================================
-- This module monitors player bank accounts for salary deposits
-- and automatically logs them to the transaction history.
-- ============================================================================

local lastKnownBalances = {}

-- Monitor bank account changes every 5 seconds
CreateThread(function()
    while true do
        Wait(5000)
        
        local xPlayers = ESX.GetExtendedPlayers()
        for _, xPlayer in pairs(xPlayers) do
            if xPlayer then
                local identifier = xPlayer.identifier
                local currentBank = xPlayer.getAccount('bank').money
                
                -- Initialize if first time seeing this player
                if not lastKnownBalances[identifier] then
                    lastKnownBalances[identifier] = currentBank
                else
                    local previousBank = lastKnownBalances[identifier]
                    local difference = currentBank - previousBank
                    
                    -- If bank increased, check if it's a salary
                    if difference > 0 then
                        -- Check if this matches a salary amount (job salary)
                        local salary = xPlayer.job.grade_salary
                        local onDuty = xPlayer.job.onDuty
                        local expectedSalary = (xPlayer.job.grade_name == "unemployed" or onDuty) and salary or ESX.Math.Round(salary * Config.OffDutyPaycheckMultiplier)
                        
                        -- If the difference matches the expected salary (±1 for rounding)
                        if math.abs(difference - expectedSalary) <= 1 and expectedSalary > 0 then
                            -- This is likely a salary payment!
                            local personalAccount = nil
                            local bankingAccounts = Banking.Server.GetAccounts(identifier)
                            if bankingAccounts then
                                for _, acc in ipairs(bankingAccounts) do
                                    if acc.account_type == 'personal' then
                                        personalAccount = acc.account_number
                                        break
                                    end
                                end
                            end
                            
                            local jobLabel = xPlayer.job.label or 'Unknown'
                            local description = xPlayer.job.grade_name == "unemployed" and 'Arbeitslosengeld / Welfare Check' or ('Gehalt / Paycheck (' .. jobLabel .. ')')
                            
                            Banking.Server.LogTransaction({
                                to_identifier = identifier,
                                to_account = personalAccount,
                                amount = difference,
                                type = 'salary',
                                description = description
                            })
                            
                            if Config.Debug then
                                print(string.format('[Banking] ✓ Salary Detected: %s received %s€ (%s)', xPlayer.name, difference, description))
                            end
                        end
                    end
                    
                    -- Update last known balance
                    lastKnownBalances[identifier] = currentBank
                end
            end
        end
    end
end)

-- Clean up when player disconnects
AddEventHandler('esx:playerDropped', function(playerId, reason)
    local xPlayer = ESX.GetPlayerFromId(playerId)
    if xPlayer then
        lastKnownBalances[xPlayer.identifier] = nil
    end
end)

Banking.Info('Salary Detection System initialized (no core modifications required)')
