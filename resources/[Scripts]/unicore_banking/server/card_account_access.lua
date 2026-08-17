-- ============================================================================
-- PHYSICAL CARD ACCOUNT ACCESS
-- Separate callbacks for accessing card owner's account data
-- ============================================================================

---Get card owner's player data
---@param source number Current player source
---@param cardNumber string Card number
---@param pin string PIN
---@return table|nil playerData
function Banking.Server.GetCardOwnerData(source, cardNumber, pin)
    -- Authenticate physical card
    local success, cardData = Banking.Server.AuthenticatePhysicalCard(source, cardNumber, pin, true)
    
    if not success then
        return nil
    end
    
    -- Get owner's identifier
    local ownerIdentifier = cardData.identifier
    
    -- Get owner's ESX player (might be offline)
    local ownerPlayer = ESX.GetPlayerFromIdentifier(ownerIdentifier)
    
    if ownerPlayer then
        -- Owner is online
        return {
            citizenid = ownerIdentifier,
            name = ownerPlayer.getName(),
            money = {
                cash = ownerPlayer.getMoney(),
                bank = ownerPlayer.getAccount('bank').money
            },
            hasAccount = true,
            accountStatus = 'active'
        }
    else
        -- Owner is offline - get from database
        local result = MySQL.query.await('SELECT firstname, lastname FROM users WHERE identifier = ?', {ownerIdentifier})
        
        if not result or #result == 0 then
            return nil
        end
        
        local name = result[1].firstname .. ' ' .. result[1].lastname
        
        -- Get bank balance from accounts
        local accounts = Banking.Server.GetAccounts(ownerIdentifier)
        local bankMoney = 0
        
        if accounts and #accounts > 0 then
            for _, acc in ipairs(accounts) do
                if acc.account_type == 'personal' then
                    bankMoney = acc.balance or 0
                    break
                end
            end
        end
        
        return {
            citizenid = ownerIdentifier,
            name = name,
            money = {
                cash = 0, -- Can't get cash for offline players
                bank = bankMoney
            },
            hasAccount = true,
            accountStatus = 'active'
        }
    end
end

---Deposit cash from player to card owner's account
function Banking.Server.DepositToCardAccount(source, cardNumber, pin, amount)
    local success, cardData = Banking.Server.AuthenticatePhysicalCard(source, cardNumber, pin, true)
    if not success then return false, 'auth_failed' end
    
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end
    
    -- Validate amount
    local valid, err = Banking.ValidateAmount(amount)
    if not valid then return false, err end
    
    -- Check if player has enough cash
    if Banking.HasOxInventory then
        local count = exports.ox_inventory:Search(source, 'count', 'money')
        if count < amount then return false, 'error_insufficient_cash' end
    elseif xPlayer.getMoney() < amount then
        return false, 'error_insufficient_cash'
    end
    
    -- Get card owner's account
    local accounts = Banking.Server.GetAccounts(cardData.identifier)
    local targetAccount = nil
    for _, acc in ipairs(accounts) do
        if acc.account_type == 'personal' then
            targetAccount = acc
            break
        end
    end
    
    if not targetAccount then return false, 'error_no_account' end
    
    -- Execute Transaction
    -- 1. Remove cash from source (Thief/User)
    if Banking.HasOxInventory then
        exports.ox_inventory:RemoveItem(source, 'money', amount)
    else
        xPlayer.removeMoney(amount)
    end
    
    -- 2. Add to Target Account
    if not Banking.Server.AddMoneyToAccount(targetAccount.account_number, amount) then
        xPlayer.addMoney(amount) -- Rollback
        return false, 'error_generic'
    end
    
    -- Log
    Banking.Server.LogTransaction({
        from_identifier = xPlayer.identifier, -- Depositor
        to_account = targetAccount.account_number,
        amount = amount,
        type = 'deposit',
        description = 'ATM Deposit via Physical Card'
    })
    
    return true
end

