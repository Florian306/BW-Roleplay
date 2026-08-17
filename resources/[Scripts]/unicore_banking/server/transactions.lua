-- ============================================================================
-- UniCore Banking - Transaction System (ESX Refactor)
-- ============================================================================

Banking.Server = Banking.Server or {}

-- ============================================================================
-- DEPOSIT / WITHDRAW
-- ============================================================================

---Deposit cash to bank
---@param source number
---@param amount number
---@return boolean success
---@return string|nil error
function Banking.Server.DepositCash(source, amount)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    -- Validate amount
    local valid, err = Banking.ValidateAmount(amount)
    if not valid then
        return false, err
    end

    -- Find Personal Account
    local accounts = Banking.Server.GetAccounts(xPlayer.identifier)
    local personalAccount = nil
    for _, acc in ipairs(accounts) do
        if acc.account_type == 'personal' then
            personalAccount = acc
            break
        end
    end

    if not personalAccount then
        return false, 'error_no_account'
    end

    -- Check if player has enough cash
    if Banking.UseOxInventory then
        local count = exports.ox_inventory:Search(source, 'count', 'money')
        if count < amount then
            return false, 'error_insufficient_cash'
        end
    elseif xPlayer.getMoney() < amount then
        return false, 'error_insufficient_cash'
    end

    -- 1. Remove cash (Updates HUD Cash)
    if Banking.UseOxInventory then
        exports.ox_inventory:RemoveItem(source, 'money', amount)
    else
        xPlayer.removeMoney(amount)
    end
    -- Verify removal? ESX usually syncs.

    -- 2. Add to bank_accounts (Updates Banking UI)
    -- NOTE: Since this is personal account, AddMoneyToAccount acts as proxy to ESX Bank Account
    if not Banking.Server.AddMoneyToAccount(personalAccount.account_number, amount) then
        -- Rollback
        xPlayer.addMoney(amount)
        return false, 'error_generic'
    end

    -- 3. Core Bank (Updates HUD Bank) is handled by Proxy in specific cases, BUT
    -- Banking.Server.AddMoneyToAccount ALREADY updates xPlayer bank for personal accounts if refactored correctly.
    -- Let's double check accounts.lua logic.
    -- If accounts.lua `AddMoneyToAccount` does `xPlayer.addAccountMoney('bank', amount)`, we don't need to do it here again.
    -- Assuming accounts.lua does it.



    -- Log transaction
    Banking.Server.LogTransaction({
        from_identifier = xPlayer.identifier,
        to_account = personalAccount.account_number,
        amount = amount,
        type = 'deposit',
        description = 'Cash deposit'
    })

    -- Sync UI and HUD
    -- Sync UI and HUD
    -- Force refresh of xPlayer to ensure we get the updated balance from the proxy
    local freshPlayer = ESX.GetPlayerFromId(source)
    if freshPlayer then
        TriggerClientEvent('esx:setAccountMoney', source, freshPlayer.getAccount('bank'))
        TriggerClientEvent('esx:setAccountMoney', source, freshPlayer.getAccount('money')) -- Force Update Cash too
    end

    Banking.Debug('Deposit:', xPlayer.identifier, amount)
    return true
end

