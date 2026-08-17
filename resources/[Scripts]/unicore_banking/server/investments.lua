-- ============================================================================
-- UniCore Banking - Investment System (ESX Refactor)
-- ============================================================================

Banking.Server = Banking.Server or {}
Banking.Server.MarketData = {}

-- ============================================================================
-- MARKET INITIALIZATION
-- ============================================================================

function Banking.Server.InitializeStocks()
    for _, stock in ipairs(Config.Investments.Stocks.companies) do
        -- Use INSERT IGNORE to only insert if not exists (preserves DB prices on restart)
        local supply = math.random(50000, 200000)
        MySQL.insert(
            'INSERT IGNORE INTO bank_market_data (symbol, type, price, available_shares, max_shares) VALUES (?, ?, ?, ?, ?)',
            {
                stock.symbol, 'stock', stock.basePrice, supply, supply
            })
    end

    -- Auto-Migration: Ensure columns exist
    local check = MySQL.query.await("SHOW COLUMNS FROM bank_market_data LIKE 'available_shares'")
    if not check or #check == 0 then
        print('[Banking] Migrating DB: Adding available_shares column...')
        MySQL.query.await("ALTER TABLE bank_market_data ADD COLUMN available_shares INT DEFAULT 100000")
        MySQL.query.await("ALTER TABLE bank_market_data ADD COLUMN max_shares INT DEFAULT 100000")
        print('[Banking] Migration Complete.')
    end

    -- Auto-Migration: History
    local checkHistory = MySQL.query.await("SHOW COLUMNS FROM bank_market_data LIKE 'price_history'")
    if not checkHistory or #checkHistory == 0 then
        print('[Banking] Migrating DB: Adding price_history column...')
        MySQL.query.await("ALTER TABLE bank_market_data ADD COLUMN price_history LONGTEXT")
        print('[Banking] History Migration Complete.')
    end

    -- Randomize defaults if they are still at 100,000 (stock)
    MySQL.query.await(
        'UPDATE bank_market_data SET max_shares = FLOOR(50000 + (RAND() * 150000)), available_shares = max_shares WHERE type = "stock" AND max_shares = 100000')

    Banking.Info('Initialized', #Config.Investments.Stocks.companies, 'stocks')
end

function Banking.Server.InitializeCrypto()
    for _, crypto in ipairs(Config.Investments.Crypto.currencies) do
        -- Use INSERT IGNORE to only insert if not exists
        local supply = math.random(500, 10000) -- Rarer than stocks
        MySQL.insert(
            'INSERT IGNORE INTO bank_market_data (symbol, type, price, available_shares, max_shares) VALUES (?, ?, ?, ?, ?)',
            {
                crypto.symbol, 'crypto', crypto.basePrice, supply, supply
            })
    end

    -- Randomize defaults if they are still at 100,000 (crypto) or 0
    MySQL.query.await(
        'UPDATE bank_market_data SET max_shares = FLOOR(500 + (RAND() * 9500)), available_shares = max_shares WHERE type = "crypto" AND (max_shares = 100000 OR max_shares = 0)')

    Banking.Info('Initialized', #Config.Investments.Crypto.currencies, 'cryptocurrencies')
end

-- ============================================================================
-- MARKET NEWS SYSTEM
-- ============================================================================

Banking.Server.CurrentNews = nil
Banking.Server.NewsNextUpdate = 0

function Banking.Server.TriggerNewsEvent()
    if not Config.MarketNews or not Config.MarketNews.enabled then return end

    local events = Config.MarketNews.events
    if not events or #events == 0 then return end

    -- Pick random event
    local event = events[math.random(1, #events)]
    local duration = (Config.MarketNews.newsDuration or 10) * 60 -- Convert to seconds

    Banking.Server.CurrentNews = {
        headline = event.headline,
        type = event.type,
        symbol = event.symbol,
        impactMin = event.impactMin,
        impactMax = event.impactMax,
        expiresAt = os.time() + duration
    }

    -- Broadcast to all clients (single unified event payload)
    TriggerClientEvent('banking:client:newsUpdate', -1, Banking.Server.CurrentNews)
    TriggerClientEvent('banking:client:updateNews', -1, Banking.Server.CurrentNews)

    Banking.Debug('[Banking-News] Event Triggered: ' .. event.headline)
end

-- ============================================================================
-- PRICE UPDATES
-- ============================================================================

local function GetNewsImpact(symbol, type)
    if Config.MarketNews.enabled == false then return 0 end
    if not Banking.Server.CurrentNews then return 0 end
    if os.time() > Banking.Server.CurrentNews.expiresAt then
        Banking.Server.CurrentNews = nil
        TriggerClientEvent('banking:client:updateNews', -1, nil) -- Clear news
        return 0
    end

    local news = Banking.Server.CurrentNews

    -- Check if news applies to this asset
    local applies = false
    if news.type == 'crash' then
        applies = true
    elseif news.type == 'general' then
        applies = true
    elseif news.type == type then
        if news.symbol then
            if news.symbol == symbol then applies = true end
        else
            applies = true
        end
    end

    if applies then
        -- Return random impact within range
        local range = news.impactMax - news.impactMin
        return news.impactMin + (math.random() * range)
    end

    return 0
end

function Banking.Server.UpdateStockPrices()
    Banking.Debug('[Banking] Starting Stock Price Update...')

    for _, stock in ipairs(Config.Investments.Stocks.companies) do
        local data = MySQL.single.await(
            'SELECT price, available_shares, max_shares, price_history FROM bank_market_data WHERE symbol = ?',
            { stock.symbol })

        if data and data.price then
            local current = tonumber(data.price)
            local available = tonumber(data.available_shares) or 100000
            local max = tonumber(data.max_shares) or 100000

            local volatility = stock.volatility or Config.Investments.Stocks.volatility
            local change = (math.random() - 0.5) * 2 * volatility

            -- Apply News Impact
            local newsImpact = GetNewsImpact(stock.symbol, 'stock')
            change = change + newsImpact

            -- Apply Supply & Demand (Scarcity) Impact
            if max > 0 then
                local utilization = (max - available) / max
                local scarcityImpact = 0

                if utilization > 0.8 then
                    scarcityImpact = 0.005 + (math.random() * 0.015)
                elseif utilization < 0.2 then
                    scarcityImpact = -(math.random() * 0.001)
                end

                change = change + scarcityImpact
            end

            local newPrice = current * (1 + change)

            if newPrice < stock.basePrice * 0.1 then
                newPrice = stock.basePrice * 0.1
            end

            local changePercent = ((newPrice - current) / current) * 100

            -- Update History
            local history = {}
            if data.price_history then
                history = json.decode(data.price_history) or {}
            end

            table.insert(history, { t = os.time(), p = newPrice })

            if #history > 96 then
                local newHistory = {}
                for i = #history - 95, #history do
                    table.insert(newHistory, history[i])
                end
                history = newHistory
            end

            MySQL.update.await(
                'UPDATE bank_market_data SET price = ?, change_percent = ?, price_history = ? WHERE symbol = ?', {
                    newPrice, changePercent, json.encode(history), stock.symbol
                })

            Banking.Debug(string.format('[Banking] Updated %s: %.2f -> %.2f (%.2f%%)', stock.symbol, current, newPrice,
                changePercent))
        else
            Banking.Error('[Banking] Could not fetch price for: ' .. stock.symbol)
        end
    end

    -- Notify all clients
    TriggerClientEvent('banking:client:marketUpdate', -1)
    Banking.Debug('[Banking] Stock Update cycle complete.')

    -- Check Price Alerts
    CreateThread(function()
        Banking.Server.CheckPriceAlerts()
    end)
end

function Banking.Server.UpdateCryptoPrices()
    Banking.Debug('[Banking] Starting Crypto Price Update...')

    for _, crypto in ipairs(Config.Investments.Crypto.currencies) do
        local data = MySQL.single.await(
            'SELECT price, available_shares, max_shares, price_history FROM bank_market_data WHERE symbol = ?',
            { crypto.symbol })

        if data and data.price then
            local current = tonumber(data.price)
            local available = tonumber(data.available_shares) or 10000
            local max = tonumber(data.max_shares) or 10000

            local volatility = crypto.volatility or Config.Investments.Crypto.volatility
            local change = (math.random() - 0.5) * 2 * volatility

            -- Apply News Impact
            local newsImpact = GetNewsImpact(crypto.symbol, 'crypto')
            change = change + newsImpact

            -- Apply Supply & Demand (Scarcity) Impact
            if max > 0 then
                local utilization = (max - available) / max
                local scarcityImpact = 0

                if utilization > 0.8 then
                    -- Crypto scarcity hits HARDER (+1% to +3%)
                    scarcityImpact = 0.01 + (math.random() * 0.02)
                elseif utilization < 0.2 then
                    -- Low demand (Reduced from -1%)
                    scarcityImpact = -(math.random() * 0.002) -- 0% to -0.2%
                end

                change = change + scarcityImpact
            end

            local newPrice = current * (1 + change)

            -- Prevent price from going too low
            if newPrice < crypto.basePrice * 0.01 then
                newPrice = crypto.basePrice * 0.01
            end

            local changePercent = ((newPrice - current) / current) * 100

            -- Update History
            local history = {}
            if data.price_history then
                history = json.decode(data.price_history) or {}
            end

            table.insert(history, { t = os.time(), p = newPrice })

            if #history > 96 then
                local newHistory = {}
                for i = #history - 95, #history do
                    table.insert(newHistory, history[i])
                end
                history = newHistory
            end

            MySQL.update.await(
                'UPDATE bank_market_data SET price = ?, change_percent = ?, price_history = ? WHERE symbol = ?', {
                    newPrice, changePercent, json.encode(history), crypto.symbol
                })

            Banking.Debug(string.format('[Banking] Updated %s: %.2f -> %.2f (%.2f%%)', crypto.symbol, current, newPrice,
                changePercent))
        else
            Banking.Error('[Banking] Could not fetch price for: ' .. crypto.symbol)
        end
    end

    -- Notify all clients
    TriggerClientEvent('banking:client:marketUpdate', -1)
    Banking.Debug('[Banking] Crypto Update cycle complete.')

    -- Check Price Alerts
    CreateThread(function()
        Banking.Server.CheckPriceAlerts()
    end)
end

-- ============================================================================
-- ADMIN COMMANDS
-- ============================================================================

RegisterCommand(Config.Commands.InitMarket.name, function(source, args, rawCommand)
    if source == 0 then return end -- Must be in-game
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    if Config.Commands.InitMarket.adminOnly then
        local isAdmin = IsPlayerAceAllowed(tostring(source), 'unicore_banking.admin')
            or xPlayer.getGroup() == 'admin'
        if not isAdmin then return end
    end

    -- Initialize stocks
    if Config.Investments and Config.Investments.Stocks and Config.Investments.Stocks.enabled then
        Banking.Server.InitializeStocks()
        Banking.Notify(source, {
            title = L('market_init_title'),
            description = L('market_init_stocks'):format(#Config.Investments.Stocks.companies),
            type = 'success'
        })
    end

    -- Initialize crypto
    if Config.Investments and Config.Investments.Crypto and Config.Investments.Crypto.enabled then
        Banking.Server.InitializeCrypto()
        Banking.Notify(source, {
            title = L('market_init_title'),
            description = L('market_init_crypto'):format(#Config.Investments.Crypto.currencies),
            type = 'success'
        })
    end

    Banking.Debug('[Banking] Market data manually initialized by ' .. xPlayer.getName())
end, false)

RegisterCommand(Config.Commands.ForceNews.name, function(source, args, rawCommand)
    if source == 0 then return end
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    if Config.Commands.ForceNews.adminOnly then
        local isAdmin = IsPlayerAceAllowed(tostring(source), 'unicore_banking.admin')
            or xPlayer.getGroup() == 'admin'
        if not isAdmin then return end
    end

    Banking.Server.TriggerNewsEvent()
    Banking.Notify(source, { type = 'success', description = L('news_event_triggered') })
end, false)

RegisterCommand(Config.Commands.TriggerCrash.name, function(source, args, rawCommand)
    if source == 0 then return end
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    if Config.Commands.TriggerCrash.adminOnly then
        local isAdmin = IsPlayerAceAllowed(tostring(source), 'unicore_banking.admin')
            or xPlayer.getGroup() == 'admin'
        if not isAdmin then return end
    end

    -- Find crash event in config
    local crashEvent = nil
    for _, event in ipairs(Config.MarketNews.events) do
        if event.type == 'crash' then
            crashEvent = event
            break
        end
    end

    if not crashEvent then
        Banking.Notify(source, { type = 'error', description = L('crash_event_not_found') })
        return
    end

    local duration = (Config.MarketNews.newsDuration or 10) * 60

    Banking.Server.CurrentNews = {
        headline = crashEvent.headline,
        type = crashEvent.type,
        symbol = crashEvent.symbol,
        impactMin = crashEvent.impactMin,
        impactMax = crashEvent.impactMax,
        expiresAt = os.time() + duration
    }

    TriggerClientEvent('banking:client:newsUpdate', -1, Banking.Server.CurrentNews)
    TriggerClientEvent('banking:client:updateNews', -1, Banking.Server.CurrentNews)

    Banking.Notify(source, { type = 'error', description = L('crash_event_triggered') })
    Banking.Debug('[Banking-News] CRASH Event Triggered by Admin: ' .. xPlayer.getName())
end, false)


-- Export for callbacks
function Banking.Server.GetCurrentNews()
    if Banking.Server.CurrentNews and os.time() > Banking.Server.CurrentNews.expiresAt then
        Banking.Server.CurrentNews = nil
    end
    return Banking.Server.CurrentNews
end

-- ============================================================================
-- PRICE ALERTS
-- ============================================================================

-- R8: CheckPriceAlerts – N+1 Query Fix
-- Statt für jeden Alert einzeln SELECT price abzusetzen,
-- werden alle relevanten Symbole zuerst in einer IN-Query geholt.
function Banking.Server.CheckPriceAlerts()
    local alerts = MySQL.query.await('SELECT * FROM bank_price_alerts WHERE triggered = 0')
    if not alerts or #alerts == 0 then return end

    -- Collect unique symbols
    local symbolSet = {}
    for _, alert in ipairs(alerts) do
        symbolSet[alert.symbol] = true
    end

    local symbols = {}
    for sym in pairs(symbolSet) do
        table.insert(symbols, sym)
    end

    -- Fetch all relevant prices in ONE query
    local placeholders = string.rep('?,', #symbols):sub(1, -2)
    local priceRows = MySQL.query.await(
        'SELECT symbol, price FROM bank_market_data WHERE symbol IN (' .. placeholders .. ')',
        symbols
    )

    -- Build symbol -> price map
    local priceMap = {}
    if priceRows then
        for _, row in ipairs(priceRows) do
            priceMap[row.symbol] = tonumber(row.price)
        end
    end

    -- Check each alert against the cached prices
    for _, alert in ipairs(alerts) do
        local price = priceMap[alert.symbol]

        if price then
            local shouldTrigger = false
            if alert.type == 'above' and price >= alert.target_price then
                shouldTrigger = true
            elseif alert.type == 'below' and price <= alert.target_price then
                shouldTrigger = true
            end

            if shouldTrigger then
                MySQL.update('UPDATE bank_price_alerts SET triggered = 1 WHERE id = ?', { alert.id })

                -- Notify player if online (R7: lokalisierter Text)
                local xPlayer = ESX.GetPlayerFromIdentifier(alert.identifier)
                if xPlayer then
                    Banking.Notify(xPlayer.source, {
                        title = string.format('%s: %s', L('price_alert_title') or 'Preis-Alarm', alert.symbol),
                        description = string.format(
                            L('price_alert_desc') or 'Ziel €%s erreicht! (Aktuell: €%s)',
                            alert.target_price, string.format('%.2f', price)
                        ),
                        type = 'inform',
                        icon = 'bell'
                    })
                end
            end
        end
    end
end

-- ============================================================================
-- DIVIDENDS SYSTEM
-- ============================================================================

-- R9: ProcessDividends – Preise vorher in einer Query cachen
function Banking.Server.ProcessDividends()
    local allInvestments = MySQL.query.await('SELECT * FROM bank_investments WHERE type = "stock" AND quantity >= ?', {
        Config.Dividends.minShares or 10
    })

    if not allInvestments or #allInvestments == 0 then return end

    -- Collect unique symbols vom vorhandenen Investments
    local symbolSet = {}
    for _, inv in ipairs(allInvestments) do
        symbolSet[inv.symbol] = true
    end
    local symbols = {}
    for sym in pairs(symbolSet) do
        table.insert(symbols, sym)
    end

    -- Alle Preise in EINER Query holen (statt N einzelne Queries)
    local placeholders = string.rep('?,', #symbols):sub(1, -2)
    local priceRows = MySQL.query.await(
        'SELECT symbol, price FROM bank_market_data WHERE symbol IN (' .. placeholders .. ')',
        symbols
    )

    local priceMap = {}
    if priceRows then
        for _, row in ipairs(priceRows) do
            priceMap[row.symbol] = tonumber(row.price)
        end
    end

    local payoutCount = 0
    local totalPayout = 0

    for _, invest in ipairs(allInvestments) do
        local currentPrice = priceMap[invest.symbol]

        if currentPrice then
            local value    = invest.quantity * currentPrice
            local dividend = value * (Config.Dividends.percentage or 0.001)

            if dividend > 0.01 then
                -- DB update (works for both online and offline)
                MySQL.update(
                    'UPDATE bank_accounts SET balance = balance + ? WHERE identifier = ? AND account_type = "personal"',
                    { dividend, invest.identifier })

                -- Log transaction
                Banking.Server.LogTransaction({
                    to_identifier = invest.identifier,
                    amount = dividend,
                    type = 'dividend',
                    description = 'Dividend Payout: ' .. invest.symbol,
                    metadata = json.encode({ symbol = invest.symbol, price = currentPrice })
                })

                payoutCount = payoutCount + 1
                totalPayout = totalPayout + dividend

                -- Notify if online + ESX sync
                local xPlayer = ESX.GetPlayerFromIdentifier(invest.identifier)
                if xPlayer then
                    -- Sync ESX bank balance with DB update
                    xPlayer.addAccountMoney('bank', dividend)
                    Banking.Notify(xPlayer.source, {
                        title = L('dividend_received') or 'Dividende Erhalten',
                        description = ('Du hast €%s Dividende für %s erhalten.'):format(
                            string.format('%.2f', dividend), invest.symbol),
                        type = 'success',
                        icon = 'chart-line'
                    })
                end
            end
        end
    end

    if payoutCount > 0 then
        Banking.Debug(('[Banking] Processed Dividends: Paid €%.2f to %d investors'):format(totalPayout, payoutCount))
    end
end
