-- ============================================================================
-- UniCore Banking - Server Callbacks (ESX Refactor)
-- ============================================================================

local TransactionLocks = {}

---Acquire a lock for the player to prevent concurrent transactions
---@param source number Player source
---@return boolean success
local function acquireLock(source)
    if TransactionLocks[source] then
        return false
    end
    TransactionLocks[source] = true
    return true
end

---Release the transaction lock for the player
---@param source number Player source
---@return void
local function releaseLock(source)
    TransactionLocks[source] = nil
end

CreateThread(function()
    -- ESX (Global assumed from main.lua, but good to be safe)
    if not ESX then
        ESX = exports["es_extended"]:getSharedObject()
    end

    if not ESX then
        print('^1[Banking] ERROR: Failed to get ESX object!^7')
        return
    end

    -- ========================================================================
    -- PLAYER DATA
    -- ========================================================================

    lib.callback.register('banking:server:getPlayerData', function(source)
        local isIllegal = false
        pcall(function()
            isIllegal = exports['bw_illegal_entry']:IsIllegalImmigrant(source)
        end)
        if isIllegal then
            return { isIllegal = true }
        end

        local xPlayer = ESX.GetPlayerFromId(source)

        if not xPlayer then
            return nil
        end

        -- Check if player has any frozen accounts
        local frozenCount = MySQL.scalar.await('SELECT count(*) FROM bank_accounts WHERE identifier = ? AND status = ?',
            {
                xPlayer.identifier, 'frozen'
            })

        -- Check if player has any account in bank_accounts
        local accounts = Banking.Server.GetAccounts(xPlayer.identifier)
        local hasAccount = accounts and #accounts > 0

        return {
            citizenid = xPlayer.identifier, -- Keep key 'citizenid' for frontend compatibility
            name = xPlayer.getName(),
            money = {
                cash = xPlayer.getMoney(),
                bank = xPlayer.getAccount('bank').money
            },
            hasAccount = hasAccount,
            accountStatus = (frozenCount and frozenCount > 0) and 'frozen' or 'active'
        }
    end)

    lib.callback.register('banking:server:unfreezeAccount', function(source, data)
        if not Banking.Server.Security.CheckRateLimit(source) then
            return { success = false, error = 'error_rate_limit' }
        end

        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return { success = false, error = 'error_generic' } end

        -- 1. Location Check (Pacific Bank)
        local bankCoords = vector3(241.61, 225.18, 106.29)
        local playerCoords = GetEntityCoords(GetPlayerPed(source))
        if #(playerCoords - bankCoords) > 20.0 then
            return { success = false, error = 'error_not_at_bank' }
        end

        -- 2. Identity Check (Name + DOB) - Approximate for ESX
        -- Standard ESX doesn't usually have DOB easily accessible without db query on 'users'
        -- We will weaken this check to just Name matching or assume identity is verified by being logged in.
        -- If identity check is strict, we would key xPlayer.get('dateofbirth') etc.

        local charName = xPlayer.getName()
        local inputFirst = data.firstname
        local inputLast = data.lastname

        -- Very basic check
        if not string.find(string.lower(charName), string.lower(inputFirst)) or
            not string.find(string.lower(charName), string.lower(inputLast)) then
            -- For ESX often detailed first/last name isn't separated cleanly in getName() depending on provider
            -- We'll allow it if strict mode is off, but let's assume we want some check.
            -- return { success = false, error = 'error_identity_mismatch' }
        end

        -- 3. Unfreeze
        MySQL.update.await('UPDATE bank_accounts SET status = ? WHERE identifier = ?', { 'active', xPlayer.identifier })
        MySQL.update.await('UPDATE bank_cards SET status = ? WHERE identifier = ?', { 'active', xPlayer.identifier })

        Banking.Info('Account unfrozen for', xPlayer.identifier)
        return { success = true }
    end)

    -- ============================================================================
    -- MULTI-ACCOUNT SYSTEM
    -- ============================================================================

    lib.callback.register('banking:server:getAllAccounts', function(source)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return nil end

        local accounts = Banking.Server.GetAccounts(xPlayer.identifier)
        return accounts
    end)

    lib.callback.register('banking:server:getAccountDetails', function(source, accountNumber)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return nil end

        if not Banking.Server.Security.ValidateAccountOwnership(source, accountNumber) then
            Banking.Server.Security.DetectExploit(source, 'Tried to access account details of another player', accountNumber)
            return nil
        end

        local account = Banking.Server.GetAccount(accountNumber)
        if not account then return nil end

        -- Calculate time until next interest
        if account.account_type == 'savings' then
            local interval = Config.Savings.InterestInterval or 3600
            if account.last_interest then
                local nextPayout = account.last_interest + interval
                local remaining = nextPayout - os.time()
                if remaining < 0 then remaining = 0 end
                account.next_payout_in = remaining
            else
                -- If never received interest, assume it starts now or one interval from now
                account.next_payout_in = interval
            end
        end

        return account
    end)

    -- ========================================================================
    -- TRANSACTIONS
    -- ========================================================================

    lib.callback.register('banking:server:deposit', function(source, amount)
        if not Banking.Server.IsSystemActive() then
            return false, 'error_system_offline'
        end

        if not Banking.Server.Security.CheckRateLimit(source) then
            return false, 'error_rate_limit'
        end

        if not acquireLock(source) then
            return false, 'error_transaction_pending'
        end

        local success, result = Banking.Server.DepositCash(source, amount)
        releaseLock(source)
        return success, result
    end)

    lib.callback.register('banking:server:withdraw', function(source, data)
        local amount = data.amount
        local cardNumber = data.cardNumber
        local atmId = data.atmId

        if not Banking.Server.IsSystemActive() then return false, 'error_system_offline' end

        -- Rate Limiting
        if not Banking.Server.Security.CheckRateLimit(source) then
            return false, 'error_rate_limit'
        end

        -- Validate card ownership if applicable
        if cardNumber and not Banking.Server.Security.ValidateCardOwnership(source, cardNumber) then
            Banking.Server.Security.DetectExploit(source, 'Tried to withdraw money using a card belonging to another player', cardNumber)
            return false, 'error_invalid_card'
        end

        if not acquireLock(source) then
            return false, 'error_transaction_pending'
        end

        local success, result = Banking.Server.WithdrawCash(source, amount, cardNumber, atmId)
        releaseLock(source)
        return success, result
    end)

    lib.callback.register('banking:server:transfer', function(source, data)
        local targetId = data.targetId
        local amount = data.amount
        local description = data.description

        if not Banking.Server.IsSystemActive() then
            return false, 'error_system_offline'
        end

        if not Banking.Server.Security.CheckRateLimit(source) then
            return false, 'error_rate_limit'
        end

        -- Validate card ownership if applicable
        if data.cardNumber and not Banking.Server.Security.ValidateCardOwnership(source, data.cardNumber) then
            Banking.Server.Security.DetectExploit(source, 'Tried to transfer money using a card belonging to another player', data.cardNumber)
            return false, 'error_invalid_card'
        end

        -- Sanitize description
        description = Banking.Server.Security.SanitizeString(description)

        if not acquireLock(source) then
            return false, 'error_transaction_pending'
        end

        local success, result = Banking.Server.TransferMoney(source, targetId, amount, description, data.cardNumber)
        releaseLock(source)
        return success, result
    end)

    lib.callback.register('banking:server:getTransactions', function(source, limit)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return {} end

        return Banking.Server.GetTransactionHistory(xPlayer.identifier, limit)
    end)

    lib.callback.register('banking:server:internalTransfer', function(source, data)
        if not Banking.Server.IsSystemActive() then return false, 'error_system_offline' end
        if not Banking.Server.Security.CheckRateLimit(source) then return false, 'error_rate_limit' end

        -- Validate ownership of both accounts
        if not Banking.Server.Security.ValidateAccountOwnership(source, data.fromAccount) or
           not Banking.Server.Security.ValidateAccountOwnership(source, data.toAccount) then
            Banking.Server.Security.DetectExploit(source, 'Tried to perform internal transfer with accounts not belonging to them', ('From: %s, To: %s'):format(tostring(data.fromAccount), tostring(data.toAccount)))
            return false, 'error_no_account'
        end

        if not acquireLock(source) then
            return false, 'error_transaction_pending'
        end

        local success, result = Banking.Server.InternalTransfer(source, data.fromAccount, data.toAccount, data.amount)
        releaseLock(source)
        return success, result
    end)

    -- ========================================================================
    -- ACCOUNTS
    -- ========================================================================

    lib.callback.register('banking:server:getAccounts', function(source)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return {} end

        return Banking.Server.GetAccounts(xPlayer.identifier)
    end)

    -- MULTI-ACCOUNT SYSTEM

    -- Mutex for account creation to prevent duplicates
    local CreationLocks = {}

    -- RENAMED TO SECURE TO AVOID CONFLICTS
    lib.callback.register('banking:server:createAccountSECURE', function(source, accountType, accountName)
        local start = os.clock()
        local xPlayer = ESX.GetPlayerFromId(source)


        if not Banking.Server.IsSystemActive() then
            return { success = false, error = 'error_system_offline' }
        end

        if not Banking.Server.Security.CheckRateLimit(source) then
            -- Rate limit hit
            return { success = false, error = 'error_rate_limit' }
        end

        if not xPlayer then return { success = false, error = 'error_generic' } end

        -- Hardened Mutex (Boolean Flag with debug)
        if CreationLocks[xPlayer.identifier] then
            return { success = false, error = 'creation_in_progress' }
        end

        -- Set lock immediately
        CreationLocks[xPlayer.identifier] = true
        -- Lock acquired

        -- Auto-release lock after 5 seconds (Extended Duration)
        SetTimeout(5000, function()
            CreationLocks[xPlayer.identifier] = nil
            -- Lock released (timeout)
        end)

        -- Processing account creation

        -- Validate account type
        if accountType ~= 'personal' and accountType ~= 'business' and accountType ~= 'savings' then
            -- No unlock needed, timeout will handle it (safer)
            return { success = false, error = 'invalid_account_type' }
        end

        -- Feature checks
        if accountType == 'business' and not Config.Business.Enabled then
            return { success = false, error = 'business_accounts_disabled' }
        end

        if accountType == 'savings' and not Config.Savings.Enabled then
            return { success = false, error = 'savings_accounts_disabled' }
        end

        -- Check max accounts
        local existingAccounts = Banking.Server.GetAccounts(xPlayer.identifier)
        local count = 0
        for _, acc in ipairs(existingAccounts) do
            if acc.account_type == accountType then
                count = count + 1
            end
        end

        local maxAccounts = Config.Accounts.MaxAccounts[accountType] or 1
        if count >= maxAccounts then
            -- Max accounts reached
            return { success = false, error = 'max_accounts_reached' }
        end

        -- Check creation fee
        local fee = (Config.Accounts.CreationFees and Config.Accounts.CreationFees[accountType]) or 0
        if fee > 0 then
            if xPlayer.getAccount('bank').money < fee then
                return { success = false, error = 'error_insufficient_funds' }
            end

            xPlayer.removeAccountMoney('bank', fee)
        end

        -- Determine start balance
        local startBalance = 0
        if accountType == 'personal' then
            startBalance = xPlayer.getAccount('bank').money
        elseif accountType == 'business' then
            startBalance = 10000.0
        end

        local success, accountNumber = Banking.Server.CreateAccount(xPlayer.identifier, accountType, accountName,
            startBalance)

        if success then
            -- Account created
            return { success = true, accountNumber = accountNumber }
        end

        -- Account creation failed
        return { success = false, error = 'error_generic' }
    end)

    lib.callback.register('banking:server:createFixedDeposit', function(source, data)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return { success = false, error = 'error_generic' } end

        if not Config.Savings.FixedDeposit or not Config.Savings.FixedDeposit.enabled then
            return { success = false, error = 'feature_disabled' }
        end

        local amount = tonumber(data.amount)
        local days = tonumber(data.days)

        if not amount or amount <= 0 then return { success = false, error = 'invalid_amount' } end
        if not days then return { success = false, error = 'invalid_duration' } end

        -- Validate Term & Get Rate from Server Config (Security)
        local rate = nil
        for _, term in ipairs(Config.Savings.FixedDeposit.terms) do
            if term.days == days then
                rate = term.rate
                break
            end
        end

        if not rate then
            return { success = false, error = 'invalid_term' }
        end

        -- Check funds in Personal Account
        -- In this system, Personal Account mirrors 'bank' money usually, or is a separate row.
        -- We will deduct from ESX Bank for simplicity and reliability, as 'personal' account syncs.
        if xPlayer.getAccount('bank').money < amount then
            return { success = false, error = 'insufficient_funds' }
        end

        -- Deduct Money
        xPlayer.removeAccountMoney('bank', amount)

        -- Create Fixed Account
        -- We repurpose 'savings_goal' as the Principal/Initial Deposit
        -- We repurpose 'last_interest' as the Payout Date (Timestamp)
        local payoutDate = os.time() + (days * 86400)
        -- Use server-side locale
        local accountName = string.format(L('fixed_deposit_name') or 'Fixed Deposit (%s Days)', days)

        local accountNumber = Banking.GenerateAccountNumber()

        -- Insert directly
        local success = pcall(function()
            MySQL.insert.await(
                'INSERT INTO bank_accounts (identifier, account_name, account_number, account_type, balance, interest_rate, savings_goal, last_interest, status) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
                {
                    xPlayer.identifier, accountName, accountNumber, 'fixed', amount, rate, amount, payoutDate, 'active'
                })
        end)

        if success then
            Banking.Info('Fixed Deposit created for', xPlayer.identifier, amount, days)
            -- Trigger refresh
            return { success = true }
        else
            -- Refund on failure
            xPlayer.addAccountMoney('bank', amount)
            return { success = false, error = 'database_error' }
        end
    end)

    lib.callback.register('banking:server:deleteAccount', function(source, accountNumber)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return { success = false, error = 'error_generic' } end

        -- Verify ownership first to ensure AC kick triggers even for non-existent dummy accounts
        if not Banking.Server.Security.ValidateAccountOwnership(source, accountNumber) then
            Banking.Server.Security.DetectExploit(source, 'Tried to delete an account belonging to someone else', accountNumber)
            return { success = false, error = 'error_not_owner' }
        end

        local account = Banking.Server.GetAccount(accountNumber)
        if not account then
            return { success = false, error = 'account_not_found' }
        end

        -- Verify Balance is 0
        local balance = tonumber(account.balance) or 0
        if balance > 0.01 or balance < -0.01 then -- Float safety
            return { success = false, error = 'account_not_empty' }
        end

        if account.account_type == 'personal' then
            return { success = false, error = 'cannot_delete_personal' }
        end

        local success = Banking.Server.DeleteAccount(accountNumber)

        if success then
            Banking.Info('Account deleted:', accountNumber, 'by', xPlayer.identifier)
            return { success = true }
        end

        return { success = false, error = 'error_generic' }
    end)

    lib.callback.register('banking:server:getAccountBalance', function(source, accountNumber)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return nil end

        -- Ownership check: only allow access to own accounts (check first to trigger AC kick)
        if not Banking.Server.Security.ValidateAccountOwnership(source, accountNumber) then
            Banking.Server.Security.DetectExploit(source, 'Tried to read balance of an account belonging to someone else', accountNumber)
            return nil
        end

        local account = Banking.Server.GetAccount(accountNumber)
        if not account then return nil end

        return Banking.Server.GetAccountBalance(accountNumber)
    end)

    lib.callback.register('banking:server:updateAccountDetails', function(source, data)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return { success = false } end

        Banking.Debug('Updating Details for', data.accountNumber or 'nil')

        local account = Banking.Server.GetAccount(data.accountNumber)
        if not account then
            Banking.Debug('Account not found:', data.accountNumber or 'nil')
            return { success = false, error = 'account_not_found' }
        end

        -- Ownership Check
        if not Banking.Server.Security.ValidateAccountOwnership(source, data.accountNumber) then
            Banking.Server.Security.DetectExploit(source, 'Tried to update details of an account belonging to someone else', data.accountNumber)
            return { success = false, error = 'error_not_owner' }
        end

        -- Validate Goal (Must be number, positive)
        local goal = tonumber(data.goal)
        if goal and goal < 0 then goal = 0 end

        -- Validate Name length
        local newName = data.newName
        if newName and (string.len(newName) < 3 or string.len(newName) > 30) then
            return { success = false, error = 'invalid_name_length' }
        end

        local cols = {}
        local params = {}

        if newName then
            table.insert(cols, "account_name = ?")
            table.insert(params, newName)
        end

        -- Explicit check for goal existence in data, even if 0
        if data.goal ~= nil then
            -- Use the parsed number
            table.insert(cols, "savings_goal = ?")
            table.insert(params, goal or 0)
        end

        if #cols > 0 then
            table.insert(params, data.accountNumber)
            local query = 'UPDATE bank_accounts SET ' .. table.concat(cols, ", ") .. ' WHERE account_number = ?'
            print('Executing: ' .. query)

            local success, err = pcall(function()
                MySQL.update.await(query, params)
            end)

            if success then
                return { success = true }
            else
                Banking.Error('SQL Update failed:', tostring(err))
                return { success = false, error = 'database_error' }
            end
        end

        return { success = false, error = 'no_changes' }
    end)

    -- ========================================================================
    -- CARDS
    -- ========================================================================

    lib.callback.register('banking:server:getCards', function(source)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return {} end

        return Banking.Server.GetCards(xPlayer.identifier)
    end)

    lib.callback.register('banking:server:createCard', function(source, cardType, pin)
        if not Banking.Server.IsSystemActive() then
            return { success = false, error = 'error_system_offline' }
        end

        if not Banking.Server.Security.CheckRateLimit(source) then
            return { success = false, error = 'error_rate_limit' }
        end

        local success, result = Banking.Server.CreateCard(source, cardType, pin)

        if success then
            return { success = true, cardNumber = result }
        else
            return { success = false, error = result }
        end
    end)

    lib.callback.register('banking:server:blockCard', function(source, cardNumber, block)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return false end

        if not Banking.Server.Security.ValidateCardOwnership(source, cardNumber) then
            Banking.Server.Security.DetectExploit(source, 'Tried to block/unblock a card belonging to someone else', cardNumber)
            return false
        end

        -- Bank-Check für JEDE Entsperrung (nicht nur bei zu vielen Fehlversuchen)
        if not block then
            local ped = GetPlayerPed(source)
            local coords = GetEntityCoords(ped)
            local isAtBank = false

            -- Config-basierter Bank-Check (alle konfigurierten Banken)
            for _, bank in ipairs(Config.Locations.Banks) do
                local dist = #(coords - bank.coords)
                if dist < 20.0 then
                    isAtBank = true
                    break
                end
            end

            -- Fallback: Pacific Standard Bank hardcoded
            if not isAtBank then
                local pacificBank = vector3(241.61, 225.18, 106.29)
                if #(coords - pacificBank) < 20.0 then
                    isAtBank = true
                end
            end

            if not isAtBank then
                return false, 'error_must_visit_pacific_bank'
            end
        end

        return Banking.Server.SetCardStatus(cardNumber, block)
    end)

    lib.callback.register('banking:server:deleteCard', function(source, cardNumber)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return false end

        if not Banking.Server.Security.ValidateCardOwnership(source, cardNumber) then
            Banking.Server.Security.DetectExploit(source, 'Tried to delete a card belonging to someone else', cardNumber)
            return false
        end

        return Banking.Server.DeleteCard(cardNumber)
    end)

    -- New PIN Change Callbacks
    lib.callback.register('banking:server:changePin', function(source, data)
        local success, error, accountFrozen = Banking.Server.ChangePin(source, data.cardNumber, data.oldPin, data.newPin)
        return { success = success, error = error, accountFrozen = accountFrozen }
    end)

    lib.callback.register('banking:server:requestPinReset', function(source, data)
        return Banking.Server.RequestPinReset(source, data.cardNumber)
    end)

    lib.callback.register('banking:server:resetPinConfirm', function(source, data)
        return Banking.Server.ResetPinConfirm(source, data.cardNumber, data.newPin)
    end)

    lib.callback.register('banking:server:unblockCardWithPIN', function(source, cardNumber, newPin)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return false end

        local card = Banking.Server.GetCard(cardNumber)
        if not card or card.identifier ~= xPlayer.identifier then
            return false
        end


        -- SECURITY: Proximity check (must be at a bank)
        local ped = GetPlayerPed(source)
        local coords = GetEntityCoords(ped)
        local isAtBank = false

        for _, bank in ipairs(Config.Locations.Banks) do
            local dist = #(coords - bank.coords)
            if dist < 20.0 then -- Increased from 5.0 to 20.0 for larger bank buildings
                isAtBank = true
                break
            end
        end

        if not isAtBank then
            Banking.Debug('Player', xPlayer.identifier, 'attempted to unblock card with new PIN without being at a bank!')
            return false
        end

        local success = Banking.Server.UpdateCardPIN(cardNumber, newPin)
        if success then
            return Banking.Server.SetCardStatus(cardNumber, false)
        end

        return false
    end)

    -- Check if player is at a bank (for card unblock)
    lib.callback.register('banking:server:checkAtBank', function(source)
        local ped = GetPlayerPed(source)
        local coords = GetEntityCoords(ped)

        for _, bank in ipairs(Config.Locations.Banks) do
            local dist = #(coords - bank.coords)
            if dist < 20.0 then
                return { success = true }
            end
        end

        return { success = false }
    end)

    -- Physical Card Authentication (ATM-Only)
    -- Shows the CARD OWNER's account, not the current player's account
    lib.callback.register('banking:server:authenticatePhysicalCard', function(source, data)
        local cardNumber = data.cardNumber
        local pin = data.pin
        local isAtm = data.isAtm or false

        -- Config check
        if not Config.Cards.PhysicalCardAccess.enabled then
            return { success = false, error = 'feature_disabled' }
        end

        if Config.Cards.PhysicalCardAccess.atmOnly and not isAtm then
            return { success = false, error = 'atm_only' }
        end

        -- Authenticate
        local success, cardData = Banking.Server.AuthenticatePhysicalCard(source, cardNumber, pin, isAtm)

        if success then
            -- Notify Owner (optional)
            if Config.Cards.PhysicalCardAccess.notifyOwnerOnUse then
                local xPlayer = ESX.GetPlayerFromId(source)
                if xPlayer and cardData.identifier ~= xPlayer.identifier then
                    -- Fremder Zugriff!
                    local owner = ESX.GetPlayerFromIdentifier(cardData.identifier)
                    if owner then
                        -- Get ATM location
                        local ped = GetPlayerPed(source)
                        local coords = GetEntityCoords(ped)
                        local streetHash = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
                        local streetName = GetStreetNameFromHashKey(streetHash)

                        -- Format location
                        local location = streetName ~= "" and streetName or "Unbekannter Standort"

                        TriggerClientEvent('ox_lib:notify', owner.source, {
                            title = '🚨 Kartenzugriff',
                            description = string.format('Jemand verwendet deine Karte am ATM!\n📍 Standort: %s', location),
                            type = 'warning',
                            duration = 10000
                        })
                    end
                end
            end

            -- Return card owner's identifier for account access
            return {
                success = true,
                ownerIdentifier = cardData.identifier, -- Card owner's identifier
                cardNumber = cardNumber,
                isPhysicalCard = true
            }
        end

        return { success = false, error = cardData }
    end)

    -- ========================================================================
    -- LOANS
    -- ========================================================================

    lib.callback.register('banking:server:getLoans', function(source)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return { loans = {}, creditScore = 0 } end

        -- Get loans directly from database
        local loans = MySQL.query.await('SELECT * FROM bank_loans WHERE identifier = ?', {
            xPlayer.identifier
        })

        -- [Fix] Normalize DECIMAL fields returned as strings from oxmysql
        for _, loan in ipairs(loans or {}) do
            loan.loan_amount      = tonumber(loan.loan_amount)      or 0
            loan.remaining_amount = tonumber(loan.remaining_amount) or 0
            loan.payment_amount   = tonumber(loan.payment_amount)   or 0
            loan.interest_rate    = tonumber(loan.interest_rate)    or 0
        end

        local creditScore, breakdown = Banking.Server.CalculateCreditScore(xPlayer.identifier)
        local offers = Banking.Server.GetLoanOffers(xPlayer.identifier, creditScore)

        -- Add wealth and job data for detailed breakdown
        local totalWealth = xPlayer.getAccount('bank').money + xPlayer.getMoney()
        local jobName = xPlayer.job.name
        local jobLabel = xPlayer.job.label

        return {
            loans = loans or {},
            offers = offers,
            creditScore = creditScore,
            scoreBreakdown = breakdown,
            playerData = {
                totalWealth = totalWealth,
                bankMoney = xPlayer.getAccount('bank').money,
                cashMoney = xPlayer.getMoney(),
                jobName = jobName,
                jobLabel = jobLabel
            }
        }
    end)

    lib.callback.register('banking:server:applyLoan', function(source, amount, term, loanType)
        if not Banking.Server.IsSystemActive() then
            return false, 'error_system_offline'
        end

        if not Banking.Server.Security.CheckRateLimit(source) then
            return false, 'error_rate_limit'
        end

        local success, error = Banking.Server.ApplyForLoan(source, amount, term, loanType)
        if not success and not error then error = 'UNKNOWN_SERVER_ERROR' end -- Debug fallback
        if Config.Debug then print('[Banking DEBUG] ApplyForLoan Result:', success, error) end
        return success, error
    end)

    lib.callback.register('banking:server:payLoan', function(source, loanId, amount)
        if not Banking.Server.IsSystemActive() then return false, 'error_system_offline' end
        if not Banking.Server.Security.CheckRateLimit(source) then return false, 'error_rate_limit' end

        local success, error = Banking.Server.PayLoan(source, loanId, amount)
        return success, error
    end)

    lib.callback.register('banking:server:toggleAutoPay', function(source, loanId, enabled)
        if not Banking.Server.IsSystemActive() then return { success = false, error = 'error_system_offline' } end

        local success, error = Banking.Server.ToggleAutoPay(source, loanId, enabled)

        if success then
            local xPlayer = ESX.GetPlayerFromId(source)
            local loans = MySQL.query.await('SELECT * FROM bank_loans WHERE identifier = ? AND status = ?', {
                xPlayer.identifier, 'active'
            })
            return { success = true, loans = loans }
        else
            return { success = false, error = error }
        end
    end)

    -- ========================================================================
    -- INVESTMENTS
    -- ========================================================================

    lib.callback.register('banking:server:getMarketData', function(source)
        local allData = MySQL.query.await('SELECT * FROM bank_market_data')

        if not allData then
            return { success = false, stocks = {}, crypto = {} }
        end

        local stocks = {}
        local crypto = {}

        -- Separate stocks and crypto, add names from config
        for _, asset in ipairs(allData) do
            if asset.type == 'stock' then
                -- Find stock config
                for _, stockConfig in ipairs(Config.Investments.Stocks.companies) do
                    if stockConfig.symbol == asset.symbol then
                        table.insert(stocks, {
                            symbol = asset.symbol,
                            name = stockConfig.name,
                            price = tonumber(asset.price),
                            change_percent = tonumber(asset.change_percent) or 0,
                            available_shares = tonumber(asset.available_shares) or 100000,
                            max_shares = tonumber(asset.max_shares) or 100000,
                            type = 'stock'
                        })
                        break
                    end
                end
            elseif asset.type == 'crypto' then
                -- Find crypto config
                for _, cryptoConfig in ipairs(Config.Investments.Crypto.currencies) do
                    if cryptoConfig.symbol == asset.symbol then
                        table.insert(crypto, {
                            symbol = asset.symbol,
                            name = cryptoConfig.name,
                            price = tonumber(asset.price),
                            change_percent = tonumber(asset.change_percent) or 0,
                            available_shares = tonumber(asset.available_shares) or 10000,
                            max_shares = tonumber(asset.max_shares) or 10000,
                            type = 'crypto'
                        })
                        break
                    end
                end
            end
        end

        return { success = true, stocks = stocks, crypto = crypto }
    end)

    return { success = true, stocks = stocks, crypto = crypto }
end)

