-- ============================================================================
-- UniCore Banking - Account Management
-- ============================================================================

Banking.Server = Banking.Server or {}

-- ============================================================================
-- ACCOUNT CREATION
-- ============================================================================

---Create new bank account
---@param identifier string
---@param accountType string 'personal', 'business', 'savings'
---@param accountName string
---@return boolean success
---@return string|nil accountNumber
function Banking.Server.CreateAccount(identifier, accountType, accountName)
    -- Validate account type
    if not accountType or (accountType ~= 'personal' and accountType ~= 'business' and accountType ~= 'savings') then
        return false, nil
    end

    -- Check max accounts
    local count = MySQL.scalar.await('SELECT COUNT(*) FROM bank_accounts WHERE identifier = ? AND account_type = ?', {
        identifier, accountType
    })

    local maxAccounts = Config.Accounts.MaxAccounts[accountType] or 1
    if count >= maxAccounts then
        Banking.Warn('Max accounts reached for', identifier, accountType)
        return false, nil
    end

    -- Generate unique account number
    local accountNumber = Banking.GenerateAccountNumber()

    -- Set interest rate based on account type
    local interestRate = 0.0
    if accountType == 'savings' and Config.Savings.Enabled then
        interestRate = Config.Savings.InterestRate
    end

    -- Create account
    local success = MySQL.insert.await([[
        INSERT INTO bank_accounts (identifier, account_number, account_type, account_name, balance, interest_rate, last_interest)
        VALUES (?, ?, ?, ?, 0.00, ?, ?)
    ]], {
        identifier,
        accountNumber,
        accountType,
        accountName,
        interestRate,
        os.time()
    })

    if success then
        return true, accountNumber
    end

    return false, nil
end

---Delete account
---@param accountNumber string
---@return boolean success
function Banking.Server.DeleteAccount(accountNumber)
    local success = MySQL.update.await('DELETE FROM bank_accounts WHERE account_number = ?', {
        accountNumber
    })

    return success > 0
end

-- ============================================================================
-- ACCOUNT QUERIES
-- ============================================================================

---Get all accounts for a citizen
---@param identifier string
---@return table
function Banking.Server.GetAccounts(identifier)
    local accounts = MySQL.query.await('SELECT * FROM bank_accounts WHERE identifier = ? AND status = ?', {
        identifier, 'active'
    })

    if accounts then
        -- R12: Cache xPlayer lookup once (avoid N calls for multiple accounts)
        local xPlayer = ESX.GetPlayerFromIdentifier(identifier)
        for i = 1, #accounts do
            if accounts[i].account_type == 'personal' then
                if xPlayer then
                    accounts[i].balance = xPlayer.getAccount('bank').money
                else
                    accounts[i].balance = tonumber(accounts[i].balance) or 0
                end
            else
                accounts[i].balance = tonumber(accounts[i].balance) or 0
            end
        end
    end

    return accounts or {}
end

---Get specific account
---@param accountNumber string
---@return table|nil
function Banking.Server.GetAccount(accountNumber)
    local account = MySQL.single.await('SELECT * FROM bank_accounts WHERE account_number = ?', {
        accountNumber
    })

    if account then
        if account.account_type == 'personal' then
            -- Try to find player online to get real-time ESX balance
            local xPlayer = ESX.GetPlayerFromIdentifier(account.identifier)
            if xPlayer then
                account.balance = xPlayer.getAccount('bank').money
            else
                account.balance = tonumber(account.balance) or 0
            end
        else
            account.balance = tonumber(account.balance) or 0
        end
    end

    return account
end

---Get account balance
---@param accountNumber string
---@return number|nil
function Banking.Server.GetAccountBalance(accountNumber)
    local account = Banking.Server.GetAccount(accountNumber)
    if not account then return nil end

    return account.balance
end

-- ============================================================================
-- ACCOUNT OPERATIONS
-- ============================================================================

---Update account balance
---@param accountNumber string
---@param newBalance number
---@return boolean
function Banking.Server.UpdateAccountBalance(accountNumber, newBalance)
    local success = MySQL.update.await('UPDATE bank_accounts SET balance = ? WHERE account_number = ?', {
        newBalance, accountNumber
    })

    return success > 0
end