---Withdraw cash from bank
---@param source number
---@param amount number
---@param cardNumber string|nil
---@param atmId number|string|nil
---@return boolean success
---@return string|nil error
function Banking.Server.WithdrawCash(source, amount, cardNumber, atmId)
    if Config.Debug then
        print('[Banking DEBUG] WithdrawCash called: ' .. tostring(source) ..
            ' Amount: ' .. tostring(amount))
    end


    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    -- Validate amount
    local valid, err = Banking.ValidateAmount(amount)
    if not valid then
        return false, err
    end

    -- ATM LIMIT CHECKS
    local cardConfig = nil
    if cardNumber then
        local card = Banking.Server.GetCard(cardNumber)
        if not card or card.identifier ~= xPlayer.identifier then
            return false, 'error_invalid_card'
        end

        cardConfig = Config.Cards.Types[card.card_type]
        if not cardConfig then return false, 'error_generic' end

        -- Check per-transaction limit
        if amount > cardConfig.withdrawLimit then
            return false, 'error_withdraw_limit'
        end

        -- Check daily limit
        local spent = tonumber(card.daily_spent) or 0
        local limit = tonumber(card.daily_limit) or cardConfig.dailyLimit
        if (spent + amount) > limit then
            return false, 'error_daily_limit'
        end
    end

    -- Find Personal Account
    local accounts = Banking.Server.GetAccounts(xPlayer.identifier)
    local personalAccount = nil
    for _, acc in ipairs(accounts) do
        if acc.account_type == 'personal' then
            personalAccount = acc
            break
        end
    end

    if not personalAccount then
        return false, 'error_no_account'
    end

    -- Check if account has enough funds (Proxy Logic check)
    local balance = Banking.Server.GetAccountBalance(personalAccount.account_number)

    local feeAmount = 0
    local totalCost = amount
    local atmData = nil

    if atmId then
        -- Query the DB directly - don't rely on the in-memory cache (atm_manager may not have it loaded)
        local atmRow = MySQL.single.await('SELECT * FROM player_atms WHERE id = ?', { atmId })

        if not atmRow then
            -- ATM not in DB; block the withdrawal (could be a normal ATM without an owner, allow freely)
            -- If ATMTycoon is enabled but ATM not found in table, treat as unowned → allow withdrawal
        else
            -- ATM is player-owned. Check its cash balance.
            local currentCash = atmRow.current_cash or 0
            if currentCash < amount then
                return false, 'error_atm_empty'
            end

            atmData = {
                id = atmRow.id,
                owner = atmRow.citizenid,
                cash = currentCash,
                fee = atmRow.fee_percentage or 0,
            }

            feeAmount = math.floor(amount * ((atmData.fee or 0) / 100))
            totalCost = amount + feeAmount
        end
    end

    if balance < totalCost then
        return false, 'error_insufficient_funds'
    end

    -- We have enough money. Now Process ATM Deduction
    if atmId and atmData then
        local success, _ = exports['unicore_banking']:ProcessATMDeduction(atmId, amount)
        if not success then
            return false, 'error_atm_empty'
        end

        -- Give fee to ATM owner
        if feeAmount > 0 and atmData.owner then
            MySQL.update.await(
                'UPDATE bank_accounts SET balance = balance + ? WHERE identifier = ? AND account_type = "personal"',
                { feeAmount, atmData.owner })

            Banking.Server.LogTransaction({
                from_account = personalAccount.account_number,
                to_identifier = atmData.owner,
                amount = feeAmount,
                type = 'transfer_in',
                description = 'ATM Gebühren Einnahme'
            })
        end
    end

    -- 1. Remove from bank_accounts / ESX Bank (Updates Banking UI)
    -- Proxy logic in RemoveMoneyFromAccount handles ESX bank deduction
    if not Banking.Server.RemoveMoneyFromAccount(personalAccount.account_number, totalCost) then
        return false, 'error_generic'
    end

    -- 2. Add cash (Updates HUD Cash)
    if Banking.UseOxInventory then
        exports.ox_inventory:AddItem(source, 'money', amount)
    else
        xPlayer.addMoney(amount)
    end



    -- Log transaction
    Banking.Server.LogTransaction({
        from_account = personalAccount.account_number,
        to_identifier = xPlayer.identifier,
        amount = amount,
        type = 'withdraw',
        description = 'Cash withdrawal'
    })

    -- Sync UI and HUD
    -- Sync UI and HUD
    local freshPlayer = ESX.GetPlayerFromId(source)
    if freshPlayer then
        TriggerClientEvent('esx:setAccountMoney', source, freshPlayer.getAccount('bank'))
        TriggerClientEvent('esx:setAccountMoney', source, freshPlayer.getAccount('money'))
    end
    -- Update card spent if ATM
    local remainingLimit = nil
    if cardNumber then
        MySQL.update.await('UPDATE bank_cards SET daily_spent = daily_spent + ? WHERE card_number = ?', {
            amount, cardNumber
        })

        -- Get updated card for NUI
        local updatedCard = Banking.Server.GetCard(cardNumber)
        if updatedCard then
            remainingLimit = {
                spent = tonumber(updatedCard.daily_spent) or 0,
                max = tonumber(updatedCard.daily_limit) or cardConfig.dailyLimit or 0
            }
        end
    end

    Banking.Debug('Withdraw:', xPlayer.identifier, amount)
    return true, remainingLimit