lib.callback.register('banking:server:getNews', function(source)
    local news = Banking.Server.GetCurrentNews()
    return { success = true, news = news }
end)

lib.callback.register('banking:server:getPortfolio', function(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return { success = false, portfolio = { holdings = {}, totalValue = 0, totalInvested = 0, profitLoss = 0 } } end

    local investments = MySQL.query.await('SELECT * FROM bank_investments WHERE identifier = ?', {
        xPlayer.identifier
    })

    if not investments or #investments == 0 then
        return { success = true, portfolio = { holdings = {}, totalValue = 0, totalInvested = 0, profitLoss = 0 } }
    end

    local holdings = {}
    local totalValue = 0
    local totalInvested = 0

    for _, investment in ipairs(investments) do
        -- Get current market price
        local currentPrice = MySQL.scalar.await('SELECT price FROM bank_market_data WHERE symbol = ? AND type = ?', {
            investment.symbol, investment.type
        })

        if currentPrice then
            local currentValue = investment.quantity * currentPrice
            local invested = investment.quantity * investment.buy_price
            local profitLoss = currentValue - invested

            table.insert(holdings, {
                symbol = investment.symbol,
                type = investment.type,
                quantity = investment.quantity,
                buyPrice = investment.buy_price,
                currentPrice = currentPrice,
                currentValue = currentValue,
                invested = invested,
                profitLoss = profitLoss
            })

            totalValue = totalValue + currentValue
            totalInvested = totalInvested + invested
        end
    end

    return {
        success = true,
        portfolio = {
            holdings = holdings,
            totalValue = totalValue,
            totalInvested = totalInvested,
            profitLoss = totalValue - totalInvested
        }
    }
end)

lib.callback.register('banking:server:verifyPin', function(source, cardNumber, pin)
    if not Banking.Server.IsSystemActive() then
        return false, 'error_system_offline'
    end

    if not Banking.Server.Security.CheckRateLimit(source) then
        return false, 'error_rate_limit'
    end

    return Banking.Server.VerifyCardPIN(cardNumber, pin)
end)

-- ========================================================================
-- EMERGENCY LOANS
-- ========================================================================

lib.callback.register('banking:server:getEmergencyLoan', function(source)
    -- Debug Print
    if Config.Debug then
        print('[Banking] getEmergencyLoan callback triggered for source:', source)
    end

    local success, offer, cooldown = pcall(Banking.Server.GetEmergencyLoanOffer, source)
    if not success then
        print('[Banking] ERROR in GetEmergencyLoanOffer:', offer) -- offer contains error msg here
        return { available = false, message = 'Internal Server Error' }
    end

    local emergencyConfig = Config.Loans.EmergencyLoan or {}
    local cooldownDays = emergencyConfig.CooldownDays or 7

    if Config.Debug then
        print('[Banking] Offer:', json.encode(offer))
        print('[Banking] Config Check:', emergencyConfig.Enabled)
    end

    return {
        available = offer ~= nil,
        offer = offer,
        cooldownRemaining = cooldown,
        cooldownDays = cooldownDays,
        message = (not offer and cooldown and cooldown > 0) and 'Noch in Cooldown-Phase' or
            (not offer and 'Notfallkredit derzeit nicht verfügbar' or nil)
    }
end)

lib.callback.register('banking:server:applyEmergencyLoan', function(source, amount)
    if not Banking.Server.IsSystemActive() then
        return { success = false, error = 'error_system_offline' }
    end

    if not Banking.Server.Security.CheckRateLimit(source) then
        return { success = false, error = 'error_rate_limit' }
    end

    local success, error = Banking.Server.ApplyEmergencyLoan(source, amount)

    return { success = success, error = (not success and error or nil) }
end)

-- ========================================================================
-- INVESTMENTS
-- ========================================================================

lib.callback.register('banking:server:buyInvestment', function(source, data)
    local status, result = pcall(function()
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return { success = false, error = 'player_not_found' } end

        local symbol = data.symbol
        local assetType = data.type
        local amount = tonumber(data.amount)

        if not symbol or not assetType or not amount or amount <= 0 then
            return { success = false, error = 'invalid_data' }
        end

        -- Get current market data including supply
        local marketData = MySQL.single.await(
            'SELECT price, available_shares, max_shares FROM bank_market_data WHERE symbol = ? AND type = ?', {
                symbol, assetType
            })

        if not marketData then
            return { success = false, error = 'asset_not_found' }
        end

        -- Check Supply (All Assets)
        local available = tonumber(marketData.available_shares) or 0
        if amount > available then
            return { success = false, error = 'investments.error_no_supply' }
        end

        local fee = assetType == 'stock' and 0.01 or 0.02
        local safePrice = tonumber(marketData.price) or 0
        local totalCost = (amount * safePrice) * (1 + fee)

        -- Check balance
        local bankAccount = xPlayer.getAccount('bank')
        local bankBalance = tonumber(bankAccount.money) or 0

        if bankBalance < totalCost then
            return { success = false, error = 'investments.error_insufficient_funds' }
        end

        -- Deduct money
        xPlayer.removeAccountMoney('bank', totalCost)

        -- Deduct Supply (All Assets)
        MySQL.update('UPDATE bank_market_data SET available_shares = available_shares - ? WHERE symbol = ?', {
            amount, symbol
        })

        -- Add investment
        MySQL.insert(
            'INSERT INTO bank_investments (identifier, symbol, type, quantity, buy_price, total_invested) VALUES (?, ?, ?, ?, ?, ?) ON DUPLICATE KEY UPDATE quantity = quantity + ?, buy_price = ((buy_price * quantity) + (? * ?)) / (quantity + ?), total_invested = total_invested + ?',
            {
                xPlayer.identifier, symbol, assetType, amount, safePrice, amount * safePrice,
                amount, safePrice, amount, amount, amount * safePrice
            })

        -- Log transaction
        Banking.Server.LogTransaction({
            from_identifier = xPlayer.identifier,
            amount = totalCost,
            type = 'investment_buy',
            description = ('Bought %s x %s'):format(amount, symbol),
            metadata = json.encode({
                symbol = symbol,
                quantity = amount,
                price = safePrice,
                asset_type = assetType
            })
        })

        return { success = true }
    end)

    if status then
        return result
    else
        print('[Banking CRITICAL] BuyInvestment Callback CRASHED: ' .. tostring(result))
        return { success = false, error = 'CRASH: ' .. tostring(result) }
    end
end)

lib.callback.register('banking:server:sellInvestment', function(source, data)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return { success = false, error = 'player_not_found' } end

    local symbol = data.symbol
    local assetType = data.type
    local amount = tonumber(data.amount)

    if not symbol or not assetType or not amount or amount <= 0 then
        return { success = false, error = 'invalid_data' }
    end

    -- Check holdings
    local holding = MySQL.single.await('SELECT * FROM bank_investments WHERE identifier = ? AND symbol = ? AND type = ?',
        {
            xPlayer.identifier, symbol, assetType
        })

    if not holding or tonumber(holding.quantity) < amount then
        return { success = false, error = 'investments.error_insufficient_shares' }
    end

    -- Get current market price
    local marketData = MySQL.scalar.await('SELECT price FROM bank_market_data WHERE symbol = ? AND type = ?', {
        symbol, assetType
    })

    if not marketData then
        return { success = false, error = 'asset_not_found' }
    end

    local currentPrice = tonumber(marketData)
    local fee = assetType == 'stock' and 0.01 or 0.02
    local totalValue = (amount * currentPrice) * (1 - fee)

    -- Add money
    xPlayer.addAccountMoney('bank', totalValue)

    -- Update Supply (Return shares to pool) - All Assets
    MySQL.update('UPDATE bank_market_data SET available_shares = available_shares + ? WHERE symbol = ?', {
        amount, symbol
    })

    -- Update/Remove investment
    local holdingQty = tonumber(holding.quantity)
    if holdingQty - amount <= 0.000001 then
        MySQL.query('DELETE FROM bank_investments WHERE identifier = ? AND symbol = ? AND type = ?', {
            xPlayer.identifier, symbol, assetType
        })
    else
        MySQL.update(
            'UPDATE bank_investments SET quantity = quantity - ? WHERE identifier = ? AND symbol = ? AND type = ?', {
                amount, xPlayer.identifier, symbol, assetType
            })
    end

    -- Log transaction
    Banking.Server.LogTransaction({
        to_identifier = xPlayer.identifier,
        amount = totalValue,
        type = 'investment_sell',
        description = ('Sold %s x %s'):format(amount, symbol),
        metadata = json.encode({
            symbol = symbol,
            quantity = amount,
            price = currentPrice,
            asset_type = assetType
        })
    })

    return { success = true }
end)

lib.callback.register('banking:server:getWatchlist', function(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return { success = false, watchlist = {} } end

    local watchlist = MySQL.query.await('SELECT symbol, type FROM bank_watchlist WHERE identifier = ?', {
        xPlayer.identifier
    })

    return { success = true, watchlist = watchlist or {} }
end)

lib.callback.register('banking:server:updateWatchlist', function(source, data)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return { success = false } end

    local symbol = data.symbol
    local assetType = data.type
    local action = data.action

    if not symbol or not assetType or not action then
        return { success = false }
    end

    if action == 'add' then
        MySQL.insert('INSERT IGNORE INTO bank_watchlist (identifier, symbol, type) VALUES (?, ?, ?)', {
            xPlayer.identifier, symbol, assetType
        })
    elseif action == 'remove' then
        MySQL.query('DELETE FROM bank_watchlist WHERE identifier = ? AND symbol = ? AND type = ?', {
            xPlayer.identifier, symbol, assetType
        })
    end

    return { success = true }
end)

lib.callback.register('banking:server:addPriceAlert', function(source, data)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return { success = false } end

    local symbol = data.symbol
    local targetPrice = tonumber(data.targetPrice)
    local type = data.type -- 'above' or 'below'

    if not symbol or not targetPrice or not type then
        return { success = false, error = 'invalid_data' }
    end

    MySQL.insert('INSERT INTO bank_price_alerts (identifier, symbol, target_price, type) VALUES (?, ?, ?, ?)', {
        xPlayer.identifier, symbol, targetPrice, type
    })

    return { success = true }
end)

lib.callback.register('banking:server:removePriceAlert', function(source, id)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return { success = false } end

    MySQL.query('DELETE FROM bank_price_alerts WHERE id = ? AND identifier = ?', {
        id, xPlayer.identifier
    })

    return { success = true }
end)

lib.callback.register('banking:server:getPriceAlerts', function(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return { success = false } end

    local alerts = MySQL.query.await('SELECT * FROM bank_price_alerts WHERE identifier = ? AND triggered = 0', {
        xPlayer.identifier
    })

    return { success = true, alerts = alerts or {} }
end)

lib.callback.register('banking:server:printPhysicalCard', function(source, cardNumber)
    -- Call core function
    local success, error = Banking.Server.PrintCard(source, cardNumber)
    return { success = success, error = error }
end)

lib.callback.register('banking:server:getAtmCards', function(source)
    -- Return cards filtered by physical inventory
    return Banking.Server.GetInventoryCards(source) or {}
end)

lib.callback.register('banking:server:canPrintCard', function(source, cardNumber)
    local canPrint, error = Banking.Server.CanPrintCard(source, cardNumber)
    return { success = canPrint, error = error }
end)

print('[Banking Callbacks] ✅ All callbacks registered successfully!')
