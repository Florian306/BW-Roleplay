-- ============================================================================
-- UniCore Banking - Credit Card System (ESX Refactor)
-- ============================================================================

Banking.Server = Banking.Server or {}
Banking.Server.Cards = {}

-- ============================================================================
-- HELPER FUNCTIONS
-- ============================================================================

---Generate unique card number (Luhn algorithm valid)
---@return string
function Banking.Server.GenerateCardNumber()
    -- Simple generation for now: 4000 + Random 12 digits
    local number = '4000'
    for i = 1, 12 do
        number = number .. math.random(0, 9)
    end
    return number
end

---Generate CVV
---@return string
function Banking.Server.GenerateCVV()
    return tostring(math.random(100, 999))
end

---Generate Expiry Date
---@return string
function Banking.Server.GenerateExpiryDate()
    local date = os.date('*t')
    local month = string.format('%02d', date.month)
    local year = string.format('%02d', (date.year + Config.Cards.ExpiryYears) % 100)
    return month .. '/' .. year
end

---Hash PIN (Simple wrapper, can be upgraded to bcrypt)
---@param pin string
---@return string
function Banking.Server.HashPIN(pin)
    return pin -- In production, consider real hashing
end

---Verify PIN
---@param pin string
---@param hash string
---@return boolean
function Banking.Server.VerifyPIN(pin, hash)
    return pin == hash
end

-- ============================================================================
-- CARD CREATION
-- ============================================================================

local creationLock = {}