---Withdraw cash from card owner's account to player
function Banking.Server.WithdrawFromCardAccount(source, cardNumber, pin, amount)
    local success, cardData = Banking.Server.AuthenticatePhysicalCard(source, cardNumber, pin, true)
    if not success then return false, 'auth_failed' end
    
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end
    
    -- Validate amount
    local valid, err = Banking.ValidateAmount(amount)
    if not valid then return false, err end
    
    -- Get card owner's account
    local accounts = Banking.Server.GetAccounts(cardData.identifier)
    local srcAccount = nil
    for _, acc in ipairs(accounts) do
        if acc.account_type == 'personal' then
            srcAccount = acc
            break
        end
    end
    if not srcAccount then return false, 'error_no_account' end
    
    -- Check Funds
    local balance = Banking.Server.GetAccountBalance(srcAccount.account_number)
    if balance < amount then return false, 'error_insufficient_funds' end
    
    -- Check Card Limits (Important!)
    local cardConfig = Config.Cards.Types[cardData.card_type] or {}
    local withdrawLimit = tonumber(cardData.withdraw_limit) or cardConfig.withdrawLimit or 1000
    local dailyLimit = tonumber(cardData.daily_limit) or cardConfig.dailyLimit or 5000
    local dailySpent = tonumber(cardData.daily_spent) or 0
    
    if amount > withdrawLimit then return false, 'error_withdraw_limit' end
    if (dailySpent + amount) > dailyLimit then return false, 'error_daily_limit' end
    
    -- Execute
    -- 1. Remove from Account
    if not Banking.Server.RemoveMoneyFromAccount(srcAccount.account_number, amount) then
        return false, 'error_generic'
    end
    
    -- 2. Add cash to source (Thief/User)
    if Banking.HasOxInventory then
        exports.ox_inventory:AddItem(source, 'money', amount)
    else
        xPlayer.addMoney(amount)
    end
    
    -- Update Limits
    MySQL.update('UPDATE bank_cards SET daily_spent = daily_spent + ? WHERE card_number = ?', {amount, cardNumber})
    
    -- Log
    Banking.Server.LogTransaction({
        from_account = srcAccount.account_number,
        to_identifier = xPlayer.identifier,
        amount = amount,
        type = 'withdraw',
        description = 'ATM Withdrawal via Physical Card'
    })
    
    return true
end


-- Transfer is complex as it requires target selection, usually people don't transfer from ATM via another card
-- But technically possible. For now Deposit/Withdraw are the main ATM functions.
-- Adding Transfer just in case user wants it.

function Banking.Server.TransferFromCardAccount(source, cardNumber, pin, targetId, amount, description)
    local success, cardData = Banking.Server.AuthenticatePhysicalCard(source, cardNumber, pin, true)
    if not success then return false, 'auth_failed' end
    
    local xPlayer = ESX.GetPlayerFromId(source)
    local targetPlayer = ESX.GetPlayerFromId(targetId)
    if not targetPlayer then return false, 'error_invalid_recipient' end
    
    -- ... (Similar logic, debit owner account, credit target account)
    -- Skipping full implementation for brevity unless requested, focusing on ATM Withdraw/Deposit
    return false, 'feature_not_implemented' 
end

-- ============================================================================
-- PHYSICAL CARD CALLBACKS
-- ============================================================================

lib.callback.register('banking:server:getCardOwnerData', function(source, cardNumber, pin)
    return Banking.Server.GetCardOwnerData(source, cardNumber, pin)
end)

lib.callback.register('banking:server:getCardOwnerAccounts', function(source, cardNumber, pin)
    local success, cardData = Banking.Server.AuthenticatePhysicalCard(source, cardNumber, pin, true)
    
    if not success then return nil end
    
    local accounts = Banking.Server.GetAccounts(cardData.identifier)
    return accounts
end)

lib.callback.register('banking:server:getCardOwnerCards', function(source, cardNumber, pin)
    local success, cardData = Banking.Server.AuthenticatePhysicalCard(source, cardNumber, pin, true)
    
    if not success then return {} end
    
    local cards = Banking.Server.GetCards(cardData.identifier)
    return cards
end)

lib.callback.register('banking:server:getCardOwnerTransactions', function(source, cardNumber, pin, limit)
    local success, cardData = Banking.Server.AuthenticatePhysicalCard(source, cardNumber, pin, true)
    
    if not success then return {} end
    
    local transactions = Banking.Server.GetTransactionHistory(cardData.identifier, limit)
    return transactions
end)

-- Callback Registration for Actions
lib.callback.register('banking:server:depositToCard', function(source, cardNumber, pin, amount)
    local success, error = Banking.Server.DepositToCardAccount(source, cardNumber, pin, amount)
    return success, error
end)

lib.callback.register('banking:server:withdrawFromCard', function(source, cardNumber, pin, amount)
    local success, error = Banking.Server.WithdrawFromCardAccount(source, cardNumber, pin, amount)
    return success, error
end)
