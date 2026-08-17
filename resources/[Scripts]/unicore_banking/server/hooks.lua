-- ============================================================================
-- UniCore Banking - Hook System
-- ============================================================================
-- Pipeline: Before[] → Core Function → After[]
-- Intercept wraps the entire call including Before/After chains.
-- External resources can register hooks via exports.
-- ============================================================================

Banking        = Banking or {}
Banking.Hooks  = Banking.Hooks or {}

local registry = {
    before    = {}, -- [eventName] = { {priority, fn}, ... }
    after     = {}, -- [eventName] = { {priority, fn}, ... }
    intercept = {}, -- [eventName] = fn (only one interceptor per event)
}

-- ============================================================================
-- [1] INTERNAL REGISTRATION
-- ============================================================================

---Register a Before-hook. Return false + reason to cancel the operation.
---@param eventName string
---@param handler fun(ctx: table): boolean?, string?
---@param priority? number Lower = runs first (default: 50)
local function registerBefore(eventName, handler, priority)
    registry.before[eventName] = registry.before[eventName] or {}
    table.insert(registry.before[eventName], { priority = priority or 50, fn = handler })
    table.sort(registry.before[eventName], function(a, b) return a.priority < b.priority end)
end

---Register an After-hook. Result is read-only inside handler.
---@param eventName string
---@param handler fun(ctx: table)
---@param priority? number
local function registerAfter(eventName, handler, priority)
    registry.after[eventName] = registry.after[eventName] or {}
    table.insert(registry.after[eventName], { priority = priority or 50, fn = handler })
    table.sort(registry.after[eventName], function(a, b) return a.priority < b.priority end)
end

---Register a single Intercept-hook that wraps the entire call chain.
---The handler receives (ctx, next) where next() executes Before→Core→After.
---@param eventName string
---@param handler fun(ctx: table, next: fun()): boolean?, string?
local function registerIntercept(eventName, handler)
    if registry.intercept[eventName] then
        Banking.Warn('[Hooks] Overwrote existing interceptor for:', eventName)
    end
    registry.intercept[eventName] = handler
end

-- ============================================================================
-- [2] PIPELINE EXECUTION
-- ============================================================================

---Build a context object for a hook event.
---@param eventName string
---@param data table
---@return table
local function buildCtx(eventName, data)
    return {
        event      = eventName,
        timestamp  = os.time(),
        cancelled  = false,
        cancelReason = nil,
        result     = nil,
        -- caller data
        source        = data.source,
        identifier    = data.identifier,
        accountNumber = data.accountNumber,
        amount        = data.amount,
        caller        = data.caller or 'unicore_banking',
        -- pass-through for custom data
        extra         = data.extra or {}
    }
end

---Run Before-hooks. Returns false + reason if any hook cancels.
---@param ctx table
---@return boolean ok
---@return string? reason
local function runBefore(ctx)
    local hooks = registry.before[ctx.event]
    if not hooks then return true end

    for _, hook in ipairs(hooks) do
        local ok, err = pcall(hook.fn, ctx)
        if not ok then
            Banking.Warn('[Hooks] Before-hook error on', ctx.event, ':', err)
        end
        if ctx.cancelled then
            return false, ctx.cancelReason or 'hook_cancelled'
        end
    end
    return true
end

---Run After-hooks. Errors are caught silently to not block the caller.
---@param ctx table
local function runAfter(ctx)
    local hooks = registry.after[ctx.event]
    if not hooks then return end

    for _, hook in ipairs(hooks) do
        local ok, err = pcall(hook.fn, ctx)
        if not ok then
            Banking.Warn('[Hooks] After-hook error on', ctx.event, ':', err)
        end
    end
end

---Execute the full pipeline for an event.
---Wraps coreFn with Before → Core → After.
---If an interceptor is registered, it takes full control.
---@param eventName string
---@param data table Context data for hooks
---@param coreFn fun(): any The actual operation
---@return boolean ok
---@return any result
---@return string? cancelReason
function Banking.Hooks.Run(eventName, data, coreFn)
    local ctx = buildCtx(eventName, data)

    -- [Intercept] Wraps everything, handler decides when/if to call next()
    if registry.intercept[eventName] then
        local function next()
            local beforeOk, reason = runBefore(ctx)
            if not beforeOk then
                ctx.cancelled = true
                ctx.cancelReason = reason
                return false, nil, reason
            end

            local coreResult = coreFn()
            ctx.result = coreResult

            runAfter(ctx)
            return true, coreResult, nil
        end

        local ok, err = pcall(registry.intercept[eventName], ctx, next)
        if not ok then
            Banking.Warn('[Hooks] Interceptor error on', eventName, ':', err)
            -- Fallthrough: run pipeline without interceptor
        else
            return (not ctx.cancelled), ctx.result, ctx.cancelReason
        end
    end

    -- [Standard Pipeline]
    local beforeOk, reason = runBefore(ctx)
    if not beforeOk then
        return false, nil, reason
    end

    local coreResult = coreFn()
    ctx.result = coreResult

    runAfter(ctx)

    return true, coreResult, nil