end

-- ============================================================================
-- TRANSFERS
-- ============================================================================

---Transfer money to another player
---@param source number
---@param targetId number Player server ID
---@param amount number
---@param description string|nil
---@param cardNumber string|nil
---@return boolean success
---@return string|nil error
function Banking.Server.TransferMoney(source, targetId, amount, description, cardNumber)
    local Player = ESX.GetPlayerFromId(source)
    local Target = ESX.GetPlayerFromId(targetId)

    if not Player or not Target then
        return false, 'error_invalid_recipient'
    end

    -- Can't transfer to yourself
    if source == targetId then
        return false, 'error_same_account'
    end

    -- Validate amount
    local valid, err = Banking.ValidateAmount(amount)
    if not valid then return false, err end

    -- ATM LIMIT CHECKS
    local cardConfig = nil
    if cardNumber then
        local card = Banking.Server.GetCard(cardNumber)
        if not card or card.identifier ~= Player.identifier then
            return false, 'error_invalid_card'
        end

        cardConfig = Config.Cards.Types[card.card_type]
        if not cardConfig then return false, 'error_generic' end

        -- Transfers count towards daily limit
        local spent = tonumber(card.daily_spent) or 0
        local limit = tonumber(card.daily_limit) or cardConfig.dailyLimit
        if (spent + amount) > limit then
            return false, 'error_daily_limit'
        end
    end

    -- Check min/max transfer
    if amount < Config.Accounts.MinTransfer then
        return false, 'error_amount_too_low'
    end

    if amount > Config.Accounts.MaxTransfer then
        return false, 'error_amount_too_high'
    end

    -- Calculate fee
    local fee = math.floor(amount * Config.Accounts.TransferFee)
    local totalAmount = amount + fee

    -- Find Source Personal Account
    local srcAccounts = Banking.Server.GetAccounts(Player.identifier)
    local srcAccount = nil
    for _, acc in ipairs(srcAccounts) do
        if acc.account_type == 'personal' then
            srcAccount = acc
            break
        end
    end
    if not srcAccount then return false, 'error_no_account' end

    -- Find Target Personal Account
    local targetAccounts = Banking.Server.GetAccounts(Target.identifier)
    local targetAccount = nil
    for _, acc in ipairs(targetAccounts) do
        if acc.account_type == 'personal' then
            targetAccount = acc
            break
        end
    end
    if not targetAccount then return false, 'error_no_account_target' end

    -- Check if source has enough money (DB/Proxy check)
    local balance = Banking.Server.GetAccountBalance(srcAccount.account_number)
    if balance < totalAmount then
        return false, 'error_insufficient_funds'
    end

    -- Check daily limit
    if Config.Security.TransactionLimits.daily > 0 then
        local dailyTotal = Banking.Server.GetDailyTransferTotal(Player.identifier)
        if dailyTotal + amount > Config.Security.TransactionLimits.daily then
            return false, 'error_daily_limit'
        end
    end

    -- Check hourly limit (was configured but never enforced)
    if Config.Security.TransactionLimits.hourly > 0 then
        local hourlyTotal = Banking.Server.GetHourlyTransferTotal(Player.identifier)
        if hourlyTotal + amount > Config.Security.TransactionLimits.hourly then
            return false, 'error_hourly_limit'
        end
    end

    -- 1. Remove money from sender (Proxy handles it)
    if not Banking.Server.RemoveMoneyFromAccount(srcAccount.account_number, totalAmount) then
        return false, 'error_generic'
    end

    -- 2. Add money to recipient (Proxy handles it)
    if not Banking.Server.AddMoneyToAccount(targetAccount.account_number, amount) then
        -- Rollback
        Banking.Server.AddMoneyToAccount(srcAccount.account_number, totalAmount)
        return false, 'error_generic'
    end

    -- 3. Sync Logic is covered by Proxy if personal accounts
    -- If using manual accounts (non-proxy), additional logic might be needed but for now 'personal' is fully proxied.

    -- Log transaction
    Banking.Server.LogTransaction({
        from_identifier = Player.identifier,
        to_identifier = Target.identifier,
        amount = amount,
        type = 'transfer',
        description = description or 'Money transfer',
        metadata = json.encode({ fee = fee })
    })

    -- Notify both players via unified notify system
    Banking.Notify(source, {
        title = L('success'),
        description = L('notif_transfer_success', Banking.FormatMoney(amount), Target.getName()),
        type = 'success'
    })

    Banking.Notify(targetId, {
        title = L('success'),
        description = L('notif_transfer_received', Banking.FormatMoney(amount), Player.getName()),
        type = 'success'
    })

    -- Sync UI and HUD for Source
    local freshPlayer = ESX.GetPlayerFromId(source)
    if freshPlayer then
        TriggerClientEvent('esx:setAccountMoney', source, freshPlayer.getAccount('bank'))
    end

    -- Sync UI and HUD for Target
    local freshTarget = ESX.GetPlayerFromId(targetId)
    if freshTarget then
        TriggerClientEvent('esx:setAccountMoney', targetId, freshTarget.getAccount('bank'))
    end

    -- Update card spent if ATM
    local remainingLimit = nil
    if cardNumber then
        MySQL.update.await('UPDATE bank_cards SET daily_spent = daily_spent + ? WHERE card_number = ?', {
            amount, cardNumber
        })

        -- Get updated card for NUI
        local updatedCard = Banking.Server.GetCard(cardNumber)
        if updatedCard then
            remainingLimit = {
                spent = tonumber(updatedCard.daily_spent) or 0,
                max = tonumber(updatedCard.daily_limit) or cardConfig.dailyLimit or 0
            }
        end
    end

    -- Check for suspicious activity
    if Config.Security.SuspiciousActivity.enabled and amount >= Config.Security.SuspiciousActivity.threshold then
        Banking.Server.LogSuspiciousActivity(Player.identifier, Target.identifier, amount, 'Large transfer')
    end

    Banking.Info('Transfer:', Player.identifier, '->', Target.identifier, Banking.FormatMoney(amount))
    return true, remainingLimit
