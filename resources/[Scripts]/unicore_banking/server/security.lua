-- ============================================================================
-- UniCore Banking - Security & Anti-Cheat (ESX Refactor)
-- ============================================================================

Banking.Server = Banking.Server or {}
Banking.Server.Security = {}
Banking.RateLimits = Banking.RateLimits or {}

-- ============================================================================
-- VALIDATION
-- ============================================================================

---Validate player source
---@param source number
---@return boolean
function Banking.Server.Security.ValidatePlayer(source)
    if not source or source <= 0 then return false end
    local xPlayer = ESX.GetPlayerFromId(source)
    return xPlayer ~= nil
end

---Validate transaction amount
---@param amount number
---@return boolean valid
---@return string|nil error
function Banking.Server.Security.ValidateTransaction(amount)
    if type(amount) ~= 'number' or amount ~= amount then
        return false, 'invalid_amount'
    end

    if amount <= 0 then
        return false, 'amount_too_low'
    end

    if amount > 999999999 then
        return false, 'amount_too_high'
    end

    -- Suspicious amount checks
    if amount == 999999999 or amount == 99999999 then
        return false, 'error_generic'
    end

    return true
end

-- ============================================================================
-- OWNERSHIP CHECKS
-- ============================================================================

---Validate if an account belongs to the player
---@param source number Player source
---@param accountNumber string Account number
---@return boolean owned
function Banking.Server.Security.ValidateAccountOwnership(source, accountNumber)
    if not accountNumber then return false end
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false end

    -- Load player accounts
    local accounts = Banking.Server.GetAccounts(xPlayer.identifier)
    if not accounts then return false end

    for i = 1, #accounts do
        if accounts[i].account_number == accountNumber then
            return true
        end
    end

    -- Check business permissions if configured
    if Banking.Server.IsBusinessAccount and Banking.Server.IsBusinessAccount(accountNumber) then
        local jobName = xPlayer.job.name
        local societyName = 'society_' .. jobName
        if societyName == accountNumber then
            return true
        end
    end

    return false
end

---Validate if a card belongs to the player
---@param source number Player source
---@param cardNumber string Card number
---@return boolean owned
function Banking.Server.Security.ValidateCardOwnership(source, cardNumber)
    if not cardNumber then return false end
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false end

    local card = Banking.Server.GetCard(cardNumber)
    return card and card.identifier == xPlayer.identifier
end

-- ============================================================================
-- RATE LIMITING & EXPLOIT DETECTION
-- ============================================================================

---Check rate limit for player callbacks
---@param source number Player source
---@return boolean allowed
function Banking.Server.Security.CheckRateLimit(source)
    if not Config.Security.RateLimit.enabled then return true end

    local now = os.time()
    local limit = Banking.RateLimits[source]
    local timeWindow = Config.Security.RateLimit.timeWindow or 10
    local maxRequests = Config.Security.RateLimit.maxRequests or 10

    if not limit then
        Banking.RateLimits[source] = {
            count = 1,
            resetTime = now + timeWindow
        }
        return true
    end

    if now >= limit.resetTime then
        Banking.RateLimits[source] = {
            count = 1,
            resetTime = now + timeWindow
        }
        return true
    end

    limit.count = limit.count + 1
    if limit.count > maxRequests then
        Banking.Warn(('Rate limit exceeded for player %s (Source: %s)'):format(GetPlayerName(source), source))
        return false
    end

    return true
end

---Sanitize text input to prevent SQL Injection or XSS
---@param str string Input text
---@return string sanitized
function Banking.Server.Security.SanitizeString(str)
    if type(str) ~= 'string' then return '' end
    -- Filter typical injection chars and html tags
    local clean = str:gsub('[%<%>%\'%"%;%`]', '')
    return clean
end

---Detect hacks/exploits and apply punishment
---@param source number Player source
---@param reason string Detection reason
---@param target? string Optional target card or account details
function Banking.Server.Security.DetectExploit(source, reason, target)
    local xPlayer = ESX.GetPlayerFromId(source)
    local name = 'Unknown'
    local identifier = 'Unknown'

    if xPlayer then
        identifier = xPlayer.identifier or 'Unknown'
        if xPlayer.getName then
            local status, result = pcall(xPlayer.getName)
            if status then name = result end
        elseif xPlayer.name then
            name = xPlayer.name
        end
    end

    local targetStr = target and (' | Target: %s'):format(tostring(target)) or ''
    Banking.Error(('EXPLOIT DETECTED! Player: %s (%s) | Source: %s | Reason: %s%s'):format(name, identifier, source, reason, targetStr))

    -- Trigger Discord Webhook if configured
    if Config.Security.DiscordWebhook and Config.Security.DiscordWebhook ~= '' then
        local fields = {
            { name = 'Spieler', value = name, inline = true },
            { name = 'Identifier', value = identifier, inline = true },
            { name = 'Source', value = tostring(source), inline = true },
            { name = 'Grund', value = reason, inline = false }
        }
        if target then
            table.insert(fields, { name = 'Ziel (Konto/Karte)', value = tostring(target), inline = false })
        end

        local embed = {
            {
                title = '🚨 UniCore Banking Anti-Cheat Detection',
                color = 16711680, -- Red
                fields = fields,
                timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ')
            }
        }
        PerformHttpRequest(Config.Security.DiscordWebhook, function() end, 'POST', json.encode({ embeds = embed }), { ['Content-Type'] = 'application/json' })
    end

    -- Kick Player
    DropPlayer(source, ('[UniCore Banking AC] Manipulationsversuch erkannt: %s%s'):format(reason, targetStr))
end
