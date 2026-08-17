ESX = nil

if GetResourceState('es_extended') == 'started' then
    ESX = exports['es_extended']:getSharedObject()
elseif GetResourceState('qbx_core') == 'started' then
    ESX = {}
    ESX.Math = {}
    function ESX.Math.Round(value, numDecimalPlaces)
        if numDecimalPlaces then
            local power = 10^numDecimalPlaces
            return math.floor((value * power) + 0.5) / power
        else
            return math.floor(value + 0.5)
        end
    end
    
    -- --- CLIENT / SERVER COMMON BRIDGE ---
    
    if IsDuplicityVersion() then
        -- --- SERVER SIDE BRIDGE ---
        
        function ESX.GetPlayerFromId(source)
            local qbPlayer = exports.qbx_core:GetPlayer(source)
            if not qbPlayer then return nil end
            
            local xPlayer = {}
            xPlayer.identifier = qbPlayer.PlayerData.citizenid
            xPlayer.source = source
            
            function xPlayer.getName()
                return qbPlayer.PlayerData.charinfo.firstname .. ' ' .. qbPlayer.PlayerData.charinfo.lastname
            end
            
            function xPlayer.getIdentifier()
                return xPlayer.identifier
            end
            
            function xPlayer.getAccount(accountName)
                local account = accountName == 'money' and 'cash' or accountName
                return {
                    money = qbPlayer.Functions.GetMoney(account) or 0
                }
            end
            
            function xPlayer.removeAccountMoney(accountName, amount)
                local account = accountName == 'money' and 'cash' or accountName
                return qbPlayer.Functions.RemoveMoney(account, amount, "Banking")
            end
            
            function xPlayer.addAccountMoney(accountName, amount)
                local account = accountName == 'money' and 'cash' or accountName
                return qbPlayer.Functions.AddMoney(account, amount, "Banking")
            end
            
            function xPlayer.getMoney()
                return qbPlayer.Functions.GetMoney('cash') or 0
            end
            
            function xPlayer.addMoney(amount)
                return qbPlayer.Functions.AddMoney('cash', amount, "Banking")
            end
            
            function xPlayer.removeMoney(amount)
                return qbPlayer.Functions.RemoveMoney('cash', amount, "Banking")
            end
            
            -- Job-Kompatibilität
            xPlayer.job = {
                name = qbPlayer.PlayerData.job.name,
                label = qbPlayer.PlayerData.job.label,
                grade_name = qbPlayer.PlayerData.job.grade.name,
                grade = qbPlayer.PlayerData.job.grade.level,
                grade_salary = qbPlayer.PlayerData.job.payment or 0,
                onDuty = qbPlayer.PlayerData.job.onduty
            }
            
            return xPlayer
        end
        
        function ESX.GetPlayerFromIdentifier(identifier)
            local qbPlayer = exports.qbx_core:GetPlayerByCitizenId(identifier)
            if not qbPlayer then return nil end
            return ESX.GetPlayerFromId(qbPlayer.PlayerData.source)
        end
        
        function ESX.GetExtendedPlayers(key, val)
            local players = GetPlayers()
            local xPlayers = {}
            for i = 1, #players do
                local xPlayer = ESX.GetPlayerFromId(tonumber(players[i]))
                if xPlayer then
                    if not key or (key == 'job' and xPlayer.job.name == val) then
                        xPlayers[#xPlayers + 1] = xPlayer
                    end
                end
            end
            return xPlayers
        end
        
        -- Server Callback Registering (Promise Wrapper für ox_lib)
        function ESX.RegisterServerCallback(name, callback)
            lib.callback.register(name, function(source, ...)
                local p = promise.new()
                callback(source, function(...)
                    p:resolve({...})
                end, ...)
                local result = Citizen.Await(p)
                return table.unpack(result)
            end)
        end
        
    else
        -- --- CLIENT SIDE BRIDGE ---
        
        local PlayerData = {}
        
        CreateThread(function()
            while not LocalPlayer.state.isLoggedIn do
                Wait(100)
            end
            local qbData = exports.qbx_core:GetPlayerData()
            PlayerData.identifier = qbData.citizenid
            PlayerData.job = {
                name = qbData.job.name,
                grade_name = qbData.job.grade.name,
                grade = qbData.job.grade.level
            }
        end)
        
        RegisterNetEvent('qbx_core:client:onJobUpdate', function(job)
            PlayerData.job = {
                name = job.name,
                grade_name = job.grade.name,
                grade = job.grade.level
            }
        end)
        
        function ESX.GetPlayerData()
            return PlayerData
        end
        
        function ESX.ShowNotification(text)
            exports.qbx_core:Notify(text, 'inform')
        end
        
        -- Client Callback Triggering
        function ESX.TriggerServerCallback(name, callback, ...)
            local args = {...}
            CreateThread(function()
                local result = { lib.callback.await(name, false, table.unpack(args)) }
                callback(table.unpack(result))
            end)
        end
        
    end
end