end

---Cancel the current pipeline from inside a Before-hook.
---@param ctx table
---@param reason string
function Banking.Hooks.Cancel(ctx, reason)
    ctx.cancelled    = true
    ctx.cancelReason = reason
end

-- ============================================================================
-- [3] PUBLIC API (for internal use and exports)
-- ============================================================================

Banking.Hooks.Before    = registerBefore
Banking.Hooks.After     = registerAfter
Banking.Hooks.Intercept = registerIntercept

-- ============================================================================
-- [4] EXPORTS (for external resources, e.g. unicore_shops, anti-cheat)
-- ============================================================================

---Register a Before-hook from an external resource.
---@param eventName string
---@param handler fun(ctx: table)
---@param priority? number
exports('RegisterHookBefore', function(eventName, handler, priority)
    registerBefore(eventName, handler, priority)
end)

---Register an After-hook from an external resource.
---@param eventName string
---@param handler fun(ctx: table)
---@param priority? number
exports('RegisterHookAfter', function(eventName, handler, priority)
    registerAfter(eventName, handler, priority)
end)

-- ============================================================================
-- [5] BUILT-IN HOOKS (Logging, Fraud, Salary Detection)
-- ============================================================================

-- [AFTER] RemoveMoney → available for external resources via RegisterHookAfter.
-- NOTE: No auto-logging here. WithdrawCash/Transfer/PayWithCard log themselves already.
Banking.Hooks.After('RemoveMoney', function(ctx)
    -- Intentionally empty built-in. External resources can register their own After-hooks.
    -- Example: exports['unicore_banking']:RegisterHookAfter('RemoveMoney', fn)
end, 90)

-- [BEFORE] RemoveMoney → Basic fraud guard
Banking.Hooks.Before('RemoveMoney', function(ctx)
    if not ctx.amount or ctx.amount <= 0 then
        Banking.Hooks.Cancel(ctx, 'invalid_amount')
        return
    end

    -- Sanity cap: single transaction > $10M is suspicious
    if ctx.amount > 10000000 then
        Banking.Warn('[Hooks] Fraud guard triggered for', ctx.identifier, '| Amount:', ctx.amount)
        Banking.Hooks.Cancel(ctx, 'fraud_limit_exceeded')
    end
end, 1) -- priority 1 = runs first

-- [AFTER] AddMoney → Salary detection (replaces debug.getinfo HookPlayer logic)
Banking.Hooks.After('AddMoney', function(ctx)
    if not ctx.result then return end
    if ctx.caller == 'unicore_banking' then return end -- internal, skip

    -- Determine transaction type by caller
    local txType, txDesc
    if string.find(ctx.caller, 'es_extended') or string.find(ctx.caller, 'esx') then
        txType = 'salary'
        txDesc = 'Gehalt / Paycheck'
    elseif string.find(ctx.caller, 'society') or string.find(ctx.caller, 'job') then
        txType = 'salary'
        txDesc = 'Gehalt / Salary'
    else
        txType = 'transfer'
        txDesc = 'External Deposit (' .. ctx.caller .. ')'
    end

    local accounts = Banking.Server.GetAccounts(ctx.identifier)
    local personalAccNum = nil
    if accounts then
        for _, acc in ipairs(accounts) do
            if acc.account_type == 'personal' then
                personalAccNum = acc.account_number
                break
            end
        end
    end

    Banking.Server.LogTransaction({
        to_identifier = ctx.identifier,
        to_account    = personalAccNum,
        amount        = ctx.amount,
        type          = txType,
        description   = txDesc,
        metadata      = json.encode({ caller = ctx.caller })
    })

    Banking.Debug(string.format('✓ [Hook] Salary logged: %s | $%s | %s', txDesc, ctx.amount, ctx.caller))
end, 90)

-- [INTERCEPT] VerifyCardPIN → Brute-force protection with attempt tracking
Banking.Hooks.Intercept('VerifyCardPIN', function(ctx, next)
    local ok, result, reason = next()

    -- If PIN was wrong, the core already incremented failed_attempts in DB.
    -- We add a short server-side delay to slow down brute-force attempts.
    if not result then
        Citizen.Wait(500)
        Banking.Debug('[Hooks] VerifyCardPIN failed for card, added 500ms delay')
    end

    return ok, result, reason
end)

Banking.Info('[Hooks] Hook system initialized with built-in guards.')