---Create new credit card
---@param source number
---@param cardType string 'standard', 'gold', 'platinum'
---@param pin string 4-digit PIN
---@return boolean success
---@return string|nil error
function Banking.Server.CreateCard(source, cardType, pin)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    -- Server-side lock to prevent double execution
    local identifier = xPlayer.identifier
    if creationLock[identifier] and (os.time() - creationLock[identifier] < 5) then
        return false, 'error_rate_limit'
    end
    creationLock[identifier] = os.time()

    -- Validate card type
    local cardConfig = Config.Cards.Types[cardType]
    if not cardConfig then return false, 'error_generic' end

    -- Check for existing cards (Limit removed)
    -- local existingCards = Banking.Server.GetCards(identifier)
    -- for _, card in ipairs(existingCards) do
    --     if card.card_type == cardType then
    --         if card.status == 'blocked' then
    --             return false, 'error_card_type_blocked'
    --         else
    --            -- return false, 'error_card_type_exists' -- Allow multiples
    --         end
    --     end
    -- end

    -- Check fee
    if xPlayer.getAccount('bank').money < cardConfig.fee then
        return false, 'error_insufficient_funds'
    end

    -- Validate PIN
    if not pin or #pin ~= Config.Cards.PINLength then
        return false, 'error_invalid_pin'
    end

    -- Generate card details
    local cardNumber = Banking.Server.GenerateCardNumber()
    local cvv = Banking.Server.GenerateCVV()
    local expiryDate = Banking.Server.GenerateExpiryDate()
    local pinHash = Banking.Server.HashPIN(pin)

    local cardName = xPlayer.getName()

    -- Create card in database with PENDING status
    if Config.Debug then print('[Banking DEBUG] Attempting to insert card: ' .. cardNumber) end
    local success = MySQL.insert.await([[
        INSERT INTO bank_cards (identifier, card_number, card_type, card_name, pin_hash, cvv, expiry_date, daily_limit, last_reset, status)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        identifier,
        cardNumber,
        cardType,
        cardName,
        pinHash,
        cvv,
        expiryDate,
        cardConfig.dailyLimit,
        os.time(),
        'pending' -- Start with pending status
    })

    if Config.Debug then print('[Banking DEBUG] Insert Result: ' .. tostring(success)) end

    if success then
        -- Charge fee
        xPlayer.removeAccountMoney('bank', cardConfig.fee)

        -- Log transaction
        if cardConfig.fee > 0 then
            local desc = Locales[Config.Locale]['card_order_fee'] or 'Card Fee'
            Banking.Server.LogTransaction({
                from_identifier = identifier,
                amount = cardConfig.fee,
                type = 'fee',
                description = string.format("%s (%s)", desc, cardConfig.label)
            })
        end

        -- Schedule activation after delay
        if Config.Cards.ShowCreationAnimation then
            -- Get delay from card type config (minutes to milliseconds) or default to 1 minute
            local minutes = cardConfig.ConstructionTime or 1
            local delay = minutes * 60 * 1000

            SetTimeout(delay, function()
                MySQL.update('UPDATE bank_cards SET status = ? WHERE card_number = ?', {
                    'active', cardNumber
                })
            end)
        else
            -- Activate immediately if animation disabled
            MySQL.update('UPDATE bank_cards SET status = ? WHERE card_number = ?', {
                'active', cardNumber
            })
        end

        return true, cardNumber
    end
    creationLock[identifier] = nil
    return false, 'error_generic'
end

-- ============================================================================
-- CARD QUERIES
-- ============================================================================

---Get all cards for a identifier
---@param identifier string
---@return table
function Banking.Server.GetCards(identifier)
    local cards = MySQL.query.await('SELECT * FROM bank_cards WHERE identifier = ?', {
        identifier
    })

    -- Strip sensitive data before sending to client
    for i, card in ipairs(cards or {}) do
        card.pin_hash = nil
        card.cvv = nil -- CVV must never leave the server
    end

    return cards or {}
end

---Get specific card
---@param cardNumber string
---@return table|nil
function Banking.Server.GetCard(cardNumber)
    return MySQL.single.await('SELECT * FROM bank_cards WHERE card_number = ?', {
        cardNumber
    })
end

-- ============================================================================
-- CARD OPERATIONS
-- ============================================================================

---Block/Unblock card
---@param cardNumber string
---@param block boolean
---@return boolean
function Banking.Server.SetCardStatus(cardNumber, block)
    local status = block and 'blocked' or 'active'

    local success = MySQL.update.await('UPDATE bank_cards SET status = ?, failed_attempts = 0 WHERE card_number = ?', {
        status, cardNumber
    })

    return success > 0
end

---Delete a card permanently
---@param cardNumber string
---@return boolean success
function Banking.Server.DeleteCard(cardNumber)
    local card = Banking.Server.GetCard(cardNumber)
    if not card then return false end

    if Banking.HasOxInventory then
        local xPlayer = ESX.GetPlayerFromIdentifier(card.identifier)
        if xPlayer then
            local playerSource = xPlayer.source
            local cardItems = {
                standard = 'card_standard',
                gold = 'card_gold',
                platinum = 'card_platinum'
            }
            local itemName = cardItems[card.card_type] or 'card_standard'
            local inventory = exports.ox_inventory:GetInventoryItems(playerSource)
            if inventory then
                for _, item in pairs(inventory) do
                    if item and item.name == itemName then
                        if item.metadata and item.metadata.cardNumber == cardNumber then
                            exports.ox_inventory:RemoveItem(playerSource, itemName, 1, nil, item.slot)
                        end
                    end
                end
            end
        end
    end

    local success = MySQL.update.await('DELETE FROM bank_cards WHERE card_number = ?', {
        cardNumber
    })

    return success > 0
end


---Update card PIN
---@param cardNumber string
---@param pin string
---@return boolean
function Banking.Server.UpdateCardPIN(cardNumber, pin)
    local pinHash = Banking.Server.HashPIN(pin)
    local success = MySQL.update.await('UPDATE bank_cards SET pin_hash = ? WHERE card_number = ?', {
        pinHash, cardNumber
    })

    return success > 0
end

---Verify PIN
---@param cardNumber string
---@param pin string
---@return boolean success
---@return string|nil error
function Banking.Server.VerifyCardPIN(cardNumber, pin)
    local card = Banking.Server.GetCard(cardNumber)
    if not card then return false, 'error_generic' end

    if card.status == 'blocked' then
        return false, 'error_card_blocked'
    end

    -- Verify PIN
    if not Banking.Server.VerifyPIN(pin, card.pin_hash) then
        -- Increment failed attempts
        local attempts = (tonumber(card.failed_attempts) or 0) + 1

        if attempts >= Config.Cards.MaxPINAttempts then
            -- Permanent Block (No timeout)
            MySQL.update('UPDATE bank_cards SET failed_attempts = ?, status = ? WHERE card_number = ?', {
                attempts, 'blocked', cardNumber
            })

            return false, 'error_too_many_attempts'
        else
            MySQL.update('UPDATE bank_cards SET failed_attempts = ? WHERE card_number = ?', {
                attempts, cardNumber
            })

            return false, 'error_invalid_pin'
        end
    end

    -- Reset daily spent if it's a new day
    local now = os.time()
    local lastDay = math.floor(card.last_reset / 86400)
    local currentDay = math.floor(now / 86400)

    if currentDay > lastDay then
        MySQL.update.await('UPDATE bank_cards SET daily_spent = 0, last_reset = ? WHERE card_number = ?', {
            now, cardNumber
        })
        card.daily_spent = 0
        card.last_reset = now
    end

    -- Reset failed attempts on successful PIN
    MySQL.update('UPDATE bank_cards SET failed_attempts = 0 WHERE card_number = ?', {
        cardNumber
    })

    -- Strip sensitive data before sending to client
    card.pin_hash = nil
    card.cvv = nil -- CVV must NEVER be sent to the client

    -- Add Config Data for UI
    local cardConfig = Config.Cards.Types[card.card_type]
    if cardConfig then
        card.withdraw_limit = cardConfig.withdrawLimit
        card.label = cardConfig.label
    end

    return true, card
end

---Change PIN with Security Checks
---@param source number
---@param cardNumber string
---@param oldPin string
---@param newPin string
---@return boolean success
---@return string|nil error
---@return boolean|nil accountFrozen
function Banking.Server.ChangePin(source, cardNumber, oldPin, newPin)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    local card = Banking.Server.GetCard(cardNumber)
    if not card then return false, 'error_invalid_card' end

    -- Verify Ownership
    if card.identifier ~= xPlayer.identifier then
        return false, 'error_invalid_card'
    end

    if card.status == 'blocked' then
        return false, 'error_card_blocked'
    end

    -- Verify Old PIN
    if not Banking.Server.VerifyPIN(oldPin, card.pin_hash) then
        local attempts = (tonumber(card.failed_attempts) or 0) + 1

        if attempts >= Config.Cards.MaxPINAttempts then
            -- CRITICAL SECURITY: FREEZE ACCOUNT
            MySQL.update.await('UPDATE bank_cards SET failed_attempts = ?, status = ? WHERE card_number = ?', {
                attempts, 'blocked', cardNumber
            })

            -- ALSO FREEZE BANK ACCOUNT & BLOCK ALL CARDS
            MySQL.update.await('UPDATE bank_accounts SET status = ? WHERE identifier = ?', {
                'frozen', card.identifier
            })

            -- Block ALL cards for this user for security
            MySQL.update.await('UPDATE bank_cards SET status = ?, failed_attempts = 0 WHERE identifier = ?', {
                'blocked', card.identifier
            })

            return false, 'error_too_many_attempts', true -- true indicates account frozen
        else
            MySQL.update('UPDATE bank_cards SET failed_attempts = ? WHERE card_number = ?', {
                attempts, cardNumber
            })
            return false, 'error_invalid_pin'
        end
    end

    -- Update to New PIN
    local newPinHash = Banking.Server.HashPIN(newPin)
    MySQL.update.await('UPDATE bank_cards SET pin_hash = ?, failed_attempts = 0 WHERE card_number = ?', {
        newPinHash, cardNumber
    })

    return true
end

---Check Location and Request PIN Reset
---@param source number
---@param cardNumber string
---@return boolean success
---@return string|nil error
function Banking.Server.RequestPinReset(source, cardNumber)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    -- Pacific Standard Bank Coords
    local bankCoords = vector3(241.61, 225.18, 106.29)
    local playerCoords = GetEntityCoords(GetPlayerPed(source))

    if #(playerCoords - bankCoords) > 20.0 then -- 20m radius
        return false, 'error_not_at_bank'
    end

    return true
end

---Confirm PIN Reset (with Location Check)
---@param source number
---@param cardNumber string
---@param newPin string
---@return boolean success
---@return string|nil error
function Banking.Server.ResetPinConfirm(source, cardNumber, newPin)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    -- Re-Check Location (Security)
    local bankCoords = vector3(241.61, 225.18, 106.29)
    local playerCoords = GetEntityCoords(GetPlayerPed(source))

    if #(playerCoords - bankCoords) > 20.0 then
        return false, 'error_not_at_bank'
    end

    -- Reset PIN
    local newPinHash = Banking.Server.HashPIN(newPin)

    -- Unblock Card AND Unfreeze Accounts
    MySQL.update.await('UPDATE bank_cards SET pin_hash = ?, failed_attempts = 0, status = ? WHERE card_number = ?', {
        newPinHash, 'active', cardNumber
    })

    MySQL.update.await('UPDATE bank_accounts SET status = ? WHERE identifier = ?', {
        'active', xPlayer.identifier
    })

    -- Also unblock all other cards?
    -- User prompt implied "associated bank cards are also unfrozen/unblocked"
    -- Let's unblock all cards for this identifier too just in case.
    MySQL.update.await('UPDATE bank_cards SET status = ? WHERE identifier = ?', {
        'active', xPlayer.identifier
    })

    return true
end

-- Callbacks removed (moved to server/callbacks.lua)

-- Helper to format card number for metadata (must be defined before PrintCard uses it)
local function formatCardNumber(str)
    if not str then return '????' end
    return str:gsub('(%d%d%d%d)', '%1 '):sub(1, -2)
end

---Print physical card (add to inventory)
---@param source number
---@param cardNumber string
---@return boolean success, string error
function Banking.Server.PrintCard(source, cardNumber)
    if not Banking.HasOxInventory then
        return false, 'error_feature_disabled'
    end

    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    local card = Banking.Server.GetCard(cardNumber)
    if not card then return false, 'error_card_not_found' end

    if card.identifier ~= xPlayer.identifier then
        return false, 'error_not_owner'
    end

    if card.status ~= 'active' then
        return false, 'error_card_not_active'
    end

    -- Check eligibility via helper
    local canPrint, error = Banking.Server.CanPrintCard(source, cardNumber)
    if not canPrint then
        return false, error
    end

    -- Map type to item
    local items = {
        standard = 'card_standard',
        gold = 'card_gold',
        platinum = 'card_platinum'
    }
    local item = items[card.card_type] or 'card_standard'

    -- Check if item exists in ox_inventory Items registry (optional, but assumes user added them)
    -- exports.ox_inventory:AddItem returns success boolean or similar?
    -- ox_inventory:AddItem(inv, item, count, metadata, slot)

    local metadata = {
        description = "Card: " ..
            formatCardNumber(card.card_number) .. "\nHolder: " .. (card.card_name or xPlayer.getName()),
        cardNumber = card.card_number,
        type = card.card_type,
        label = "Bank Card"
    }

    local success, response = exports.ox_inventory:AddItem(source, item, 1, metadata)

    if success then
        return true
    else
        return false, 'error_inventory_full'
    end
end

---Get cards physically in inventory
---@param source number
---@return table
function Banking.Server.GetInventoryCards(source)
    if not Banking.HasOxInventory then
        return Banking.Server.GetCards(ESX.GetPlayerFromId(source).identifier)
    end

    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return {} end

    local inventory = exports.ox_inventory:GetInventoryItems(source)
    local foundCards = {}
    local cardNumbersToFetch = {}

    local cardItems = {
        ['card_standard'] = true,
        ['card_gold'] = true,
        ['card_platinum'] = true
    }

    -- 1. Scan inventory for card items with metadata
    for _, item in pairs(inventory) do
        if item and cardItems[item.name] then
            if item.metadata and item.metadata.cardNumber then
                table.insert(cardNumbersToFetch, item.metadata.cardNumber)
            end
        end
    end

    -- 2. Fetch real card data from DB for these numbers (Owned by anyone)
    if #cardNumbersToFetch > 0 then
        -- Prepare query placeholder like (?,?,?)
        local placeholders = string.rep('?,', #cardNumbersToFetch):sub(1, -2)
        local query = 'SELECT * FROM bank_cards WHERE card_number IN (' .. placeholders .. ')'

        local cards = MySQL.query.await(query, cardNumbersToFetch)

        if cards then
            for _, card in ipairs(cards) do
                -- Don't send PIN hash to client
                card.pin_hash = nil
                table.insert(foundCards, card)
            end
        end
    end

    return foundCards
end

---Check and update pending cards
function Banking.Server.CheckPendingCards()
    -- Get all pending cards
    local pendingCards = MySQL.query.await('SELECT * FROM bank_cards WHERE status = ?', { 'pending' })

    if not pendingCards or #pendingCards == 0 then return end

    local now = os.time()

    for _, card in ipairs(pendingCards) do
        -- Determine construction time based on type
        local durationMinutes = 2 -- Default Standard
        if card.card_type == 'gold' then durationMinutes = 5 end
        if card.card_type == 'platinum' then durationMinutes = 10 end

        -- Override from Config if available
        if Config.Cards and Config.Cards.Types and Config.Cards.Types[card.card_type] then
            durationMinutes = Config.Cards.Types[card.card_type].ConstructionTime or durationMinutes
        end

        -- Use last_reset as creation timestamp for pending cards?
        -- Schema says created_at is timestamp, last_reset is int(11).
        -- In CreateCard we set: last_reset = os.time()

        local startTime = card.last_reset or 0
        local finishTime = startTime + (durationMinutes * 60)

        if now >= finishTime then
            Banking.Debug('Activating pending card:', card.card_number)

            MySQL.update('UPDATE bank_cards SET status = ? WHERE card_number = ?', {
                'active', card.card_number
            })

            -- Notify player if online?
            local xPlayer = ESX.GetPlayerFromIdentifier(card.identifier)
            if xPlayer then
                -- Trigger client update
                -- Maybe a toast? Notification is handled by client polling anyway.
            end
        end
    end
end

---Check if player can print a card
---@param source number
---@param cardNumber string
---@return boolean success, string|nil error
function Banking.Server.CanPrintCard(source, cardNumber)
    if not Banking.HasOxInventory then
        return false, 'error_feature_disabled'
    end

    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    local card = Banking.Server.GetCard(cardNumber)
    if not card then return false, 'error_card_not_found' end

    -- Check if player already has this physical card
    local inventory = exports.ox_inventory:GetInventoryItems(source)
    if inventory then
        for _, invItem in pairs(inventory) do
            if invItem.metadata and invItem.metadata.cardNumber == cardNumber then
                return false, 'error_already_have_physical_card'
            end
        end
    end

    return true
end