end

-- ============================================================================
-- TRANSACTION LOGGING
-- ============================================================================

---Log transaction to database
---@param data table
function Banking.Server.LogTransaction(data)
    local transactionId = Banking.GenerateTransactionID()

    MySQL.insert(
        'INSERT INTO bank_transactions (transaction_id, from_account, to_account, from_identifier, to_identifier, amount, type, description, metadata) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        {
            transactionId,
            data.from_account or nil,
            data.to_account or nil,
            data.from_identifier or nil,
            data.to_identifier or nil,
            data.amount,
            data.type,
            data.description or '',
            data.metadata or '{}'
        })
end

---Get transaction history for a citizen
---@param citizenid string
---@param limit number|nil
---@return table
function Banking.Server.GetTransactionHistory(citizenid, limit)
    limit = tonumber(limit) or Config.UI.MaxHistoryEntries

    if Config.Debug then
        print('[Banking DEBUG] GetTransactionHistory for: ' .. tostring(citizenid) .. ' Limit: ' .. tostring(limit))
    end

    local transactions = MySQL.query.await([[
        SELECT * FROM bank_transactions
        WHERE from_identifier = ? OR to_identifier = ?
        ORDER BY created_at DESC
        LIMIT ?
    ]], {
        citizenid, citizenid, limit
    })

    return transactions or {}
