-- ============================================================================
-- Business (Fraktionskonten) System
-- ============================================================================

Banking.Business = {}

---Get the addon account for a society
---@param name string
---@param cb function
local function GetAddonAccount(name, cb)
    TriggerEvent('esx_addonaccount:getSharedAccount', name, function(account)
        cb(account)
    end)
end

Banking.BusinessPermissions = {}

-- Lade alle Permissions beim Serverstart in den Cache
CreateThread(function()
    Wait(2000) -- Warten bis DB bereit
    local results = MySQL.query.await('SELECT * FROM banking_society_permissions')
    if results then
        for _, row in ipairs(results) do
            if not Banking.BusinessPermissions[row.society] then
                Banking.BusinessPermissions[row.society] = {}
            end
            Banking.BusinessPermissions[row.society][row.grade] = {
                deposit = row.can_deposit == 1,
                withdraw = row.can_withdraw == 1,
                history = row.can_history == 1
            }
        end
        Banking.Info('Business Permissions geladen: ' .. #results)
    end
end)

---Check if player has society permission
---@param societyName string
---@param grade number
---@param gradeName string
---@param permission string (deposit, withdraw, history)
---@return boolean
local function HasSocietyPermission(societyName, grade, gradeName, permission)
    -- Boss darf immer alles
    if gradeName == Config.Business.BossGradeFormat then return true end

    -- Im Cache nachschauen
    if Banking.BusinessPermissions[societyName] and Banking.BusinessPermissions[societyName][grade] then
        return Banking.BusinessPermissions[societyName][grade][permission] == true
    end

    -- Falls nicht definiert: Deposit standardmäßig erlauben, Rest verbieten
    if permission == 'deposit' then return true end
    return false
end

-- ============================================================================
-- SERVER CALLBACKS
-- ============================================================================

-- Holt die Business-Account Daten für das UI
lib.callback.register('banking:server:getBusinessAccount', function(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return { success = false, error = 'error_generic' } end

    if not Config.Business.Enabled or not Config.Business.UseAddonAccount then
        return { success = false, error = 'business_disabled' }
    end

    local jobName = xPlayer.job.name
    local jobGrade = xPlayer.job.grade_name

    local jobGradeNum = xPlayer.job.grade
    local societyName = 'society_' .. jobName

    -- Check: Hat der Spieler überhaupt Deposit, Withdraw oder History Rechte? Wenn keins von allen, dann verweigern.
    local canDeposit = HasSocietyPermission(societyName, jobGradeNum, jobGrade, 'deposit')
    local canWithdraw = HasSocietyPermission(societyName, jobGradeNum, jobGrade, 'withdraw')
    local canHistory = HasSocietyPermission(societyName, jobGradeNum, jobGrade, 'history')
    local isBoss = (jobGrade == Config.Business.BossGradeFormat)

    if not canDeposit and not canWithdraw and not canHistory and not isBoss then
        return { success = false, error = 'business_no_access' }
    end

    local p = promise.new()
    GetAddonAccount(societyName, function(account)
        if not account then
            p:resolve({ success = false, error = 'business_account_not_found' })
            return
        end

        local data = {
            success = true,
            account = {
                name = societyName,
                label = xPlayer.job.label,
                balance = account.money,
                currency = Config.Currency
            }
        }
        -- Permissions fürs Frontend mitsenden
        data.account.permissions = {
            deposit = canDeposit,
            withdraw = canWithdraw,
            history = canHistory,
            isBoss = isBoss
        }

        -- Fetch transactions if history is allowed
        if canHistory then
            local transactions = MySQL.query.await(
                'SELECT * FROM bank_transactions WHERE from_identifier = ? OR to_identifier = ? ORDER BY created_at DESC LIMIT 20',
                { societyName, societyName })
            if transactions then
                for i = 1, #transactions do
                    transactions[i].amount = tonumber(transactions[i].amount)
                end
                data.account.transactions = transactions
            else
                data.account.transactions = {}
            end
        else
            data.account.transactions = {}
        end

        p:resolve(data)
    end)

    return Citizen.Await(p)
end)

-- Einzahlen in die Fraktionskasse
lib.callback.register('banking:server:businessDeposit', function(source, amount)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    amount = tonumber(amount)
    if not amount or amount <= 0 then return false, 'invalid_amount' end

    local jobName = xPlayer.job.name
    local jobGrade = xPlayer.job.grade_name

    local requiredGrade = Config.Business.SocietyAccess[jobName]
    if not requiredGrade or jobGrade ~= requiredGrade then
        return false, 'business_no_access'
    end

    local societyName = 'society_' .. jobName

    -- Prüfe ob Spieler das Geld bar bei sich hat oder auf Bankkonto? Wir nehmen Bankkonto
    local bankAccount = xPlayer.getAccount('bank')
    if not bankAccount or bankAccount.money < amount then
        return false, 'error_insufficient_funds'
    end

    local p = promise.new()
    GetAddonAccount(societyName, function(account)
        if not account then
            p:resolve({ success = false, error = 'business_account_not_found' })
            return
        end

        -- Take from personal bank
        xPlayer.removeAccountMoney('bank', amount)
        -- Add to society
        account.addMoney(amount)

        -- Loggen in DB
        Banking.Server.LogTransaction({
            from_identifier = xPlayer.identifier,
            to_identifier = societyName,
            amount = amount,
            type = 'deposit',
            description = 'Einzahlung von ' .. xPlayer.getName()
        })

        p:resolve({ success = true })
    end)

    local res = Citizen.Await(p)
    return res.success, res.error
end)

-- Auszahlen aus der Fraktionskasse
lib.callback.register('banking:server:businessWithdraw', function(source, amount)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'error_generic' end

    amount = tonumber(amount)
    if not amount or amount <= 0 then return false, 'invalid_amount' end

    local jobName = xPlayer.job.name
    local jobGrade = xPlayer.job.grade_name
    local jobGradeNum = xPlayer.job.grade
    local societyName = 'society_' .. jobName

    if not HasSocietyPermission(societyName, jobGradeNum, jobGrade, 'withdraw') then
        Banking.Server.Security.DetectExploit(source, 'Tried to withdraw business money without permission', societyName)
        return false, 'business_no_access'
    end

    local p = promise.new()
    GetAddonAccount(societyName, function(account)
        if not account then
            p:resolve({ success = false, error = 'business_account_not_found' })
            return
        end

        if account.money < amount then
            p:resolve({ success = false, error = 'business_insufficient_funds' })
            return
        end

        -- Take from society
        account.removeMoney(amount)

        -- Add to personal bank
        xPlayer.addAccountMoney('bank', amount)

        -- Loggen in DB
        Banking.Server.LogTransaction({
            from_identifier = societyName,
            to_identifier = xPlayer.identifier,
            amount = amount,
            type = 'withdraw',
            description = 'Auszahlung an ' .. xPlayer.getName()
        })

        p:resolve({ success = true })
    end)

    local res = Citizen.Await(p)
    return res.success, res.error
end)


-- ============================================================================
-- RECHTEMANAGEMENT CALLBACKS (nur für Boss)
-- ============================================================================

-- Lädt alle verfügbaren Ränge des aktuellen Jobs und deren Rechte
lib.callback.register('banking:server:getSocietyPermissions', function(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false end

    local jobName = xPlayer.job.name
    local isBoss = (xPlayer.job.grade_name == Config.Business.BossGradeFormat)
    if not isBoss then return false end

    local p = promise.new()
    local societyName = 'society_' .. jobName

    -- Hole alle Ränge für diesen Job aus der ESX job_grades Tabelle
    MySQL.query('SELECT grade, name, label FROM job_grades WHERE job_name = ? ORDER BY grade ASC', { jobName },
        function(jobGrades)
            if not jobGrades then
                p:resolve(false)
                return
            end

            local result = {}
            for _, jobGradeRow in ipairs(jobGrades) do
                local gradeNum = jobGradeRow.grade
                local gradeLabel = jobGradeRow.label
                local gradeName = jobGradeRow.name

                -- Ignoriere den Boss Rang selbst, da er immer alles darf
                if gradeName ~= Config.Business.BossGradeFormat then
                    -- Aktuelle Rechte prüfen
                    local can_deposit = true
                    local can_withdraw = false
                    local can_history = false

                    if Banking.BusinessPermissions[societyName] and Banking.BusinessPermissions[societyName][gradeNum] then
                        can_deposit = Banking.BusinessPermissions[societyName][gradeNum].deposit
                        can_withdraw = Banking.BusinessPermissions[societyName][gradeNum].withdraw
                        can_history = Banking.BusinessPermissions[societyName][gradeNum].history
                    end

                    table.insert(result, {
                        grade = gradeNum,
                        label = gradeLabel,
                        canDeposit = can_deposit,
                        canWithdraw = can_withdraw,
                        canHistory = can_history
                    })
                end
            end

            p:resolve(result)
        end)

    return Citizen.Await(p)
end)

-- Speichert neue Rechte für einen Rang
lib.callback.register('banking:server:updateSocietyPermissions', function(source, grade, permissions)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false end

    local jobName = xPlayer.job.name
    local societyName = 'society_' .. jobName
    local isBoss = (xPlayer.job.grade_name == Config.Business.BossGradeFormat)
    if not isBoss then
        Banking.Server.Security.DetectExploit(source, 'Tried to update society permissions without boss rank', societyName)
        return false
    end
    grade = tonumber(grade)

    if not grade then return false end

    -- Update Cache
    if not Banking.BusinessPermissions[societyName] then
        Banking.BusinessPermissions[societyName] = {}
    end

    Banking.BusinessPermissions[societyName][grade] = {
        deposit = permissions.canDeposit,
        withdraw = permissions.canWithdraw,
        history = permissions.canHistory
    }

    -- Update DB (Insert oder Update)
    MySQL.insert([[
        INSERT INTO banking_society_permissions (society, grade, can_deposit, can_withdraw, can_history)
        VALUES (?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE can_deposit = VALUES(can_deposit), can_withdraw = VALUES(can_withdraw), can_history = VALUES(can_history)
    ]], {
        societyName, grade,
        permissions.canDeposit and 1 or 0,
        permissions.canWithdraw and 1 or 0,
        permissions.canHistory and 1 or 0
    })

    -- Logging für Admin-Audit optional
    Banking.Info('Boss ' .. xPlayer.getName() .. ' updated permissions for ' .. societyName .. ' grade ' .. grade)

    return true
end)
