-- ============================================================================
-- [0] RESOURCE NAME CHECK
-- ============================================================================
local currentResourceName = GetCurrentResourceName()
if currentResourceName ~= 'unicore_banking' then
    print('^1===============================================================================^0')
    print('^1[UniCore Banking] CRITICAL ERROR: Resource Name Mismatch!^0')
    print('^1The resource MUST be named "unicore_banking" to function correctly.^0')
    print('^1Current Name: ^3' .. currentResourceName .. '^0')
    print('^1Please rename the folder to "unicore_banking" and restart the server.^0')
    print('^1===============================================================================^0')
    -- We do not stop the server, but we warn heavily.
end

-- ============================================================================
-- [1] INITIALIZATION
-- ============================================================================
local ESX = ESX
Banking = Banking or {}
Banking.Server = Banking.Server or {}
Banking.Players = Banking.Players or {}
Banking.SystemActive = true
Banking.RateLimits = Banking.RateLimits or {}
Banking.HasOxInventory = GetResourceState('ox_inventory') == 'started'

-- ============================================================================
-- [2] EXPORTS
-- ============================================================================
exports('GetBankingObject', function()
    return Banking
end)

---Send notification to client
---@param source number|string Target source or -1 for all
---@param data table Notification data {title, description, type, icon}
function Banking.Notify(source, data)
    if Config.Notify == 'ox_lib' then
        TriggerClientEvent('ox_lib:notify', source, {
            title = data.title or 'Banking',
            description = data.description,
            type = data.type or 'inform',
            icon = data.icon or 'building-columns'
        })
    elseif Config.Notify == 'esx' then
        TriggerClientEvent('esx:showNotification', source, data.description)
    elseif Config.Notify == 'custom' then
        -- Trigger client-side Banking.Notify which handles the custom script
        TriggerClientEvent('unicore_banking:notify', source, data)
    end
end