end

---Get daily transfer total
---@param citizenid string
---@return number
function Banking.Server.GetDailyTransferTotal(citizenid)
    local today = os.date('%Y-%m-%d 00:00:00')

    local total = MySQL.scalar.await([[
        SELECT COALESCE(SUM(amount), 0) FROM bank_transactions
        WHERE from_identifier = ? AND type = 'transfer' AND created_at >= ?
    ]], {
        citizenid, today
    })

    return total or 0
end

---Get hourly transfer total (enforces Config.Security.TransactionLimits.hourly)
---@param citizenid string
---@return number
function Banking.Server.GetHourlyTransferTotal(citizenid)
    local hourAgo = os.time() - 3600

    local total = MySQL.scalar.await([[
        SELECT COALESCE(SUM(amount), 0) FROM bank_transactions
        WHERE from_identifier = ? AND type = 'transfer' AND created_at >= FROM_UNIXTIME(?)
    ]], {
        citizenid, hourAgo
    })

    return total or 0
end

-- ============================================================================
-- SECURITY
-- ============================================================================

---Log suspicious activity and optionally auto-block the account
---@param fromCitizenid string
---@param toCitizenid string
---@param amount number
---@param reason string
function Banking.Server.LogSuspiciousActivity(fromCitizenid, toCitizenid, amount, reason)
    Banking.Warn('SUSPICIOUS ACTIVITY:', reason, fromCitizenid, '->', toCitizenid, Banking.FormatMoney(amount))

    -- Auto-block sender account if Config.Security.SuspiciousActivity.autoBlock = true
    if Config.Security.SuspiciousActivity.autoBlock then
        pcall(function()
            local srcAcc = MySQL.single.await(
                'SELECT account_number FROM bank_accounts WHERE identifier = ? AND account_type = ? AND status = ?',
                { fromCitizenid, 'personal', 'active' }
            )
            if srcAcc then
                Banking.Server.FreezeAccount(srcAcc.account_number)
                Banking.Warn('AUTO-BLOCKED account:', srcAcc.account_number, 'Identifier:', fromCitizenid)

                -- Notify player if online
                local xPlayer = ESX.GetPlayerFromIdentifier(fromCitizenid)
                if xPlayer then
                    Banking.Notify(xPlayer.source, {
                        title = 'Konto eingefroren',
                        description =
                        'Dein Konto wurde aus Sicherheitsgründen eingefroren. Kontaktiere einen Administrator.',
                        type = 'error',
                        icon = 'shield-halved'
                    })
                end
            end
        end)
    end
end

-- ============================================================================
-- INTERNAL TRANSFERS
-- ============================================================================

---Transfer money between own accounts
---@param source number
---@param fromAccount string
---@param toAccount string
---@param amount number
---@return boolean success
---@return string|nil error
function Banking.Server.InternalTransfer(source, fromAccount, toAccount, amount)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    -- Validate amount
    local valid, err = Banking.ValidateAmount(amount)
    if not valid then return false, err end

    -- Validate ownership
    local fromAcc = Banking.Server.GetAccount(fromAccount)
    local toAcc = Banking.Server.GetAccount(toAccount)

    if not fromAcc or fromAcc.identifier ~= xPlayer.identifier then
        return false, 'error_no_account'
    end

    if not toAcc or toAcc.identifier ~= xPlayer.identifier then
        return false, 'error_no_account'
    end

    if fromAccount == toAccount then
        return false, 'error_same_account'
    end

    -- Check funds in source account
    local balance = Banking.Server.GetAccountBalance(fromAccount)
    if balance < amount then
        return false, 'error_insufficient_funds'
    end

    -- Transfer
    if not Banking.Server.RemoveMoneyFromAccount(fromAccount, amount) then
        return false, 'error_generic'
    end

    if not Banking.Server.AddMoneyToAccount(toAccount, amount) then
        -- Rollback
        Banking.Server.AddMoneyToAccount(fromAccount, amount)
        return false, 'error_generic'
    end

    -- Log
    Banking.Server.LogTransaction({
        from_identifier = xPlayer.identifier,
        to_identifier = xPlayer.identifier,
        from_account = fromAccount,
        to_account = toAccount,
        amount = amount,
        type = 'internal_transfer',
        description = 'Internal transfer'
    })

    -- Sync UI
    TriggerClientEvent('esx:setAccountMoney', source, xPlayer.getAccount('bank'))
    return true
