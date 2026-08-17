-- ============================================================================
-- UniCore Banking - Loan System (ESX Refactor)
-- ============================================================================

Banking.Server = Banking.Server or {}

-- ============================================================================
-- CREDIT SCORE
-- ============================================================================

---Calculate player's credit score based on history (ULTRA-STRICT)
---@param identifier string
---@return number score (300-850)
---@return table breakdown
function Banking.Server.CalculateCreditScore(identifier)
    local cfg = Config.Loans.ScoreWeights

    -- Start with LOW base score (new players can't get loans!)
    local score = Config.Loans.StartingScore or 400

    local breakdown = {
        base = score,
        completed = 0,
        wealth = 0,
        noMissed = 0,
        longHistory = 0,
        activeLoans = 0,
        defaults = 0,
        missedPayments = 0,
        recentApps = 0,
        debtRatio = 0,
        spam = 0,
        lowWealth = 0
    }

    -- Check if player is online for wealth
    local xPlayer = ESX.GetPlayerFromIdentifier(identifier)

    -- ========================================================================
    -- KICK OFF ALL DB QUERIES IN PARALLEL (Performance: ~7 queries at once)
    -- ========================================================================

    -- Wealth query only needed for offline players
    local totalWealth = 0
    if xPlayer then
        totalWealth = xPlayer.getAccount('bank').money + xPlayer.getMoney()
    else
        totalWealth = tonumber(MySQL.scalar.await([[
            SELECT COALESCE(SUM(balance), 0) FROM bank_accounts
            WHERE identifier = ? AND account_type = 'personal' AND status = 'active'
        ]], { identifier })) or 0
    end

    -- [SERVER] Fetch loan metrics synchronously
    local completedLoans = tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM bank_loans WHERE identifier = ? AND status = ?', { identifier, 'paid' })) or 0
    local totalMissed    = tonumber(MySQL.scalar.await('SELECT SUM(missed_payments) FROM bank_loans WHERE identifier = ?', { identifier })) or 0
    local activeLoans    = tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM bank_loans WHERE identifier = ? AND status = ?', { identifier, 'active' })) or 0
    local defaults       = tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM bank_loans WHERE identifier = ? AND status = ?', { identifier, 'defaulted' })) or 0
    local recentApps     = tonumber(MySQL.scalar.await([[
        SELECT COUNT(*) FROM bank_loan_applications
        WHERE identifier = ?
        AND created_at > (NOW() - INTERVAL 7 DAY)
    ]], { identifier })) or 0
    local totalDebt      = tonumber(MySQL.scalar.await('SELECT SUM(remaining_amount) FROM bank_loans WHERE identifier = ? AND status = ?', { identifier, 'active' })) or 0
    local appsLast24h    = tonumber(MySQL.scalar.await([[
        SELECT COUNT(*) FROM bank_loan_applications
        WHERE identifier = ?
        AND created_at > (NOW() - INTERVAL 24 HOUR)
    ]], { identifier })) or 0

    -- ========================================================================
    -- POSITIVE FACTORS
    -- ========================================================================

    -- 1. Completed Loans Bonus
    local completedBonus = math.min(completedLoans * cfg.completedLoanBonus, cfg.maxCompletedBonus)
    breakdown.completed  = completedBonus
    score                = score + completedBonus

    -- 2. Wealth Bonuses (Total = Bank + Cash) - 7 Tiers
    if totalWealth > 1000000 then
        breakdown.wealth = cfg.wealth1m
        score = score + cfg.wealth1m
    elseif totalWealth > 500000 then
        breakdown.wealth = cfg.wealth500k
        score = score + cfg.wealth500k
    elseif totalWealth > 250000 then
        breakdown.wealth = cfg.wealth250k
        score = score + cfg.wealth250k
    elseif totalWealth > 100000 then
        breakdown.wealth = cfg.wealth100k
        score = score + cfg.wealth100k
    elseif totalWealth > 50000 then
        breakdown.wealth = cfg.wealth50k
        score = score + cfg.wealth50k
    elseif totalWealth > 25000 then
        breakdown.wealth = cfg.wealth25k
        score = score + cfg.wealth25k
    elseif totalWealth > 10000 then
        breakdown.wealth = cfg.wealth10k
        score = score + cfg.wealth10k
    end

    -- 3. Job Bonus / Unemployment Penalty (only for online players)
    if xPlayer then
        local jobName = xPlayer.job.name
        if jobName == 'unemployed' then
            breakdown.jobBonus = -cfg.unemploymentPenalty
            score = score - cfg.unemploymentPenalty
        elseif cfg.jobBonuses and cfg.jobBonuses[jobName] then
            breakdown.jobBonus = cfg.jobBonuses[jobName]
            score = score + cfg.jobBonuses[jobName]
        else
            breakdown.jobBonus = 0
        end
    else
        -- Offline: neutral
        breakdown.jobBonus = 0
    end

    -- 4. No Missed Payments Bonus
    if totalMissed == 0 and completedLoans > 0 then
        breakdown.noMissed = cfg.noMissedPaymentsBonus
        score = score + cfg.noMissedPaymentsBonus
    end

    -- 5. Long History Bonus
    if completedLoans > 5 then
        breakdown.longHistory = cfg.longHistoryBonus
        score = score + cfg.longHistoryBonus
    end

    -- ========================================================================
    -- NEGATIVE FACTORS
    -- ========================================================================

    -- 6. Active Loans Penalty
    local activePenalty = activeLoans * cfg.activeLoanPenalty
    breakdown.activeLoans = -activePenalty
    score = score - activePenalty

    -- 7. Defaults Penalty
    local defaultPenalty = defaults * cfg.defaultPenalty
    breakdown.defaults = -defaultPenalty
    score = score - defaultPenalty

    -- 8. Missed Payments Penalty
    local missedPenalty = totalMissed * cfg.missedPaymentPenalty
    breakdown.missedPayments = -missedPenalty
    score = score - missedPenalty

    -- 9. Recent Applications Penalty (last 7 days)
    local appPenalty = recentApps * cfg.recentApplicationPenalty
    breakdown.recentApps = -appPenalty
    score = score - appPenalty

    -- 10. Debt > Wealth Penalty (CRITICAL!)
    totalDebt = tonumber(totalDebt) or 0
    if totalDebt > totalWealth then
        breakdown.debtRatio = -cfg.debtOverWealthPenalty
        score = score - cfg.debtOverWealthPenalty
    end

    -- 11. Spam Penalty (>1 application in 24h)
    if appsLast24h > 1 then
        breakdown.spam = -cfg.spamPenalty
        score = score - cfg.spamPenalty
    end

    -- 12. Low Wealth Penalty
    if totalWealth < 5000 then
        breakdown.lowWealth = -cfg.lowWealthPenalty
        score = score - cfg.lowWealthPenalty
    end

    -- ========================================================================
    -- CLAMP SCORE
    -- ========================================================================

    if score > 850 then score = 850 end
    if score < 300 then score = 300 end

    -- ========================================================================
    -- MAP KEYS FOR NUI (UI expects snake_case)
    -- ========================================================================
    breakdown.wealth_bonus_score = breakdown.wealth
    breakdown.job_bonus_score = breakdown.jobBonus

    -- Calculate a simplified "History Score" for the NUI View (0-100 scale)
    local hScore = 70
    hScore = hScore + (breakdown.completed / 5)
    if breakdown.noMissed > 0 then hScore = hScore + 15 end
    if breakdown.longHistory > 0 then hScore = hScore + 10 end

    hScore = hScore + (breakdown.missedPayments)
    hScore = hScore + (breakdown.defaults)

    if hScore > 100 then hScore = 100 end
    if hScore < 0 then hScore = 0 end
    breakdown.payment_history_score = math.floor(hScore)

    return math.floor(score), breakdown
end

---Generate loan offers based on credit score (EXACT CALCULATION)
---@param identifier string
---@param optionalScore number|nil
---@return table offers
function Banking.Server.GetLoanOffers(identifier, optionalScore)
    local score = optionalScore
    if not score then
        score = Banking.Server.CalculateCreditScore(identifier)
    end

    local offers = {}
    local cfg = Config.Loans

    -- BLOCK if score below minimum
    if score < cfg.MinimumScore then
        return {} -- NO LOANS!
    end

    -- ========================================================================
    -- EXACT SCORE-BASED CALCULATION
    -- ========================================================================

    -- Formula: (score - 450) * 1250 = max loan amount
    -- Score 450 = 0€
    -- Score 500 = 62,500€
    -- Score 600 = 187,500€
    -- Score 700 = 312,500€
    -- Score 850 = 500,000€

    local maxAmount = math.floor((score - cfg.MinimumScore) * cfg.AmountPerScorePoint)

    -- Reduce by active debt
    local activeDebt = MySQL.scalar.await([[
        SELECT SUM(remaining_amount) FROM bank_loans
        WHERE identifier = ? AND status = 'active'
    ]], { identifier }) or 0

    maxAmount = maxAmount - activeDebt

    -- Check if enough available
    if maxAmount < cfg.MinLoanAmount then
        return {} -- Not enough credit available
    end

    -- Cap at absolute maximum
    if maxAmount > cfg.MaxLoanAmount then
        maxAmount = cfg.MaxLoanAmount
    end

    -- ========================================================================
    -- INTEREST RATE CALCULATION (Score-Based)
    -- ========================================================================

    -- Formula: maxRate - ((score - minScore) / scoreRange) * rateRange
    -- Score 450: 15%
    -- Score 650: 9.5%
    -- Score 850: 4%

    local rateConfig = cfg.InterestRates
    local rateRange = rateConfig.maxRate - rateConfig.minRate
    local interestRate = rateConfig.maxRate - ((score - cfg.MinimumScore) / rateConfig.scoreRange) * rateRange

    -- Clamp
    if interestRate < rateConfig.minRate then interestRate = rateConfig.minRate end
    if interestRate > rateConfig.maxRate then interestRate = rateConfig.maxRate end

    -- ========================================================================
    -- GENERATE OFFERS (Percentages of maxAmount)
    -- ========================================================================

    local function round(num)
        return math.floor(num * 100 + 0.5) / 100
    end

    local function createOffer(id, labelKey, term)
        local offerCfg = cfg.OfferPercentages[id]
        if not offerCfg then return end

        local amount = math.floor(maxAmount * offerCfg.percent)

        -- Skip if too small
        if amount < cfg.MinLoanAmount then
            return
        end

        -- Get term days
        local termDays = cfg.Terms[term] or 7
        local weeks = math.ceil(termDays / 7)

        -- Apply Modifier to Rate
        local finalRate = interestRate + (offerCfg.rateModifier or 0)
        -- Clamp again just in case modifier pushes it weirdly (optional, but good practice)
        if finalRate < 0.01 then finalRate = 0.01 end

        local totalWithInterest = round(amount * (1 + finalRate))
        local weeklyPayment = round(totalWithInterest / weeks)
        local fee = round(amount * 0.02) -- 2% origination fee

        table.insert(offers, {
            id = id,
            label = offerCfg.label or labelKey,
            amount = amount,
            term = term,
            interestRate = finalRate,
            weeklyPayment = weeklyPayment,
            fee = fee,
            requiredScore = cfg.MinimumScore
        })
    end

    -- Create offers based on percentages
    createOffer('micro', 'Micro Loan', 'short')
    createOffer('personal', 'Personal Loan', 'medium')
    createOffer('business', 'Business Loan', 'long')
    createOffer('enterprise', 'Enterprise Loan', 'long')

    return offers
end

-- ============================================================================
-- LOAN APPLICATION
-- ============================================================================

-- Rate limiting table
Banking.ProcessingLoans = {}

---Apply for a loan
---@param source number
---@param amount number
---@param term string 'short', 'medium', 'long'
---@param loanType string|nil 'micro', 'personal', 'business', 'enterprise'
---@return boolean success
---@return string|nil error
function Banking.Server.ApplyForLoan(source, amount, term, loanType)
    if not Config.Loans.Enabled then return false, 'error_generic' end

    -- Rate limit check (Mutex)
    if Banking.ProcessingLoans[source] and (os.time() - Banking.ProcessingLoans[source]) < 2 then
        -- print('[Banking Security] Rejected double loan application from source '..source)
        return false, 'error_cooldown'
    end
    Banking.ProcessingLoans[source] = os.time()

    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    -- Validate amount (strict check for AC kick)
    amount = tonumber(amount) or 0
    local minLoan = Config.Loans.MinAmount or 1000
    local maxLoan = Config.Loans.MaxLoanAmount or 500000

    if amount < 0 or amount > maxLoan * 2 then
        Banking.Server.Security.DetectExploit(source, 'Tried to apply for an invalid loan amount', ('Amount: %s'):format(amount))
        return false, 'error_invalid_amount'
    end

    if amount < minLoan or amount > maxLoan then
        return false, 'error_invalid_amount'
    end

    -- Validate term (strict check for AC kick)
    local termDays = Config.Loans.Terms[term]
    if not termDays then
        Banking.Server.Security.DetectExploit(source, 'Tried to apply for a loan with an invalid term', ('Term: %s'):format(tostring(term)))
        return false, 'error_generic'
    end

    -- Validate Loan Type (default to personal if missing)
    loanType = loanType or 'personal'
    local offerCfg = Config.Loans.OfferPercentages[loanType]
    if not offerCfg then
        Banking.Server.Security.DetectExploit(source, 'Tried to apply for a loan with an invalid loan type', ('Type: %s'):format(tostring(loanType)))
        return false, 'error_invalid_loan_type'
    end

    -- ========================================================================
    -- ULTRA-STRICT TIME-BASED LIMITS
    -- ========================================================================

    -- 1. CHECK: 24 HOUR LIMIT (Only 1 loan per day!)
    -- Excluding Emergency Loans (identified by unique interest rate)
    local emergencyRate = Config.Loans.EmergencyLoan.InterestRate or 0.25

    local loansLast24h = MySQL.scalar.await([[
        SELECT COUNT(*) FROM bank_loans
        WHERE identifier = ?
        AND created_at > (NOW() - INTERVAL 24 HOUR)
        AND status != 'denied'
        AND interest_rate != ?
    ]], { xPlayer.identifier, emergencyRate }) or 0

    if loansLast24h >= Config.Loans.DailyLimit then
        -- Log denied application
        MySQL.insert.await([[
            INSERT INTO bank_loan_applications
            (identifier, amount, term, approved, denied_reason, credit_score, created_at)
            VALUES (?, ?, ?, FALSE, 'daily_limit', ?, NOW())
        ]], { xPlayer.identifier, amount, term, 0 })

        return false, 'error_daily_limit'
    end

    -- 2. CHECK: 7 DAY LIMIT (Max 2 active loans per week)
    local loansLast7d = MySQL.scalar.await([[
        SELECT COUNT(*) FROM bank_loans
        WHERE identifier = ?
        AND created_at > (NOW() - INTERVAL 7 DAY)
        AND status = 'active'
    ]], { xPlayer.identifier }) or 0

    if loansLast7d >= Config.Loans.WeeklyLimit then
        -- Log denied application
        MySQL.insert.await([[
            INSERT INTO bank_loan_applications
            (identifier, amount, term, approved, denied_reason, credit_score, created_at)
            VALUES (?, ?, ?, FALSE, 'weekly_limit', ?, NOW())
        ]], { xPlayer.identifier, amount, term, 0 })

        return false, 'error_weekly_limit'
    end

    -- 3. CHECK: Max active loans
    local activeLoans = MySQL.scalar.await([[
        SELECT COUNT(*) FROM bank_loans
        WHERE identifier = ? AND status = 'active'
    ]], { xPlayer.identifier }) or 0

    if activeLoans >= Config.Loans.MaxActiveLoans then
        -- Log denied application
        MySQL.insert.await([[
            INSERT INTO bank_loan_applications
            (identifier, amount, term, approved, denied_reason, credit_score, created_at)
            VALUES (?, ?, ?, FALSE, 'max_active', ?, NOW())
        ]], { xPlayer.identifier, amount, term, 0 })

        return false, 'error_max_loans'
    end

    -- ========================================================================
    -- CREDIT SCORE CHECK & LOAN CALCULATION
    -- ========================================================================

    local creditScore = Banking.Server.CalculateCreditScore(xPlayer.identifier)

    -- BLOCK if score too low
    if creditScore < Config.Loans.MinimumScore then
        -- Log denied application
        MySQL.insert.await([[
            INSERT INTO bank_loan_applications
            (identifier, amount, term, approved, denied_reason, credit_score, created_at)
            VALUES (?, ?, ?, FALSE, 'low_score', ?, NOW())
        ]], { xPlayer.identifier, amount, term, creditScore })

        return false, 'error_low_credit_score'
    end

    -- Calculate max available amount (same logic as GetLoanOffers)
    local maxAmount = math.floor((creditScore - Config.Loans.MinimumScore) * Config.Loans.AmountPerScorePoint)

    -- Reduce by active debt
    local activeDebt = MySQL.scalar.await([[
        SELECT SUM(remaining_amount) FROM bank_loans
        WHERE identifier = ? AND status = 'active'
    ]], { xPlayer.identifier }) or 0

    maxAmount = maxAmount - activeDebt

    -- Cap at absolute maximum
    if maxAmount > Config.Loans.MaxLoanAmount then
        maxAmount = Config.Loans.MaxLoanAmount
    end

    -- Check if requested amount is within limit
    if amount > maxAmount then
        -- Log denied application
        MySQL.insert.await([[
            INSERT INTO bank_loan_applications
            (identifier, amount, term, approved, denied_reason, credit_score, created_at)
            VALUES (?, ?, ?, FALSE, 'amount_too_high', ?, NOW())
        ]], { xPlayer.identifier, amount, term, creditScore })

        return false, 'error_amount_too_high'
    end

    -- Calculate interest rate (BASE SCORE RATE)
    local rateConfig = Config.Loans.InterestRates
    local rateRange = rateConfig.maxRate - rateConfig.minRate
    local baseInterestRate = rateConfig.maxRate -
        ((creditScore - Config.Loans.MinimumScore) / rateConfig.scoreRange) * rateRange

    -- Apply Modifier based on Loan Type
    local interestRate = baseInterestRate + (offerCfg.rateModifier or 0)

    -- Clamp
    if interestRate < 0.01 then interestRate = 0.01 end
    if interestRate > rateConfig.maxRate + 0.10 then interestRate = rateConfig.maxRate + 0.10 end -- Allow it to go higher for Micro loans

    -- Round helper
    local function round(num)
        return math.floor(num * 100 + 0.5) / 100
    end

    -- Calculate loan details
    local fee = round(amount * 0.02) -- 2% origination fee
    local totalAmount = round(amount * (1 + interestRate))
    local weeks = math.ceil(termDays / 7)
    local paymentAmount = round(totalAmount / weeks)
    local nextPayment = os.time() + (7 * 24 * 60 * 60) -- 1 week from now

    -- ========================================================================
    -- APPROVAL TIME (30-120 MINUTES, Score-Based)
    -- ========================================================================

    local approvalCfg = Config.Loans.ApprovalTime

    -- Base: 30 minutes + 0.1 min per 1k
    local approvalMinutes = approvalCfg.baseMinutes + (amount / 1000) * approvalCfg.perThousand

    -- Score factor (lower score = longer wait)
    if approvalCfg.scoreFactor then
        local scoreFactor = 1 + ((approvalCfg.scoreReference - creditScore) / 200)
        if scoreFactor < 0.5 then scoreFactor = 0.5 end
        if scoreFactor > 2 then scoreFactor = 2 end

        approvalMinutes = approvalMinutes * scoreFactor
    end

    -- Clamp
    if approvalMinutes < approvalCfg.minMinutes then approvalMinutes = approvalCfg.minMinutes end
    if approvalMinutes > approvalCfg.maxMinutes then approvalMinutes = approvalCfg.maxMinutes end

    approvalMinutes = math.floor(approvalMinutes)
    local approvalTime = os.time() + (approvalMinutes * 60)

    -- ========================================================================
    -- CREATE PENDING LOAN
    -- ========================================================================

    local success = MySQL.insert.await([[
        INSERT INTO bank_loans (identifier, loan_amount, remaining_amount, interest_rate, term_days, payment_amount, payment_interval, next_payment, status, approval_time, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?, NOW())
    ]], {
        xPlayer.identifier,
        amount,
        totalAmount,
        interestRate,
        termDays,
        paymentAmount,
        'weekly',
        nextPayment,
        approvalTime
    })

    if success then
        -- Log APPROVED application
        MySQL.insert.await([[
            INSERT INTO bank_loan_applications
            (identifier, amount, term, approved, denied_reason, credit_score, created_at)
            VALUES (?, ?, ?, TRUE, NULL, ?, NOW())
        ]], { xPlayer.identifier, amount, term, creditScore })

        -- Notification über Genehmigungszeit (lokalisiert)
        Banking.Notify(source, {
            title = L('loan_submitted'),
            description = string.format('%s. %s %d Min.',
                Banking.FormatMoney(amount), L('loan_approval_time'), approvalMinutes),
            type = 'info'
        })

        Banking.Info('Loan approved:', xPlayer.identifier, Banking.FormatMoney(amount))
        return true
    end

    return false, 'error_generic'
end

---Pay a specific amount towards a loan manually
---@param source number
---@param loanId number
---@param amount number
---@return boolean success
---@return string|nil error
function Banking.Server.PayLoan(source, loanId, amount)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    local loan = MySQL.single.await('SELECT * FROM bank_loans WHERE id = ? AND identifier = ?', {
        loanId, xPlayer.identifier
    })

    if not loan or loan.status ~= 'active' then
        return false, 'error_generic'
    end

    -- [Fix] DECIMAL fields from oxmysql may return as strings
    loan.remaining_amount = tonumber(loan.remaining_amount) or 0
    loan.payment_amount   = tonumber(loan.payment_amount)   or 0
    loan.loan_amount      = tonumber(loan.loan_amount)      or 0

    -- Validate and sanitize amount
    amount = tonumber(amount) or 0
    if amount < 1 then return false, 'error_invalid_amount' end
    -- Cap at remaining balance
    if amount > loan.remaining_amount then
        amount = loan.remaining_amount
    end

    if xPlayer.getAccount('bank').money < amount then
        return false, 'error_insufficient_funds'
    end

    -- Process payment
    xPlayer.removeAccountMoney('bank', amount)
    -- TODO: Reason logging supported in ESX?

    local newRemaining = loan.remaining_amount - amount
    local status = 'active'

    if newRemaining <= 0 then
        status = 'paid'
        newRemaining = 0

        TriggerClientEvent('ox_lib:notify', source, {
            title = L('success'),
            description = L('notif_loan_paid'),
            type = 'success'
        })
    end

    MySQL.update('UPDATE bank_loans SET remaining_amount = ?, status = ? WHERE id = ?', {
        newRemaining, status, loanId
    })

    Banking.Server.LogTransaction({
        from_identifier = xPlayer.identifier,
        amount = amount,
        type = 'loan_payment',
        description = 'Manual Loan Payment #' .. loanId
    })

    return true
end

-- ============================================================================
-- LOAN PAYMENTS
-- ============================================================================

---Process loan payments (automatic)
function Banking.Server.ProcessLoanPayments()
    local now = os.time()

    local loans = MySQL.query.await('SELECT * FROM bank_loans WHERE status = ? AND next_payment <= ?', {
        'active', now
    })

    for _, loan in ipairs(loans or {}) do
        -- [Fix] DECIMAL fields from oxmysql may return as strings
        loan.remaining_amount = tonumber(loan.remaining_amount) or 0
        loan.payment_amount   = tonumber(loan.payment_amount)   or 0

        local xPlayer = ESX.GetPlayerFromIdentifier(loan.identifier)

        if xPlayer then
            -- Try to deduct payment
            if xPlayer.getAccount('bank').money >= loan.payment_amount then
                xPlayer.removeAccountMoney('bank', loan.payment_amount)

                local newRemaining = loan.remaining_amount - loan.payment_amount

                if newRemaining <= 0 then
                    -- Loan paid off
                    MySQL.update('UPDATE bank_loans SET status = ?, remaining_amount = 0, paid_at = NOW() WHERE id = ?',
                        {
                            'paid', loan.id
                        })

                    TriggerClientEvent('ox_lib:notify', xPlayer.source, {
                        title = L('success'),
                        description = L('notif_loan_paid'),
                        type = 'success'
                    })
                else
                    -- Update loan and reset warning flag
                    local nextPayment = now + (7 * 24 * 60 * 60)
                    MySQL.update(
                        'UPDATE bank_loans SET remaining_amount = ?, next_payment = ?, missed_payments = 0, warning_sent = 0 WHERE id = ?',
                        {
                            newRemaining, nextPayment, loan.id
                        })

                    -- Notify if auto-pay
                    if loan.auto_pay == 1 then
                        TriggerClientEvent('ox_lib:notify', xPlayer.source, {
                            title = L('auto_pay_success'),
                            description = Banking.FormatMoney(loan.payment_amount) .. ' abgebucht',
                            type = 'success'
                        })
                    end
                end

                -- Log transaction
                Banking.Server.LogTransaction({
                    from_identifier = loan.identifier,
                    amount = loan.payment_amount,
                    type = 'loan_payment',
                    description = 'Loan payment'
                })
            else
                -- Missed payment
                local missedPayments = loan.missed_payments + 1

                if missedPayments >= Config.Loans.MaxMissedPayments then
                    -- Default loan
                    MySQL.update('UPDATE bank_loans SET status = ?, missed_payments = ? WHERE id = ?', {
                        'defaulted', missedPayments, loan.id
                    })

                    Banking.Warn('Loan defaulted:', loan.identifier)
                else
                    -- Increment missed payments and add late fee
                    local lateFee = math.floor((loan.payment_amount * Config.Loans.LateFee) * 100 + 0.5) / 100
                    local newRemaining = math.floor((loan.remaining_amount + lateFee) * 100 + 0.5) / 100
                    local nextPayment = now + (7 * 24 * 60 * 60)

                    MySQL.update(
                        'UPDATE bank_loans SET missed_payments = ?, remaining_amount = ?, next_payment = ? WHERE id = ?',
                        {
                            missedPayments, newRemaining, nextPayment, loan.id
                        })
                end
            end
        end
    end
end

-- Callbacks removed (moved to server/callbacks.lua)

-- ============================================================================
-- AUTO-PAY SYSTEM
-- ============================================================================

---Toggle auto-pay for a loan
---@param source number
---@param loanId number
---@param enabled boolean
---@return boolean success
---@return string|nil error
function Banking.Server.ToggleAutoPay(source, loanId, enabled)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    -- Verify loan belongs to player
    local loan = MySQL.single.await('SELECT * FROM bank_loans WHERE id = ? AND identifier = ?', {
        loanId, xPlayer.identifier
    })

    if not loan then
        return false, 'error_generic'
    end

    if loan.status ~= 'active' then
        return false, 'error_generic'
    end

    -- Update auto_pay status
    MySQL.update('UPDATE bank_loans SET auto_pay = ? WHERE id = ?', {
        enabled and 1 or 0, loanId
    })

    Banking.Info('Auto-Pay toggled:', xPlayer.identifier, 'Loan #' .. loanId, enabled and 'ON' or 'OFF')

    return true
end

---Check for loans that need auto-pay warnings (24h before payment)
function Banking.Server.CheckAutoPayWarnings()
    local now = os.time()
    local tomorrow = now + (24 * 60 * 60)

    -- Find loans with auto-pay enabled, payment due tomorrow, and warning not sent
    local loans = MySQL.query.await([[
        SELECT l.*, l.id as loan_id
        FROM bank_loans l
        WHERE l.auto_pay = 1
        AND l.status = 'active'
        AND l.next_payment <= ?
        AND l.next_payment > ?
        AND l.warning_sent = 0
    ]], { tomorrow, now })

    if not loans then return end

    for _, loan in ipairs(loans) do
        local xPlayer = ESX.GetPlayerFromIdentifier(loan.identifier)

        if xPlayer then
            local balance = xPlayer.getAccount('bank').money

            -- Check if balance is insufficient
            if balance < loan.payment_amount then
                -- Send warning notification
                local source = xPlayer.source
                if source then
                    TriggerClientEvent('ox_lib:notify', source, {
                        title = Locales[Config.Locale]['auto_pay_warning'],
                        description = Locales[Config.Locale]['auto_pay_warning_desc'],
                        type = 'warning',
                        duration = 15000
                    })
                end

                -- Mark warning as sent
                MySQL.update('UPDATE bank_loans SET warning_sent = 1 WHERE id = ?', { loan.loan_id })

                Banking.Warn('Auto-Pay Warning sent:', loan.identifier, 'Loan #' .. loan.loan_id, 'Balance:' .. balance,
                    'Required:' .. loan.payment_amount)
            end
        end
    end
end

-- Reset warning_sent flag after successful payment
CreateThread(function()
    while true do
        Wait(60 * 60 * 1000) -- Check every hour
        Banking.Server.CheckAutoPayWarnings()
    end
end)

-- ============================================================================
-- EMERGENCY LOAN SYSTEM
-- ============================================================================

---Get emergency loan offer with cooldown check
---@param source number
---@return table|nil offer
---@return number|nil cooldownRemaining
function Banking.Server.GetEmergencyLoanOffer(source)
    if not Config.Loans.EmergencyLoan.Enabled then
        return nil, nil
    end

    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return nil, nil end

    -- Check cooldown
    local cooldownData = MySQL.single.await('SELECT last_loan_date FROM bank_emergency_loans WHERE identifier = ?', {
        xPlayer.identifier
    })

    local now = os.time()
    local cooldownRemaining = 0

    if cooldownData then
        local timeSince = now - cooldownData.last_loan_date
        local cooldownSeconds = (Config.Loans.EmergencyLoan.CooldownDays or 7) * 24 * 60 * 60
        if timeSince < cooldownSeconds then
            cooldownRemaining = cooldownSeconds - timeSince
            return nil, cooldownRemaining
        end
    end

    -- Round to 2 decimal places
    local function round(num)
        return math.floor(num * 100 + 0.5) / 100
    end

    -- Create offer
    local amount = Config.Loans.EmergencyLoan.MaxAmount
    local rate = Config.Loans.EmergencyLoan.InterestRate
    local total = round(amount * (1 + rate))
    local fee = round(amount * 0.02) -- 2% fee

    return {
        amount = amount,
        minAmount = Config.Loans.EmergencyLoan.MinAmount,
        maxAmount = Config.Loans.EmergencyLoan.MaxAmount,
        interestRate = rate,
        term = Config.Loans.EmergencyLoan.Term,
        totalRepayment = total,
        weeklyPayment = total, -- Single payment
        fee = fee,
        available = true
    }, 0
end

---Apply for emergency loan
---@param source number
---@param amount number
---@return boolean success
---@return string|nil error
function Banking.Server.ApplyEmergencyLoan(source, amount)
    if not Config.Loans.EmergencyLoan.Enabled then
        return false, 'error_generic'
    end

    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    -- Validate amount (strict check for AC kick)
    if amount < 0 or amount > Config.Loans.EmergencyLoan.MaxAmount * 2 then
        Banking.Server.Security.DetectExploit(source, 'Tried to apply for an invalid emergency loan amount', ('Amount: %s'):format(amount))
        return false, 'error_invalid_amount'
    end

    if amount < Config.Loans.EmergencyLoan.MinAmount or amount > Config.Loans.EmergencyLoan.MaxAmount then
        return false, 'error_invalid_amount'
    end

    -- Check cooldown
    local offer, cooldown = Banking.Server.GetEmergencyLoanOffer(source)
    if not offer or not offer.available then
        return false, 'error_cooldown'
    end

    -- Round to 2 decimal places
    local function round(num)
        return math.floor(num * 100 + 0.5) / 100
    end

    local interestRate = Config.Loans.EmergencyLoan.InterestRate
    local totalAmount = round(amount * (1 + interestRate))
    local fee = round(amount * 0.02)
    local payoutAmount = amount - fee

    -- Create loan with ACTIVE status (instant approval for emergency loans)
    local success = MySQL.insert.await([[
        INSERT INTO bank_loans (identifier, loan_amount, remaining_amount, interest_rate, term_days, payment_amount, payment_interval, next_payment, status, approval_time)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'active', NULL)
    ]], {
        xPlayer.identifier,
        amount,
        totalAmount,
        interestRate,
        Config.Loans.EmergencyLoan.Term,
        totalAmount, -- Single payment
        'weekly',
        os.time() + (Config.Loans.EmergencyLoan.Term * 24 * 60 * 60)
    })

    if success then
        -- Give money to player
        xPlayer.addAccountMoney('bank', payoutAmount)

        -- Update cooldown
        MySQL.insert.await([[
            INSERT INTO bank_emergency_loans (identifier, last_loan_date)
            VALUES (?, ?)
            ON DUPLICATE KEY UPDATE last_loan_date = ?
        ]], {
            xPlayer.identifier,
            os.time(),
            os.time()
        })

        -- Log transaction
        Banking.Server.LogTransaction({
            from_identifier = xPlayer.identifier,
            amount = payoutAmount,
            type = 'loan_payment',
            description = 'Loan approved - Emergency Loan'
        })

        -- Notification
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Notfallkredit genehmigt',
            description = string.format('Auszahlung: %s (inkl. %s Gebühr)', Banking.FormatMoney(payoutAmount),
                Banking.FormatMoney(fee)),
            type = 'success',
            duration = 10000
        })

        Banking.Info('Emergency loan approved:', xPlayer.identifier, Banking.FormatMoney(amount))
        return true
    end

    return false, 'error_generic'