---Add money to account
---@param accountNumber string
---@param amount number
---@param caller? string Which resource triggered this (optional)
---@return boolean
function Banking.Server.AddMoneyToAccount(accountNumber, amount, caller)
    if amount <= 0 then return false end

    local account = Banking.Server.GetAccount(accountNumber)
    if not account then return false end

    if account.status ~= 'active' then return false end

    -- R5: Optional MaxBalance cap
    local maxBalance = Config.Accounts.MaxBalance and Config.Accounts.MaxBalance[account.account_type]
    if maxBalance and maxBalance > 0 then
        local currentBalance = tonumber(account.balance) or 0
        if (currentBalance + amount) > maxBalance then
            Banking.Warn('MaxBalance cap reached for account:', accountNumber, '| Type:', account.account_type)
            amount = maxBalance - currentBalance
            if amount <= 0 then return false end
        end
    end

    local ok, result = Banking.Hooks.Run('AddMoney', {
        accountNumber = accountNumber,
        amount        = amount,
        identifier    = account.identifier,
        caller        = caller or GetInvokingResource() or 'unicore_banking'
    }, function()
        -- COMPATIBILITY: If personal account, use ESX (R1: always sync ESX + DB)
        if account.account_type == 'personal' then
            local xPlayer = ESX.GetPlayerFromIdentifier(account.identifier)
            if xPlayer then
                xPlayer.addAccountMoney('bank', amount)
                MySQL.update('UPDATE bank_accounts SET balance = ? WHERE account_number = ?', {
                    xPlayer.getAccount('bank').money, accountNumber
                })
                return true
            else
                local newBalance = (tonumber(account.balance) or 0) + amount
                return Banking.Server.UpdateAccountBalance(accountNumber, newBalance)
            end
        end

        local newBalance = (tonumber(account.balance) or 0) + amount
        return Banking.Server.UpdateAccountBalance(accountNumber, newBalance)
    end)

    if not ok then return false end
    return result == true
end

---Remove money from account
---@param accountNumber string
---@param amount number
---@param caller? string Which resource triggered this (optional)
---@return boolean
function Banking.Server.RemoveMoneyFromAccount(accountNumber, amount, caller)
    if amount <= 0 then return false end

    local account = Banking.Server.GetAccount(accountNumber)
    if not account then return false end

    if account.status ~= 'active' then return false end

    local ok, result = Banking.Hooks.Run('RemoveMoney', {
        accountNumber = accountNumber,
        amount        = amount,
        identifier    = account.identifier,
        caller        = caller or GetInvokingResource() or 'unicore_banking'
    }, function()
        -- COMPATIBILITY: If personal account, use ESX
        if account.account_type == 'personal' then
            local xPlayer = ESX.GetPlayerFromIdentifier(account.identifier)
            if xPlayer then
                if xPlayer.getAccount('bank').money >= amount then
                    xPlayer.removeAccountMoney('bank', amount)
                    MySQL.update('UPDATE bank_accounts SET balance = ? WHERE account_number = ?', {
                        xPlayer.getAccount('bank').money, accountNumber
                    })
                    return true
                else
                    return false
                end
            else
                if account.balance < amount then return false end
                local newBalance = account.balance - amount
                return Banking.Server.UpdateAccountBalance(accountNumber, newBalance)
            end
        end

        -- Atomic check-and-deduct
        local result = MySQL.update.await(
            'UPDATE bank_accounts SET balance = balance - ? WHERE account_number = ? AND balance >= ? AND status = ?',
            { amount, accountNumber, amount, 'active' }
        )
        return result > 0
    end)

    if not ok then return false end
    return result == true
end

---Freeze account
---@param accountNumber string
---@return boolean
function Banking.Server.FreezeAccount(accountNumber)
    local success = MySQL.update.await('UPDATE bank_accounts SET status = ? WHERE account_number = ?', {
        'frozen', accountNumber
    })

    return success > 0
end

---Unfreeze account
---@param accountNumber string
---@return boolean
function Banking.Server.UnfreezeAccount(accountNumber)
    local success = MySQL.update.await('UPDATE bank_accounts SET status = ? WHERE account_number = ?', {
        'active', accountNumber
    })

    return success > 0
end

-- Callbacks removed (moved to server/callbacks.lua)

-- ============================================================================
-- INTEREST CALCULATION (Missing Function Implementation)
-- ============================================================================

---Calculate and pay interest for savings accounts
---Calculate and pay interest for savings accounts
function Banking.Server.CalculateSavingsInterest()
    if Config.Debug then Banking.Debug('Interest Tick: Checking...') end
    if not Config.Savings.Enabled then return end

    local now = os.time()
    local interval = Config.Savings.InterestInterval or 3600
    local rate = Config.Savings.InterestRate or 0.01

    -- Get all savings accounts
    local accounts = MySQL.query.await('SELECT * FROM bank_accounts WHERE account_type = ?', { 'savings' })

    if accounts then
        for _, account in ipairs(accounts) do
            local lastInterest = account.last_interest or 0

            -- If never received interest (new account), set to now to start the timer
            if lastInterest == 0 then
                MySQL.update.await('UPDATE bank_accounts SET last_interest = ? WHERE account_number = ?', {
                    now, account.account_number
                })

                -- Check if interval has passed
            elseif (now - lastInterest) >= interval then
                local balance = tonumber(account.balance) or 0

                if balance > 0 then
                    local interest = math.floor(balance * rate)

                    if interest > 0 then
                        local newBalance = balance + interest

                        MySQL.update.await(
                            'UPDATE bank_accounts SET balance = ?, last_interest = ? WHERE account_number = ?', {
                                newBalance, now, account.account_number
                            })

                        -- Notify if player is online (R3: lokalisierte Notification)
                        local xPlayer = ESX.GetPlayerFromIdentifier(account.identifier)
                        if xPlayer then
                            Banking.Notify(xPlayer.source, {
                                title = L('type_interest'),
                                description = string.format(L('notif_interest_paid') or 'Du hast %s Zinsen erhalten.',
                                    interest .. (Config.Currency or '$')),
                                type = 'success',
                                icon = 'chart-line'
                            })

                            -- Log Transaction
                            Banking.Server.LogTransaction({
                                to_account = account.account_number,
                                to_identifier = account.identifier,
                                amount = interest,
                                type = 'interest',
                                description = 'Savings Interest'
                            })

                            -- Refresh UI if open
                            TriggerClientEvent('unicore_banking:client:updateBalance', xPlayer.source)
                            TriggerClientEvent('unicore_banking:client:refreshSavings', xPlayer.source)
                        else
                            -- Offline: still log transaction
                            Banking.Server.LogTransaction({
                                to_account = account.account_number,
                                to_identifier = account.identifier,
                                amount = interest,
                                type = 'interest',
                                description = 'Savings Interest (Offline)'
                            })
                        end

                        Banking.Debug(string.format('[Banking Interest] Paid %s to %s (Account: %s)', interest,
                            account.identifier, account.account_number))
                    else
                        -- Update timestamp even if 0 interest (e.g. balance too low for 1 cent)
                        MySQL.update.await('UPDATE bank_accounts SET last_interest = ? WHERE account_number = ?', {
                            now, account.account_number
                        })
                    end
                else
                    -- Update timestamp even if 0 balance to reset timer
                    MySQL.update.await('UPDATE bank_accounts SET last_interest = ? WHERE account_number = ?', {
                        now, account.account_number
                    })
                end
            end
        end
    end

    -- Process Fixed Deposits
    Banking.Server.ProcessFixedDeposits()