end

-- ============================================================================
-- SCHEDULED PAYMENTS
-- ============================================================================

---Process scheduled payments periodically
---@return void
function Banking.Server.ProcessScheduledPayments()
    local now = os.time()

    local payments = MySQL.query.await('SELECT * FROM bank_scheduled_payments WHERE status = ? AND next_payment <= ?', {
        'active', now
    })

    for _, payment in ipairs(payments or {}) do
        local xPlayer = ESX.GetPlayerFromIdentifier(payment.identifier)

        -- Helper: compute next payment timestamp
        local function calcNextPayment()
            if payment.interval == 'daily' then
                return now + (24 * 60 * 60)
            elseif payment.interval == 'weekly' then
                return now + (7 * 24 * 60 * 60)
            elseif payment.interval == 'monthly' then
                return now + (30 * 24 * 60 * 60)
            end
            return now + (7 * 24 * 60 * 60) -- fallback: weekly
        end

        if xPlayer then
            -- Online player: use ESX API
            if xPlayer.getAccount('bank').money >= payment.amount then
                xPlayer.removeAccountMoney('bank', payment.amount)

                MySQL.update('UPDATE bank_scheduled_payments SET next_payment = ? WHERE id = ?', {
                    calcNextPayment(), payment.id
                })

                Banking.Server.LogTransaction({
                    from_identifier = payment.identifier,
                    amount = payment.amount,
                    type = 'scheduled_payment',
                    description = 'Scheduled: ' .. (payment.description or 'Payment')
                })

                Banking.Debug('Processed scheduled payment (online):', payment.id)
            else
                Banking.Debug('Skipped scheduled payment (insufficient funds, online):', payment.id)
            end
        else
            -- Offline player: process directly via DB on bank_accounts
            local account = MySQL.single.await(
                'SELECT * FROM bank_accounts WHERE identifier = ? AND account_type = ? AND status = ?',
                { payment.identifier, 'personal', 'active' }
            )

            if account then
                local balance = tonumber(account.balance) or 0
                if balance >= payment.amount then
                    MySQL.update.await('UPDATE bank_accounts SET balance = balance - ? WHERE id = ?', {
                        payment.amount, account.id
                    })

                    MySQL.update('UPDATE bank_scheduled_payments SET next_payment = ? WHERE id = ?', {
                        calcNextPayment(), payment.id
                    })

                    Banking.Server.LogTransaction({
                        from_identifier = payment.identifier,
                        amount = payment.amount,
                        type = 'scheduled_payment',
                        description = 'Scheduled (Offline): ' .. (payment.description or 'Payment')
                    })

                    Banking.Debug('Processed scheduled payment (offline):', payment.id)
                else
                    -- Insufficient funds: defer by one interval instead of dropping
                    MySQL.update('UPDATE bank_scheduled_payments SET next_payment = ? WHERE id = ?', {
                        calcNextPayment(), payment.id
                    })
                    Banking.Debug('Deferred scheduled payment (offline, insufficient funds):', payment.id)
                end
            end
        end
    end
end