CreateThread(function()
    Banking.Info('Banking System starting...')

    -- Auto-Import Database Setup if tables missing
    local successQuery = pcall(function() MySQL.query.await("SELECT 1 FROM banking_society_permissions LIMIT 1") end)
    if not successQuery then
        Banking.Info('Tabelle banking_society_permissions fehlt. Importiere sql/setup.sql...')
        local sqlContent = LoadResourceFile(GetCurrentResourceName(), 'sql/setup.sql')
        if sqlContent then
            for statement in string.gmatch(sqlContent, "([^;]+)") do
                local cleaned = statement:gsub("^%s*", ""):gsub("%s*$", "")
                if cleaned ~= "" and not cleaned:match("^%-%-") then
                    pcall(function()
                        MySQL.query.await(cleaned)
                    end)
                end
            end
            Banking.Info('Datenbank-Setup abgeschlossen!')
        else
            Banking.Error('setup.sql konnte nicht geladen werden!')
        end
    end

    -- Get ESX object
    if GetResourceState('es_extended') == 'started' then
        ESX = exports["es_extended"]:getSharedObject()
    end

    if not ESX then
        Banking.Error('Failed to get ESX object/bridge!')
        return
    end

    Banking.Info('ESX/Bridge loaded successfully!')

    -- Ensure card limit columns exist
    pcall(function()
        MySQL.query.await("ALTER TABLE bank_cards ADD COLUMN IF NOT EXISTS daily_limit DECIMAL(15,2) DEFAULT 5000.00")
    end)
    pcall(function()
        MySQL.query.await("ALTER TABLE bank_cards ADD COLUMN IF NOT EXISTS daily_spent DECIMAL(15,2) DEFAULT 0.00")
    end)
    pcall(function()
        MySQL.query.await("ALTER TABLE bank_cards ADD COLUMN IF NOT EXISTS last_reset BIGINT DEFAULT 0")
    end)

    -- Hook existing players
    local xPlayers = ESX.GetExtendedPlayers()
    for _, xPlayer in pairs(xPlayers) do
        Banking.Server.HookPlayer(xPlayer)
    end

    -- Auto-Migration: Add savings_goal column
    pcall(function()
        MySQL.query.await("ALTER TABLE bank_accounts ADD COLUMN IF NOT EXISTS savings_goal DECIMAL(15,2) DEFAULT 0.00")
    end)

    -- Auto-Migration: Add last_interest column
    pcall(function()
        MySQL.query.await("ALTER TABLE bank_accounts ADD COLUMN IF NOT EXISTS last_interest BIGINT DEFAULT 0")
    end)

    -- Auto-Migration: Fix status for fixed deposits
    pcall(function()
        -- 1. Fix ENUM constraint to allow 'fixed'
        MySQL.query.await(
            "ALTER TABLE bank_accounts MODIFY COLUMN account_type ENUM('personal', 'business', 'savings', 'fixed') DEFAULT 'personal'")

        -- 2. Recover broken accounts (that got saved as '' because of strict enum)
        MySQL.update.await(
            "UPDATE bank_accounts SET account_type = 'fixed' WHERE account_type = '' AND account_name LIKE 'Festgeld%'")

        -- 3. Ensure status is active
        MySQL.update.await(
            "UPDATE bank_accounts SET status = 'active' WHERE account_type = 'fixed' AND (status IS NULL OR status = '')")
    end)

    -- Auto-Migration: bank_investments fixes
    pcall(function()
        MySQL.query.await("ALTER TABLE bank_investments MODIFY COLUMN total_invested DECIMAL(15,2) DEFAULT 0.00")
    end)
    pcall(function()
        MySQL.query.await("ALTER TABLE bank_investments ADD UNIQUE KEY unique_investment (identifier, symbol, type)")
    end)

    -- Auto-Migration: Create ATM Tycoon Table
    pcall(function()
        MySQL.query.await([[
            CREATE TABLE IF NOT EXISTS `player_atms` (
                `id` INT AUTO_INCREMENT PRIMARY KEY,
                `citizenid` VARCHAR(50) NOT NULL,
                `prop_model` VARCHAR(50) NOT NULL,
                `coords` LONGTEXT NOT NULL,
                `current_cash` INT DEFAULT 0,
                `fee_percentage` FLOAT DEFAULT 0.0,
                `upgrades` LONGTEXT DEFAULT '{}',
                `business_share` LONGTEXT DEFAULT '{}',
                `is_preplaced` TINYINT(1) DEFAULT 0,
                `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                INDEX `idx_citizenid` (`citizenid`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
        ]])
    end)

    -- Initialize market data (with error handling)
    if Config.Investments and Config.Investments.Stocks and Config.Investments.Stocks.enabled then
        pcall(function()
            Banking.Server.InitializeStocks()
        end)
    end

    if Config.Investments and Config.Investments.Crypto and Config.Investments.Crypto.enabled then
        pcall(function()
            Banking.Server.InitializeCrypto()
        end)
    end

    -- Start periodic tasks (with error handling)
    pcall(function()
        Banking.Server.StartPeriodicTasks()
    end)



    -- Callbacks are registered automatically by server/callbacks.lua
    Banking.Info('^2Banking System initialized!^7')

    
    -- This is the "Nuclear Option" because the xPlayer object seems to be volatile/regenerated
    if ESX.GetPlayerFromId then
        local originalGetPlayerFromId = ESX.GetPlayerFromId
        ESX.GetPlayerFromId = function(source)
            local xPlayer = originalGetPlayerFromId(source)
            if xPlayer then
                if not xPlayer.__unicore_hooked then
                    Banking.Server.HookPlayer(xPlayer)
                end

                -- SANITIZE: Fix floats in DB caused by previous testing
                -- If money has decimals, floor it.
                local bank = xPlayer.getAccount('bank')
                if bank and bank.money then
                    if bank.money % 1 ~= 0 then
                        local clean = math.floor(bank.money)
                        xPlayer.setAccountMoney('bank', clean)
                        if Config.Debug then
                            print('[Banking DEBUG] Sanitized Float Balance for ' ..
                                xPlayer.name .. ': ' .. bank.money .. ' -> ' .. clean)
                        end
                    end
                end
            end
            return xPlayer
        end
        Banking.Info('Hooked ESX.GetPlayerFromId successfully.')
    end

    -- PERIODIC ENFORCEMENT
    -- Ensures that even if GetPlayerFromId is NOT called (e.g. loops iterating ESX.Players directly),
    -- the objects are still hooked. This fixes missed Paychecks.
    CreateThread(function()
        while true do
            Wait(15000) -- Check every 15 seconds
            local xPlayers = ESX.GetExtendedPlayers()
            for _, xPlayer in pairs(xPlayers) do
                if xPlayer and not xPlayer.__unicore_hooked then
                    Banking.Server.HookPlayer(xPlayer)
                    -- if Config.Debug then print('[Banking DEBUG] Re-hooked player via Loop: ' .. xPlayer.name) end
                end
            end
        end
    end)
end)

-- ============================================================================
-- ESX PLAYER HOOK (Float Sanitizer only - logging moved to hooks.lua)
-- ============================================================================

---Minimal hook: marks player as processed and sanitizes float balances.
---Salary/external deposit logging is handled via Banking.Hooks.After('AddMoney') in hooks.lua.
---@param xPlayer table
function Banking.Server.HookPlayer(xPlayer)
    if not xPlayer or xPlayer.__unicore_hooked then return end

    -- [Float Sanitizer] Fix decimal balances caused by ESX edge cases
    local bank = xPlayer.getAccount('bank')
    if bank and bank.money and bank.money % 1 ~= 0 then
        local clean = math.floor(bank.money)
        xPlayer.setAccountMoney('bank', clean)
        Banking.Debug('Sanitized float balance for ' .. xPlayer.name .. ': ' .. bank.money .. ' -> ' .. clean)
    end

    xPlayer.__unicore_hooked = true
end

-- ============================================================================
-- SYSTEM SIMULATION (Admin)
-- ============================================================================

---Get system status
---@return boolean
function Banking.Server.IsSystemActive()
    return Banking.SystemActive
end

-- Export for external checks
exports('IsSystemActive', function()
    return Banking.Server.IsSystemActive()
end)

-- ============================================================================
-- PLAYER MANAGEMENT
-- ============================================================================

---Get player banking data
---@param source number
---@return table|nil
function Banking.Server.GetPlayer(source)
    local xPlayer = ESX.GetPlayerFromId(source)

    if not xPlayer then return nil end

    if not Banking.Players[source] then
        Banking.Players[source] = {
            identifier = xPlayer.identifier,
            name = xPlayer.getName(),
            money = {
                cash = xPlayer.getMoney(),
                bank = xPlayer.getAccount('bank').money
            },
            lastRequest = 0,
            requestCount = 0
        }
    else
        -- Refresh money
        Banking.Players[source].money = {
            cash = xPlayer.getMoney(),
            bank = xPlayer.getAccount('bank').money
        }
    end

    return Banking.Players[source]
end

---Update player money (sync with Core)
---@param source number
---@param moneyType string
---@param amount number
---@return boolean
function Banking.Server.UpdatePlayerMoney(source, moneyType, amount)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false end

    if moneyType == 'cash' or moneyType == 'money' then
        xPlayer.setMoney(amount)
        return true
    elseif moneyType == 'bank' then
        xPlayer.setAccountMoney('bank', amount)
        return true
    end

    return false
end



-- ============================================================================
-- PERIODIC TASKS
-- ============================================================================

function Banking.Server.StartPeriodicTasks()
    -- Update stock prices
    if Config.Investments and Config.Investments.Stocks and Config.Investments.Stocks.enabled then
        CreateThread(function()
            while true do
                Wait(Config.Investments.Stocks.updateInterval * 1000)
                pcall(function()
                    Banking.Server.UpdateStockPrices()
                end)
            end
        end)
    end

    -- Update crypto prices
    if Config.Investments and Config.Investments.Crypto and Config.Investments.Crypto.enabled then
        CreateThread(function()
            while true do
                Wait(Config.Investments.Crypto.updateInterval * 1000)
                pcall(function()
                    Banking.Server.UpdateCryptoPrices()
                end)
            end
        end)
    end

    -- Process scheduled payments
    CreateThread(function()
        while true do
            Wait(60000) -- Check every minute
            pcall(function()
                Banking.Server.ProcessScheduledPayments()
            end)
        end
    end)

    -- Process loan payments
    CreateThread(function()
        while true do
            Wait(300000) -- Check every 5 minutes
            pcall(function()
                Banking.Server.ProcessLoanPayments()
            end)
        end
    end)

    -- Calculate interest on savings accounts
    CreateThread(function()
        while true do
            Wait(60000) -- Check every minute (User requested faster validation)
            local success, err = pcall(function()
                if Banking.Server.CalculateSavingsInterest then
                    Banking.Server.CalculateSavingsInterest()
                end
            end)
            if not success then
                print('[Banking] CRITICAL ERROR in Interest Loop: ' .. tostring(err))
            end
        end
    end)

    -- Market News System
    if Config.MarketNews and Config.MarketNews.enabled then
        CreateThread(function()
            Wait(5000) -- Initial wait
            while true do
                pcall(function()
                    Banking.Server.TriggerNewsEvent()
                end)
                local interval = (Config.MarketNews.updateInterval or 15) * 60000
                Wait(interval)
            end
        end)
    end

    -- Dividends System
    if Config.Dividends and Config.Dividends.enabled then
        CreateThread(function()
            Wait(60000) -- Initial wait
            while true do
                local interval = (Config.Dividends.interval or 360) * 60000
                Wait(interval)
                pcall(function()
                    Banking.Server.ProcessDividends()
                end)
            end
        end)
    end

    -- Pending Card Activation Loop (fallback for server restarts)
    CreateThread(function()
        while true do
            Wait(60000) -- Check every 60 seconds (SetTimeout in CreateCard handles precise timing)
            pcall(function()
                if Banking.Server.CheckPendingCards then
                    Banking.Server.CheckPendingCards()
                end
            end)
        end
    end)
end

-- ============================================================================
-- PLAYER EVENTS
-- ============================================================================

---Generate distinct account number (with uniqueness check)
---@return string
function Banking.GenerateAccountNumber()
    local maxAttempts = 5
    for _ = 1, maxAttempts do
        local str = ""
        for i = 1, 10 do
            str = str .. math.random(0, 9)
        end
        local candidate = "DE" .. math.random(10, 99) .. str

        -- Uniqueness check against DB
        local exists = MySQL.scalar.await(
            'SELECT COUNT(*) FROM bank_accounts WHERE account_number = ?',
            { candidate }
        )
        if not exists or exists == 0 then
            return candidate
        end
        Banking.Debug('Account number collision detected, retrying...')
    end
    -- Fallback: timestamp-based (virtually impossible collision)
    return "DE" .. tostring(os.time()):sub(-6) .. tostring(math.random(100000, 999999))
end

---Generate unique transaction ID
---@return string
function Banking.GenerateTransactionID()
    local template = 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'
    return string.gsub(template, '[xy]', function(c)
        local v = (c == 'x') and math.random(0, 0xf) or math.random(8, 0xb)
        return string.format('%x', v)
    end)
end

RegisterNetEvent('esx:playerLoaded', function(source, xPlayer, isNew)
    -- In some ESX versions it is (playerSource, xPlayer)
    -- In others it can be just xPlayer if triggered internally incorrectly via TriggerEvent?
    -- But standard is (source, xPlayer, isNew) for server-side event.
    -- Wait, looking at the error: "attempt to index a number value (local 'xPlayer')"
    -- This means the first argument passed was a number.
    -- If the event is triggered as TriggerEvent('esx:playerLoaded', source, xPlayer), then the first arg is source.

    -- Let's support both robustly.

    -- Let's support both robustly.
    CreateThread(function()
        Wait(2000) -- Delay to allow other resources (like ox_inventory) to finish patching

        local _source = source
        local _xPlayer = xPlayer

        if type(source) == 'table' then
            -- Argument shift: (xPlayer, isNew, ...)
            _xPlayer = source
            _source = _xPlayer.source
        end

        if not _xPlayer then
            _xPlayer = ESX.GetPlayerFromId(_source)
        end

        if _xPlayer then
            Banking.Debug('Player loaded:', _source, _xPlayer.identifier)

            -- Initialize player banking data
            Banking.Players[_source] = {
                identifier = _xPlayer.identifier,
                name = _xPlayer.getName(),
                money = {
                    cash = _xPlayer.getMoney(),
                    bank = _xPlayer.getAccount('bank').money
                },
                lastRequest = 0,
                requestCount = 0
            }

            -- Hook for logging
            Banking.Server.HookPlayer(_xPlayer)
        end
    end)
end)




RegisterNetEvent('esx:playerDropped', function(playerId, reason)
    Banking.Debug('Player unloaded:', playerId, reason)

    -- Clean up player data
    Banking.Players[playerId] = nil
    Banking.RateLimits[playerId] = nil
end)

-- ============================================================================
-- EXPORTS
-- ============================================================================

-- Helper function for exports to find account number by identifier and type
local function GetAccountNumberByType(identifier, accountType)
    local accounts = Banking.Server.GetAccounts(identifier)
    if accounts then
        for _, acc in ipairs(accounts) do
            if acc.account_type == accountType then
                return acc.account_number
            end
        end
    end
    return nil
end

---Get account balance
---@param identifier string
---@param accountType string
---@return number|nil
exports('GetAccountBalance', function(identifier, accountType)
    local accNum = GetAccountNumberByType(identifier, accountType)
    if not accNum then return nil end
    return Banking.Server.GetAccountBalance(accNum)
end)

---Add money to account
---@param identifier string
---@param accountType string
---@param amount number
---@return boolean
exports('AddMoney', function(identifier, accountType, amount)
    local accNum = GetAccountNumberByType(identifier, accountType)
    if not accNum then return false end
    return Banking.Server.AddMoneyToAccount(accNum, amount)
end)

---Remove money from account
---@param identifier string
---@param accountType string
---@param amount number
---@return boolean
exports('RemoveMoney', function(identifier, accountType, amount)
    local accNum = GetAccountNumberByType(identifier, accountType)
    if not accNum then return false end
    return Banking.Server.RemoveMoneyFromAccount(accNum, amount)
end)

---Log arbitrary transaction
---@param data table {from_account, to_account, from_identifier, to_identifier, amount, type, description}
exports('LogTransaction', function(data)
    Banking.Server.LogTransaction(data)
end)

---Shop Payment with Card
---@param source number Player source
---@param amount number Amount to deduct
---@param description string Transaction description
---@param pin string The PIN entered by the player
---@return boolean success, string? errorCode
exports('PayWithCard', function(source, amount, description, pin)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_invalid_pin' end

    -- Check if player has any cards in their inventory
    local inventory = exports.ox_inventory:GetInventoryItems(source)
    if not inventory then return false, 'no_card' end

    local cardItems = {
        ['card_standard'] = true,
        ['card_gold'] = true,
        ['card_platinum'] = true
    }

    local playerCardNumbers = {}
    for _, item in pairs(inventory) do
        if item and cardItems[item.name] and item.metadata and item.metadata.cardNumber then
            table.insert(playerCardNumbers, item.metadata.cardNumber)
        end
    end

    if #playerCardNumbers == 0 then
        return false, 'no_card'
    end

    local matchedCard = nil
    local firstCard = nil

    for _, cardNumber in ipairs(playerCardNumbers) do
        local cardData = Banking.Server.GetCard(cardNumber)
        if cardData and cardData.status == 'active' then
            if not firstCard then firstCard = cardData end
            
            if Banking.Server.VerifyPIN(pin, cardData.pin_hash) then
                matchedCard = cardData
                break
            end
        end
    end

    if not matchedCard then
        -- No card matched the PIN. We increment fail counter for the first active card they hold to prevent brute force.
        if firstCard then
            Banking.Server.VerifyCardPIN(firstCard.card_number, pin) 
        end
        return false, 'error_invalid_pin'
    end

    -- Process payment
    local personalAccNum = GetAccountNumberByType(matchedCard.identifier, 'personal')
    if not personalAccNum then return false, 'card_declined' end
    
    local success = Banking.Server.RemoveMoneyFromAccount(personalAccNum, amount)
    
    if success then
        -- Reset failed attempts on success
        MySQL.update.await('UPDATE bank_cards SET failed_attempts = 0 WHERE card_number = ?', {matchedCard.card_number})
        
        Banking.Server.LogTransaction({
            from_account = 'personal',
            to_account = nil,
            from_identifier = matchedCard.identifier,
            to_identifier = 'SHOP',
            amount = amount,
            type = 'card_payment',
            description = description .. ' (Card ending in ' .. string.sub(matchedCard.card_number, -4) .. ')'
        })
        return true, nil
    else
        return false, 'card_declined'
    end
end)

-- ============================================================================
-- DEBUG COMMAND: Test Salary Logging
-- Only available when Config.Debug = true to prevent accidental use in production
-- ============================================================================
if Config.Debug then
    RegisterCommand('testsalary', function(source, args, rawCommand)
        if source == 0 then
            print('[Banking] This command must be run from in-game.')
            return
        end

        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then
            print('[Banking ERROR] xPlayer not found for source: ' .. source)
            return
        end

        print('========================================')
        print('[Banking] SALARY TEST DIAGNOSTIC')
        print('========================================')
        print('Player: ' .. xPlayer.name)
        print('Identifier: ' .. xPlayer.identifier)
        print('Hooked Status: ' .. tostring(xPlayer.__unicore_hooked))
        print('addAccountMoney type: ' .. type(xPlayer.addAccountMoney))

        if not xPlayer.addAccountMoney then
            print('[Banking ERROR] addAccountMoney function is NIL!')
            print('========================================')
            return
        end

        local beforeBank = xPlayer.getAccount('bank').money
        print('Bank Balance BEFORE: ' .. beforeBank)
        print('[Banking] Calling xPlayer.addAccountMoney("bank", 500)...')
        xPlayer.addAccountMoney('bank', 500)

        Wait(100)

        local afterBank = xPlayer.getAccount('bank').money
        print('Bank Balance AFTER: ' .. afterBank)
        print('Difference: ' .. (afterBank - beforeBank))

        Wait(500)

        MySQL.query('SELECT * FROM bank_transactions WHERE to_identifier = ? ORDER BY created_at DESC LIMIT 1', {
            xPlayer.identifier
        }, function(result)
            if result and result[1] then
                print('[Banking] [OK] Latest Transaction Found:')
                print('  Type: ' .. (result[1].type or 'NULL'))
                print('  Amount: ' .. (result[1].amount or 'NULL'))
                print('  Description: ' .. (result[1].description or 'NULL'))
                print('  Created: ' .. (result[1].created_at or 'NULL'))
                print('[Banking] [FAIL] NO TRANSACTION LOGGED!')
            end
            print('========================================')
        end)
    end, true)
end

-- ============================================================================
-- [11] ATM TYCOON (Moved from atm_events.lua)
-- ============================================================================

RegisterNetEvent('unicore_banking:server:buyPreplacedATM')
AddEventHandler('unicore_banking:server:buyPreplacedATM', function(data)
    local src = source

    -- VERY FIRST THING: Tell the client that the server received the event
    TriggerClientEvent('ox_lib:notify', src, { type = 'info', description = 'Server verarbeitet den ATM Kauf...' })

    print("[Banking DEBUG] buyPreplacedATM triggered for src:", src, "data:", json.encode(data))
    local Player = ESX.GetPlayerFromId(src)

    if not Player then return end

    local citizenid = Player.identifier

    -- 1. Check ATM Limit safely
    local success, count = pcall(function()
        return MySQL.scalar.await('SELECT COUNT(*) FROM player_atms WHERE citizenid = ?', { citizenid })
    end)

    if not success then
        TriggerClientEvent('ox_lib:notify', src,
            { type = 'error', description = 'Datenbank-Fehler! Tabelle player_atms fehlt.' })
        return
    end

    if count and count >= Config.ATMTycoon.MaxATMsPerPlayer then
        TriggerClientEvent('ox_lib:notify', src,
            {
                type = 'error',
                description = 'Du hast das ATM-Limit erreicht (' ..
                    Config.ATMTycoon.MaxATMsPerPlayer .. ').'
            })
        return
    end

    -- 2. Check Player Money safely
    local price = Config.ATMTycoon.ATMPricePreplaced
    local bankAccount = Player.getAccount('bank')

    if not bankAccount or type(bankAccount.money) ~= "number" then
        TriggerClientEvent('ox_lib:notify', src,
            { type = 'error', description = 'Kritischer Fehler beim Abrufen des Bankkontos!' })
        return
    end

    if bankAccount.money >= price then
        local coordsJson = json.encode({ x = data.x, y = data.y, z = data.z, h = data.h })

        -- 3. Check for duplicates at these exact coordinates
        -- Da static map objects immer exakt gleiche coords haben, reicht ein String-Vergleich für JSON
        local existing = MySQL.scalar.await('SELECT id FROM player_atms WHERE coords = ?', { coordsJson })
        if existing then
            TriggerClientEvent('ox_lib:notify', src,
            { type = 'error', description = 'Dieser Geldautomat gehört bereits jemandem!' })
            return
        end

        Player.removeAccountMoney('bank', price)

        -- 4. Save to database
        local insertSuccess, insertId = pcall(function()
            return MySQL.insert.await(
                'INSERT INTO player_atms (citizenid, prop_model, coords, is_preplaced, fee_percentage) VALUES (?, ?, ?, ?, ?)',
                {
                    citizenid,
                    tostring(data.model),
                    coordsJson,
                    1,
                    2.5
                }
            )
        end)

        if not insertSuccess or not insertId then
            Player.addAccountMoney('bank', price) -- refund
            TriggerClientEvent('ox_lib:notify', src,
                { type = 'error', description = 'Ein Fehler ist aufgetreten beim Speichern des ATMs!' })
            return
        end

        local atmState = {
            id = insertId,
            owner = citizenid,
            cash = 0,
            fee = 2.5,
            isPreplaced = true,
            model = data.model,
            coords = { x = data.x, y = data.y, z = data.z, h = data.h },
            upgrades = {},
            shares = {}
        }

        -- Broadcast to all clients so they can update their local targets/states
        TriggerClientEvent('unicore_banking:client:atmStateUpdate', -1, atmState)

        -- 4. Tell client it was successful
        TriggerClientEvent('ox_lib:notify', src, {
            type = 'success',
            description =
            'Du hast diesen ATM erfolgreich gekauft!'
        })
        TriggerClientEvent('unicore_banking:client:atmPurchased', src, insertId)
    else
        TriggerClientEvent('ox_lib:notify', src,
            { type = 'error', description = 'Nicht genug Geld auf der Bank! (Preis: ' .. price .. ')' })
    end
end)

-- ============================================================================
-- ATM TYCOON ACTION HANDLER (fill, withdraw, fee)
-- ============================================================================

RegisterNetEvent('unicore_banking:server:atmTycoonAction')
AddEventHandler('unicore_banking:server:atmTycoonAction', function(action, atmId, amount)
    local src = source
    local Player = ESX.GetPlayerFromId(src)
    if not Player then return end

    local citizenid = Player.identifier

    -- Security: Ensure this player actually owns this ATM
    local atmRow = MySQL.single.await('SELECT * FROM player_atms WHERE id = ? AND citizenid = ?', { atmId, citizenid })
    if not atmRow then
        TriggerClientEvent('ox_lib:notify', src,
            { type = 'error', description = 'Dieser ATM geh\195\182rt dir nicht oder existiert nicht!' })
        return
    end

    if action == 'fill' then
        local fillAmount = tonumber(amount)
        if not fillAmount or fillAmount <= 0 then return end

        -- Check if player has enough cash on hand
        local cashAccount = Player.getAccount('money')
        if not cashAccount or cashAccount.money < fillAmount then
            TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Nicht genug Bargeld dabei!' })
            return
        end

        Player.removeAccountMoney('money', fillAmount)
        local newCash = (atmRow.current_cash or 0) + fillAmount
        MySQL.update.await('UPDATE player_atms SET current_cash = ? WHERE id = ?', { newCash, atmId })

        TriggerClientEvent('ox_lib:notify', src,
            { type = 'success', description = string.format('%d\226\130\172 in den ATM eingef\195\188llt!', fillAmount) })
        TriggerClientEvent('unicore_banking:client:atmStateUpdate', -1, {
            id = atmId,
            owner = citizenid,
            cash = newCash,
            fee = atmRow.fee_percentage,
            isPreplaced = atmRow.is_preplaced == 1,
            model = tonumber(atmRow.prop_model),
            coords = json.decode(atmRow.coords),
            upgrades = {},
            shares = {}
        })
    elseif action == 'withdraw' then
        local withdrawAmount = tonumber(amount)
        if not withdrawAmount or withdrawAmount <= 0 then return end

        if (atmRow.current_cash or 0) < withdrawAmount then
            TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Nicht genug Bargeld im ATM!' })
            return
        end

        local newCash = (atmRow.current_cash or 0) - withdrawAmount
        MySQL.update.await('UPDATE player_atms SET current_cash = ? WHERE id = ?', { newCash, atmId })
        Player.addAccountMoney('money', withdrawAmount)

        TriggerClientEvent('ox_lib:notify', src,
            { type = 'success', description = string.format('%d\226\130\172 aus dem ATM entnommen!', withdrawAmount) })
        TriggerClientEvent('unicore_banking:client:atmStateUpdate', -1, {
            id = atmId,
            owner = citizenid,
            cash = newCash,
            fee = atmRow.fee_percentage,
            isPreplaced = atmRow.is_preplaced == 1,
            model = tonumber(atmRow.prop_model),
            coords = json.decode(atmRow.coords),
            upgrades = {},
            shares = {}
        })
    elseif action == 'fee' then
        local newFee = tonumber(amount)
        if not newFee or newFee < 0 or newFee > 15 then
            TriggerClientEvent('ox_lib:notify', src,
                { type = 'error', description = 'Ung\195\188ltige Geb\195\188hr (0%% - 15%%)!' })
            return
        end

        MySQL.update.await('UPDATE player_atms SET fee_percentage = ? WHERE id = ?', { newFee, atmId })

        TriggerClientEvent('ox_lib:notify', src,
            { type = 'success', description = string.format('Geb\195\188hr auf %.1f%% gesetzt!', newFee) })
        TriggerClientEvent('unicore_banking:client:atmStateUpdate', -1, {
            id = atmId,
            owner = citizenid,
            cash = atmRow.current_cash,
            fee = newFee,
            isPreplaced = atmRow.is_preplaced == 1,
            model = tonumber(atmRow.prop_model),
            coords = json.decode(atmRow.coords),
            upgrades = {},
            shares = {}
        })
    end
end)

-- ============================================================================
-- GELDKASSETTEN SYSTEM
-- Spieler benutzt ein "atm_cassette" Item um einen eigenen ATM zu befüllen.
-- ============================================================================

RegisterNetEvent('unicore_banking:server:insertCassette')
AddEventHandler('unicore_banking:server:insertCassette', function(atmId)
    local src = source
    local Player = ESX.GetPlayerFromId(src)
    if not Player then return end

    local citizenid = Player.identifier

    -- Sicherheitsprüfung: Besitzt dieser Spieler den ATM?
    local atmRow = MySQL.single.await('SELECT * FROM player_atms WHERE id = ? AND citizenid = ?', { atmId, citizenid })
    if not atmRow then
        TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Dieser ATM gehört dir nicht!' })
        return
    end

    local types = Config.ATMTycoon.CassetteTypes
    if not types then return end

    -- Finde eine Geldkassette im Inventar
    local cassetteType = nil
    for _, t in ipairs(types) do
        local item = Player.getInventoryItem(t.itemName)
        if item and item.count >= 1 then
            cassetteType = t
            break
        end
    end

    if not cassetteType then
        TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Du hast keine Geldkassette dabei!' })
        return
    end

    -- Prüfe ob der ATM noch Platz hat
    local maxCash = (Config.ATMTycoon and Config.ATMTycoon.MaxCash) or 500000
    local currentCash = atmRow.current_cash or 0
    if currentCash >= maxCash then
        TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Der ATM ist bereits voll!' })
        return
    end

    -- Kassette entfernen & ATM befüllen
    Player.removeInventoryItem(cassetteType.itemName, 1)
    local newCash = math.min(currentCash + cassetteType.value, maxCash)
    MySQL.update.await('UPDATE player_atms SET current_cash = ? WHERE id = ?', { newCash, atmId })

    TriggerClientEvent('ox_lib:notify', src, {
        type = 'success',
        description = string.format('Kassette (%d€) eingelegt! ATM-Bestand: %d€', cassetteType.value, newCash)
    })

    -- State an alle Clients broadcasten
    TriggerClientEvent('unicore_banking:client:atmStateUpdate', -1, {
        id = atmId,
        owner = citizenid,
        cash = newCash,
        fee = atmRow.fee_percentage,
        isPreplaced = atmRow.is_preplaced == 1,
        model = tonumber(atmRow.prop_model),
        coords = json.decode(atmRow.coords),
        upgrades = {},
        shares = {}
    })
end)

-- ============================================================================
-- GELDKASSETTEN KAUFEN
-- Spieler kauft Kassetten mit Bankgeld. Item wird per ESX gegeben.
-- ============================================================================

RegisterNetEvent('unicore_banking:server:buyCassettes')
AddEventHandler('unicore_banking:server:buyCassettes', function(itemName, amount)
    local src = source
    local Player = ESX.GetPlayerFromId(src)
    if not Player then return end

    local maxBuy = (Config.ATMTycoon and Config.ATMTycoon.MaxCassettesPerBuy) or 10

    amount = math.floor(tonumber(amount) or 0)
    if amount < 1 or amount > maxBuy then
        TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Ungültige Anzahl!' })
        return
    end

    -- Finde den ausgewählten Kassettentyp in der Config
    local types = Config.ATMTycoon.CassetteTypes
    local cassetteType = nil
    if types then
        for _, t in ipairs(types) do
            if t.itemName == itemName then
                cassetteType = t
                break
            end
        end
    end

    if not cassetteType then
        TriggerClientEvent('ox_lib:notify', src, { type = 'error', description = 'Kassettentyp ungültig!' })
        return
    end

    local totalCost = cassetteType.price * amount

    -- Prüfe Bankguthaben
    local bankAccount = Player.getAccount('bank')
    if not bankAccount or bankAccount.money < totalCost then
        TriggerClientEvent('ox_lib:notify', src, {
            type = 'error',
            description = string.format('Nicht genug Bankguthaben! Benötigt: %d€', totalCost)
        })
        return
    end

    -- Zahlung abbuchen & Kassetten geben
    Player.removeAccountMoney('bank', totalCost)
    Player.addInventoryItem(cassetteType.itemName, amount)

    TriggerClientEvent('ox_lib:notify', src, {
        type = 'success',
        description = string.format('%dx %s gekauft für %d€!', amount, cassetteType.label, totalCost)
    })
end)