end

---Process Fixed Deposits (Payout regarding maturity)
function Banking.Server.ProcessFixedDeposits()
    if not Config.Savings.Enabled or not Config.Savings.FixedDeposit or not Config.Savings.FixedDeposit.enabled then return end

    Banking.Debug('[Banking Fixed] Checking fixed deposits...')

    local now = os.time()

    -- Get mature fixed deposits
    local deposits = MySQL.query.await('SELECT * FROM bank_accounts WHERE account_type = ? AND last_interest <= ?', {
        'fixed', now
    })

    if not deposits or #deposits == 0 then return end

    for _, account in ipairs(deposits) do
        -- R13: pcall to prevent one bad record from crashing all payouts
        local ok, err = pcall(function()
            local principal = tonumber(account.savings_goal) or 0
            local rate = tonumber(account.interest_rate) or 0

            if principal <= 0 then
                Banking.Warn('[Banking Fixed] Skipping account with invalid principal:', account.account_number)
                Banking.Server.DeleteAccount(account.account_number)
                return
            end

            local profit = math.floor(principal * rate)
            local totalPayout = principal + profit

            -- Payout
            local xPlayer = ESX.GetPlayerFromIdentifier(account.identifier)

            if xPlayer then
                -- Online: ESX + DB sync (R2)
                xPlayer.addAccountMoney('bank', totalPayout)

                -- Sync personal account DB balance
                local personalAcc = MySQL.single.await(
                    'SELECT account_number FROM bank_accounts WHERE identifier = ? AND account_type = ?',
                    { account.identifier, 'personal' }
                )
                if personalAcc then
                    MySQL.update('UPDATE bank_accounts SET balance = ? WHERE account_number = ?', {
                        xPlayer.getAccount('bank').money, personalAcc.account_number
                    })
                end

                Banking.Notify(xPlayer.source, {
                    title = L('type_interest') or 'Festgeld Auszahlung',
                    description = string.format('Dein Festgeld ist fällig! Auszahlung: %s (Gewinn: %s)',
                        tostring(totalPayout) .. (Config.Currency or '$'),
                        tostring(profit) .. (Config.Currency or '$')),
                    type = 'success',
                    icon = 'certificate'
                })

                TriggerClientEvent('unicore_banking:client:updateBalance', xPlayer.source)
                TriggerClientEvent('unicore_banking:client:refreshSavings', xPlayer.source)
            else
                -- Offline: find personal account and add via DB
                local personalAcc = MySQL.single.await(
                    'SELECT account_number FROM bank_accounts WHERE identifier = ? AND account_type = ?',
                    { account.identifier, 'personal' }
                )

                if personalAcc then
                    Banking.Server.AddMoneyToAccount(personalAcc.account_number, totalPayout)
                else
                    Banking.Error('[Banking Fixed] No personal account for payout:', account.identifier)
                    return
                end
            end

            -- Delete Fixed Deposit Account
            Banking.Server.DeleteAccount(account.account_number)

            Banking.Debug(string.format('[Banking Fixed] Payout %s to %s', totalPayout, account.identifier))

            -- Log Transaction
            Banking.Server.LogTransaction({
                to_identifier = account.identifier,
                amount = totalPayout,
                type = 'fixed_payout',
                description = 'Fixed Deposit Payout',
                metadata = json.encode({ profit = profit, principal = principal })
            })
        end)

        if not ok then
            Banking.Error('[Banking Fixed] Error processing deposit:', account.account_number, err)
        end
    end
end