end

-- ============================================================================
-- LOAN APPROVAL PROCESSING
-- ============================================================================

---Process pending loan approvals
function Banking.Server.ProcessLoanApprovals()
    local now = os.time()

    -- Get all pending loans that are ready for approval
    local pendingLoans = MySQL.query.await([[
        SELECT * FROM bank_loans
        WHERE status = 'pending'
        AND approval_time IS NOT NULL
        AND approval_time <= ?
    ]], { now })

    if not pendingLoans or #pendingLoans == 0 then return end

    Banking.Debug('Processing', #pendingLoans, 'loan approvals')

    for _, loan in ipairs(pendingLoans) do
        -- Calculate payout (amount minus 2% fee)
        local fee = math.floor((loan.loan_amount * 0.02) * 100 + 0.5) / 100
        local payoutAmount = loan.loan_amount - fee

        -- Update loan status to active
        MySQL.update('UPDATE bank_loans SET status = ?, approval_time = NULL WHERE id = ?', {
            'active', loan.id
        })

        -- Try to find player online
        local xPlayer = ESX.GetPlayerFromIdentifier(loan.identifier)

        if xPlayer then
            -- Player is online - give money immediately
            xPlayer.addAccountMoney('bank', payoutAmount)

            -- Send notification
            TriggerClientEvent('ox_lib:notify', xPlayer.source, {
                title = 'Kredit genehmigt!',
                description = string.format('Dein Kredit über %s wurde genehmigt. Auszahlung: %s (inkl. %s Gebühr)',
                    Banking.FormatMoney(loan.loan_amount),
                    Banking.FormatMoney(payoutAmount),
                    Banking.FormatMoney(fee)),
                type = 'success',
                duration = 15000
            })

            -- Refresh their loans UI
            TriggerClientEvent('unicore_banking:client:refreshLoans', xPlayer.source)
        else
            -- Player is offline - money will be added when they join
            -- We store it in a pending_payouts table or handle on player load
            Banking.Info('Loan approved for offline player:', loan.identifier, Banking.FormatMoney(payoutAmount))

            -- Add money directly to database - ESX USERS TABLE
            -- ESX stores accounts as JSON in 'accounts' or 'money' column depending on version, or in 'addon_account_data'
            -- Standard modern ESX Legacy: `users` table, `accounts` column (longtext/json)

            -- Attempt explicit update for ESX Legacy JSON accounts
            local result = MySQL.scalar.await('SELECT accounts FROM users WHERE identifier = ?', { loan.identifier })
            if result then
                local accounts = json.decode(result)
                if accounts and accounts.bank then
                    accounts.bank = accounts.bank + payoutAmount
                    MySQL.update.await('UPDATE users SET accounts = ? WHERE identifier = ?',
                        { json.encode(accounts), loan.identifier })
                end
            end
        end

        -- Log transaction
        Banking.Server.LogTransaction({
            from_identifier = loan.identifier,
            amount = payoutAmount,
            type = 'loan_payment',
            description = 'Loan approved #' .. loan.id
        })

        Banking.Info('Loan approved:', loan.identifier, Banking.FormatMoney(loan.loan_amount))
    end
end

-- Approval processing thread (runs every 30 seconds)
CreateThread(function()
    while true do
        Wait(30 * 1000) -- 30 seconds
        Banking.Server.ProcessLoanApprovals()
    end
end)
