-- ============================================================================
-- UniCore Banking - Shared Initialization
-- ============================================================================

---@class Banking
Banking = {}
Banking.Locale = {}

-- Auto-detect ox_inventory
Banking.UseOxInventory = GetResourceState('ox_inventory') == 'started'
if Banking.UseOxInventory then
    print('^2[Banking] ox_inventory detected! using items for money.^7')
end

-- ============================================================================
-- LOCALE SYSTEM
-- ============================================================================

---Get localized string
---@param key string Locale key
---@param ... any Format arguments
---@return string
function Banking.Locale.Get(key, ...)
    local locale = Config.Locale or 'de'
    
    if not Locales[locale] then
        print('^1[Banking] Locale not found: ' .. locale .. '^7')
        return key
    end
    
    local str = Locales[locale][key]
    if not str then
        print('^3[Banking] Missing locale key: ' .. key .. '^7')
        return key
    end
    
    if ... then
        return string.format(str, ...)
    end
    
    return str
end

---Shorthand for locale
---@param key string
---@param ... any
---@return string
function L(key, ...)
    return Banking.Locale.Get(key, ...)
end

-- ============================================================================
-- UTILITY FUNCTIONS
-- ============================================================================

---Generate unique account number
---@return string
function Banking.GenerateAccountNumber()
    local timestamp = os.time()
    local random = math.random(1000, 9999)
    return string.format('%d%04d', timestamp, random)
end

---Generate card number (16 digits)
---@return string
function Banking.GenerateCardNumber()
    local parts = {}
    for i = 1, 4 do
        parts[i] = string.format('%04d', math.random(0, 9999))
    end
    return table.concat(parts, '')
end

---Generate CVV (3 digits)
---@return string
function Banking.GenerateCVV()
    return string.format('%03d', math.random(0, 999))
end

---Generate expiry date (MM/YY format, 3 years from now)
---@return string
function Banking.GenerateExpiryDate()
    local date = os.date('*t')
    local month = date.month
    local year = (date.year + 3) % 100
    return string.format('%02d/%02d', month, year)
end

---Generate unique transaction ID
---@return string
function Banking.GenerateTransactionID()
    local chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
    local id = 'TXN-'
    for i = 1, 12 do
        local rand = math.random(1, #chars)
        id = id .. chars:sub(rand, rand)
    end
    return id
end

---Format money with currency symbol
---@param amount number
---@return string
function Banking.FormatMoney(amount)
    local currency = Config.Currency or '€'
    local formatted = string.format('%.2f', amount)
    
    -- Add thousand separators
    local k
    while true do
        formatted, k = string.gsub(formatted, '^(-?%d+)(%d%d%d)', '%1,%2')
        if k == 0 then break end
    end
    
    return formatted .. ' ' .. currency
end

---Validate amount
---@param amount number
---@return boolean valid
---@return string|nil error
function Banking.ValidateAmount(amount)
    if type(amount) ~= 'number' or amount ~= amount then
        return false, 'invalid_amount'
    end
    
    if amount <= 0 then
        return false, 'amount_too_low'
    end
    
    if amount > 999999999 then
        return false, 'amount_too_high'
    end
    
    return true
end

---Hash PIN for storage
---@param pin string
---@return string
function Banking.HashPIN(pin)
    if not pin then return nil end
    -- Simple hash for demo, in production use bcrypt or similar
    local hash = 0
    for i = 1, #pin do
        hash = (hash * 31 + string.byte(pin, i)) % 2147483647
    end
    return tostring(hash)
end

---Verify PIN
---@param pin string
---@param hash string
---@return boolean
function Banking.VerifyPIN(pin, hash)
    return Banking.HashPIN(pin) == hash
end

-- ============================================================================
-- DEBUG LOGGING
-- ============================================================================

---Debug print
---@param ... any
function Banking.Debug(...)
    if Config.Debug then
        print('^5[Banking Debug]^7', ...)
    end
end

---Info print
---@param ... any
function Banking.Info(...)
    print('^2[Banking]^7', ...)
end

---Warning print
---@param ... any
function Banking.Warn(...)
    print('^3[Banking Warning]^7', ...)
end

---Error print
---@param ... any
function Banking.Error(...)
    print('^1[Banking Error]^7', ...)
end
