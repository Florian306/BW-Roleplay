-- ============================================================================
-- UniCore Banking - Client Main
-- ============================================================================

Banking = Banking or {}
Banking.Client = {}
Banking.IsOpen = false

-- Check for ox_inventory
Banking.HasOxInventory = GetResourceState('ox_inventory') == 'started'

-- ============================================================================
-- NUI CONTROL
-- ============================================================================

local ESX = ESX

RegisterNetEvent('esx:playerLoaded', function(xPlayer)
    ESX.PlayerData = xPlayer
    ESX.PlayerLoaded = true
end)

RegisterNetEvent('esx:setAccountMoney', function(account)
    if not Banking.IsOpen then return end

    -- Refresh UI if bank changes
    if account.name == 'bank' then
        SendNUIMessage({
            action = 'updateBalance',
            data = {
                cash = ESX.GetPlayerData().money,
                bank = account.money
            }
        })
    end
end)

RegisterNetEvent('esx:setMoney', function(money)
    if not Banking.IsOpen then return end

    -- Refresh UI if cash changes
    SendNUIMessage({
        action = 'updateBalance',
        data = {
            cash = money,
            bank = ESX.GetAccount('bank').money
        }
    })
end)
-- ============================================================================
-- NOTIFICATION SYSTEM
-- ============================================================================

function Banking.Notify(data)
    if Config.Notify == 'ox_lib' then
        lib.notify({
            title = data.title or 'Banking',
            description = data.description,
            type = data.type or 'inform',
            icon = data.icon or 'building-columns'
        })
    elseif Config.Notify == 'esx' then
        ESX.ShowNotification(data.description)
    elseif Config.Notify == 'custom' then
        -- Automatically use the script name from config
        local scriptName = Config.CustomNotifyScript or 'okokNotify'

        -- Try common export patterns
        if exports[scriptName] then
            -- Try okokNotify pattern
            if exports[scriptName].Alert then
                exports[scriptName]:Alert(data.title or 'Banking', data.description, 3000, data.type or 'info')
                -- Try mythic_notify pattern
            elseif exports[scriptName].DoHudText then
                exports[scriptName]:DoHudText(data.type or 'inform', data.description)
                -- Try pNotify pattern
            elseif exports[scriptName].SendNotification then
                exports[scriptName]:SendNotification({
                    text = data.description,
                    type = data.type or 'info',
                    timeout = 3000
                })
            else
                -- Fallback: try generic notify export
                exports[scriptName]:notify(data)
            end
        else
            -- Fallback to ESX if custom script not found
            ESX.ShowNotification(data.description)
        end
    end
end

---Open banking UI
---@param isAtm boolean
---@param isAtBank boolean|nil
---@param atmId number|string|nil
function Banking.Client.OpenBanking(isAtm, isAtBank, atmId)
    if Banking.IsOpen then return end

    -- CHECK ILLEGAL IMMIGRANT CITIZENSHIP STATUS
    local isIllegal = false
    pcall(function()
        isIllegal = exports['bw_illegal_entry']:IsIllegalImmigrant(cache.serverId or GetPlayerServerId(PlayerId()))
    end)
    if isIllegal then
        pcall(function()
            exports['bw_illegal_entry']:ShowBanner(
                "KONTO-ZUGRIFF ABGELEHNT",
                "Du hast keinen legalen Aufenthaltstitel in Baden-Württemberg! Ein Bankkonto kann ohne offizielle Papiere nicht eröffnet werden.",
                "ILLEGALER STATUS",
                "fa-solid fa-building-columns",
                "red",
                8000
            )
        end)
        return
    end

    if Config.Debug then
        print('[Banking Client] Attempting to open banking...')
    end

    -- Check if bank server is online
    if not CanOpenBanking() then
        if Config.Debug then
            print('[Banking Client] CanOpenBanking returned false')
        end
        return
    end

    if Config.Debug then
        print('[Banking Client] Server is online, opening banking UI')
    end

    Banking.IsOpen = true

    -- Auto-detect if at bank if not specified
    if isAtBank == nil then
        local playerCoords = GetEntityCoords(PlayerPedId())
        local bankCoords = vector3(241.61, 225.18, 106.29) -- Pacific Standard Bank
        if #(playerCoords - bankCoords) < 20.0 then
            isAtBank = true
        else
            isAtBank = false
        end
    end

    -- Get player data
    lib.callback('banking:server:getPlayerData', false, function(playerData)
        if not playerData then
            print("^1[Banking Error]^7 No player data received!")
            Banking.IsOpen = false
            return
        end

        if playerData.isIllegal then
            Banking.IsOpen = false
            pcall(function()
                exports['bw_illegal_entry']:ShowBanner(
                    "KONTO-ZUGRIFF ABGELEHNT",
                    "Du hast keinen legalen Aufenthaltstitel in Baden-Württemberg! Ein Bankkonto kann ohne offizielle Papiere nicht eröffnet werden.",
                    "ILLEGALER STATUS",
                    "fa-solid fa-building-columns",
                    "red",
                    8000
                )
            end)
            return
        end

        -- If ATM, get cards first
        if isAtm then
            local callbackName = 'banking:server:getCards'  -- Default
            if GetResourceState('ox_inventory') == 'started' then
                callbackName = 'banking:server:getAtmCards' -- Filtered by inventory
            end

            lib.callback(callbackName, false, function(cards)
                SendNUIMessage({
                    action = 'open',
                    data = {
                        player = playerData,
                        isAtm = true,
                        atmId = atmId,
                        isAtBank = isAtBank or false,
                        cards = cards or {},
                        config = {
                            currency = Config.Currency,
                            locale = Config.Locale,
                            theme = Config.UI.Theme,
                            colors = Config.UI.Colors,
                            cardConfig = Config.Cards.Types
                        },
                        locales = Locales[Config.Locale] or Locales['de']
                    }
                })
            end)
        else
            -- Regular Bank open
            SendNUIMessage({
                action = 'open',
                data = {
                    player = playerData,
                    isAtm = false,
                    isAtBank = isAtBank or false,
                    hasOxInventory = GetResourceState('ox_inventory') == 'started',
                    resourceName = GetCurrentResourceName(), -- Pass resource name explicitly
                    config = {
                        currency = Config.Currency,
                        locale = Config.Locale,
                        theme = Config.UI.Theme,
                        colors = Config.UI.Colors,
                        cardConfig = Config.Cards.Types,
                        savings = Config.Savings,
                        investments = Config.Investments,
                        marketNews = Config.MarketNews,
                        business = Config.Business,
                        loans = Config.Loans
                    },
                    locales = Locales[Config.Locale] or Locales['de']
                }
            })
        end

        SetNuiFocus(true, true)

        if Config.UI.Sounds then
            PlaySound(-1, 'CLICK_BACK', 'WEB_NAVIGATION_SOUNDS_PHONE', 0, 0, 1)
            -- Load Audio Banks for Ultra Mode Process Window
            RequestScriptAudioBank("DLC_HEIST_HACKING_SNAKE_SOUNDS", false)
            RequestScriptAudioBank("DLC_HEIST_PLANNING_BOARD_SOUNDS", false)
            RequestScriptAudioBank("HUD_FRONTEND_DEFAULT_SOUNDSET", false)
        end

        -- Animation for ATM
        if isAtm then
            local ped = PlayerPedId()
            local dict = "amb@prop_human_atm@male@idle_a"

            RequestAnimDict(dict)
            while not HasAnimDictLoaded(dict) do
                Wait(10)
            end

            TaskPlayAnim(ped, dict, "idle_a", 8.0, -8.0, -1, 1, 0, false, false, false)
        end
    end)
end

---Check if player has any cards
---@param cb function
function Banking.Client.HasCard(cb)
    lib.callback('banking:server:getCards', false, function(cards)
        local hasCard = cards and #cards > 0

        -- If no database cards, check for physical cards in inventory
        if not hasCard and Banking.HasOxInventory then
            local physicalCards = Banking.Client.GetPhysicalCards()
            hasCard = physicalCards and #physicalCards > 0
        end

        -- If no cards at all, show notification
        if not hasCard then
            Banking.Notify({
                title = L('error'),
                description = L('error_no_card'),
                type = 'error'
            })
        end

        if cb then cb(hasCard) end
    end)
end

---Close banking UI
---Close banking UI
---Close banking UI
---@param fromNui boolean|nil
function Banking.Client.CloseBanking(fromNui)
    -- Always force state to false
    Banking.IsOpen = false

    -- Only send close message if NOT from NUI (avoids infinite loop)
    if not fromNui then
        SendNUIMessage({
            action = 'close'
        })
    end

    -- IMPORTANT: Disable NUI focus to remove mouse cursor
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)

    -- Extra safety: Force disable cursor in a thread
    CreateThread(function()
        Wait(100)
        SetNuiFocus(false, false)
        SetNuiFocusKeepInput(false)

        Wait(500)
        SetNuiFocus(false, false)
    end)

    if Config.UI.Sounds then
        -- PlaySound(-1, 'CLICK_BACK', 'WEB_NAVIGATION_SOUNDS_PHONE', 0, 0, 1)
    end

    -- Stop ATM Animation
    ClearPedTasks(PlayerPedId())

    -- Force Clear any audio/visual effects
    ClearTimecycleModifier()
    ClearFocus()
    StopGameplayCamShaking(true)
end

RegisterCommand('fbank', function()
    Banking.Client.CloseBanking(false)
    SetNuiFocus(false, false)
end)

-- ============================================================================
-- NUI CALLBACKS
-- ============================================================================

RegisterNUICallback('getLoans', function(data, cb)
    lib.callback('banking:server:getLoans', false, function(response)
        cb(response)
    end)
end)

RegisterNUICallback('applyLoan', function(data, cb)
    lib.callback('banking:server:applyLoan', false, function(success, error)
        cb({ success = success, error = error })
    end, data.amount, data.term, data.type)
end)

RegisterNUICallback('payLoan', function(data, cb)
    lib.callback('banking:server:payLoan', false, function(success, error)
        cb({ success = success, error = error })
    end, data.loanId, data.amount)
end)

RegisterNUICallback('toggleAutoPay', function(data, cb)
    lib.callback('banking:server:toggleAutoPay', false, function(result)
        cb(result)
    end, data.loanId, data.enabled)
end)

RegisterNUICallback('getEmergencyLoan', function(data, cb)
    lib.callback('banking:server:getEmergencyLoan', false, function(result)
        cb(result)
    end)
end)

RegisterNUICallback('applyEmergencyLoan', function(data, cb)
    lib.callback('banking:server:applyEmergencyLoan', false, function(response)
        cb(response)
    end, data.amount)
end)



RegisterNUICallback('close', function(data, cb)
    Banking.Client.CloseBanking(true)

    -- Extra safety: ensure cursor is disabled
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)

    cb('ok')
end)

RegisterNUICallback('deposit', function(data, cb)
    lib.callback('banking:server:deposit', false, function(success, error)
        if success then
            cb({ success = true })

            Banking.Notify({
                title = L('success'),
                description = L('notif_deposit_success', Banking.FormatMoney(data.amount)),
                type = 'success'
            })
        else
            cb({ success = false, error = error })

            Banking.Notify({
                title = L('error'),
                description = L(error or 'error_generic'),
                type = 'error'
            })
        end
    end, data.amount)
end)

RegisterNUICallback('withdraw', function(data, cb)
    lib.callback('banking:server:withdraw', false, function(success, errorOrLimit)
        if success then
            cb({ success = true, limit = errorOrLimit })

            Banking.Notify({
                title = L('success'),
                description = L('notif_withdraw_success', Banking.FormatMoney(data.amount)),
                type = 'success'
            })
        else
            -- Only send error back to NUI — the NUI shows its own notification via showNotification()
            cb({ success = false, error = errorOrLimit })
        end
    end, data)
end)

RegisterNUICallback('transfer', function(data, cb)
    lib.callback('banking:server:transfer', false, function(success, errorOrLimit)
        if success then
            cb({ success = true, limit = errorOrLimit })
        else
            cb({ success = false, error = errorOrLimit })

            Banking.Notify({
                title = L('error'),
                description = L(errorOrLimit or 'error_generic'),
                type = 'error'
            })
        end
    end, data)
end)

RegisterNUICallback('internalTransfer', function(data, cb)
    lib.callback('banking:server:internalTransfer', false, function(success, error)
        if success then
            cb({ success = true })
            Banking.Notify({
                type = 'success',
                title = L('success'),
                description = L('notif_transfer_success',
                    Banking.FormatMoney(data.amount), 'Internal')
            })
        else
            cb({ success = false, error = error })
            Banking.Notify({ type = 'error', title = L('error'), description = L(error or 'error_generic') })
        end
    end, data)
end)

RegisterNUICallback('getTransactions', function(data, cb)
    lib.callback('banking:server:getTransactions', false, function(transactions)
        cb({ transactions = transactions })
    end, data.limit)
end)

RegisterNUICallback('getRecentTransactions', function(data, cb)
    lib.callback('banking:server:getTransactions', false, function(transactions)
        cb({ transactions = transactions })
    end, 5)
end)

RegisterNUICallback('getAccounts', function(data, cb)
    lib.callback('banking:server:getAccounts', false, function(accounts)
        cb({ accounts = accounts })
    end)
end)

RegisterNUICallback('createAccount', function(data, cb)
    lib.callback('banking:server:createAccountSECURE', false, function(response)
        if response.success then
            cb({ success = true, accountNumber = response.accountNumber })

            Banking.Notify({
                title = L('success'),
                description = L('account_created'),
                type = 'success'
            })
        else
            cb({ success = false, error = response.error })

            lib.notify({
                title = L('error'),
                description = L(response.error or 'error_generic'),
                type = 'error'
            })
        end
    end, data.accountType, data.accountName)
end)

RegisterNUICallback('createAccountSECURE', function(data, cb)
    lib.callback('banking:server:createAccountSECURE', false, function(response)
        if response.success then
            cb({ success = true, accountNumber = response.accountNumber })

            Banking.Notify({
                title = L('success'),
                description = L('account_created'),
                type = 'success'
            })
        else
            -- Pass the error string or object back to JS
            cb({ success = false, error = response.error })

            -- Only notify if it's NOT a silent error (like validation handled by UI)
            -- But for safety, we notify here to debug if needed
            Banking.Notify({
                title = L('error'),
                description = L(response.error or 'error_generic'),
                type = 'error'
            })
        end
    end, data.accountType, data.accountName)
end)

RegisterNUICallback('createFixedDeposit', function(data, cb)
    lib.callback('banking:server:createFixedDeposit', false, function(response)
        cb(response)
    end, data)
end)

RegisterNUICallback('getCards', function(data, cb)
    lib.callback('banking:server:getCards', false, function(cards)
        cb({ cards = cards })
    end)
end)

RegisterNUICallback('createCard', function(data, cb)
    lib.callback('banking:server:createCard', false, function(success, result)
        if success then
            cb({ success = true, cardNumber = result })

            Banking.Notify({
                title = L('success'),
                description = L('notif_card_created'),
                type = 'success'
            })
        else
            cb({ success = false, error = result })

            lib.notify({
                title = L('error'),
                description = L(result or 'error_generic'),
                type = 'error'
            })
        end
    end, data.cardType, data.pin) -- CRITICAL FIX: Pass cardType and pin!
end)

RegisterNUICallback('deleteAccount', function(data, cb)
    lib.callback('banking:server:deleteAccount', false, function(response)
        if response.success then
            cb({ success = true })
            Banking.Notify({ type = 'success', title = L('success'), description = L('account_deleted') })
        else
            cb({ success = false, error = response.error })
            Banking.Notify({ type = 'error', title = L('error'), description = L(response.error or 'error_generic') })
        end
    end, data.accountNumber)
end)

-- blockCard callback is handled in card_callbacks.lua with proper error forwarding

RegisterNUICallback('unfreezeAccount', function(data, cb)
    lib.callback('banking:server:unfreezeAccount', false, function(response)
        -- Response is already { success = true/false, error = ... } from server
        cb(response)
    end, data)
end)

RegisterNUICallback('unblockCardWithPIN', function(data, cb)
    lib.callback('banking:server:unblockCardWithPIN', false, function(success, error)
        if success then
            cb({ success = true })
        else
            cb({ success = false, error = error })
        end
    end, data.cardNumber, data.pin)
end)

RegisterNUICallback('banking:server:getMarketData', function(data, cb)
    lib.callback('banking:server:getMarketData', false, function(marketData)
        cb(marketData) -- Pass through the server response directly
    end)
end)

RegisterNUICallback('banking:server:getPortfolio', function(data, cb)
    lib.callback('banking:server:getPortfolio', false, function(portfolio)
        cb(portfolio) -- Pass through the server response directly
    end)
end)

RegisterNUICallback('verifyPin', function(data, cb)
    lib.callback('banking:server:verifyPin', false, function(success, errorOrCard)
        cb({ success = success, error = (not success and errorOrCard or nil), card = (success and errorOrCard or nil) })
    end, data.cardNumber, data.pin)
end)

RegisterNUICallback('changePin', function(data, cb)
    lib.callback('banking:server:changePin', false, function(response)
        cb(response) -- Pass through the server response directly
    end, data)
end)

RegisterNUICallback('requestPinReset', function(data, cb)
    lib.callback('banking:server:requestPinReset', false, function(success, error)
        cb({ success = success, error = error })
    end, data)
end)

RegisterNUICallback('resetPinConfirm', function(data, cb)
    lib.callback('banking:server:resetPinConfirm', false, function(success, error)
        cb({ success = success, error = error })
    end, data)
end)

RegisterNUICallback('deleteCard', function(data, cb)
    lib.callback('banking:server:deleteCard', false, function(success)
        cb(success)
    end, data.cardNumber)
end)

RegisterNUICallback('printCard', function(data, cb)
    local hasOxInventory = GetResourceState('ox_inventory') == 'started'

    if not hasOxInventory then
        cb({ success = false, error = 'error_feature_disabled' })
        return
    end

    -- Pre-check eligibility
    lib.callback('banking:server:canPrintCard', false, function(response)
        if not response.success then
            -- Error: Translate and show notification immediately
            local errorKey = response.error or 'error_generic'
            local locales = Locales[Config.Locale] or Locales['de']
            local errorMsg = locales[errorKey] or errorKey

            cb({ success = false, error = errorKey })
            Banking.Notify({ type = 'error', description = errorMsg, title = locales['print_error'] or 'Fehler' })
        else
            -- Success: Proceed with printing process
            Banking.Client.CloseBanking()

            local locales = Locales[Config.Locale] or Locales['de']

            if lib.progressBar({
                    duration = 5000,
                    label = locales['print_progress'] or 'Drucke Karte...',
                    useWhileDead = false,
                    canCancel = true,
                    disable = {
                        car = true,
                    },
                    anim = {
                        dict = 'missheistdockssetup1clipboard@idle_a',
                        clip = 'idle_a'
                    },
                }) then
                lib.callback('banking:server:printPhysicalCard', false, function(printResponse)
                    if printResponse and printResponse.success then
                        cb({ success = true })
                        Banking.Notify({
                            type = 'success',
                            description = locales['print_success'] or 'Karte erhalten!',
                            title =
                            'Erfolg'
                        })
                    else
                        -- Even if pre-check passed, inventory could fill up or race condition
                        local errMsgKey = (printResponse and printResponse.error) or 'error_generic'
                        local localizedErr = locales[errMsgKey] or errMsgKey
                        cb({ success = false, error = errMsgKey })
                        Banking.Notify({
                            type = 'error',
                            description = localizedErr,
                            title = locales['print_error'] or
                                'Fehler'
                        })
                    end
                end, data.cardNumber)
            else
                cb({ success = false, error = 'cancelled' })
            end
        end
    end, data.cardNumber)
end)

-- ============================================================================
-- INVESTMENT CALLBACKS
-- ============================================================================

RegisterNUICallback('banking:server:getMarketData', function(data, cb)
    lib.callback('banking:server:getMarketData', false, function(response)
        cb(response)
    end)
end)

RegisterNUICallback('banking:server:getPortfolio', function(data, cb)
    lib.callback('banking:server:getPortfolio', false, function(response)
        cb(response)
    end)
end)

RegisterNUICallback('banking:server:buyInvestment', function(data, cb)
    lib.callback('banking:server:buyInvestment', false, function(response)
        cb(response)
    end, data)
end)

RegisterNUICallback('banking:server:sellInvestment', function(data, cb)
    lib.callback('banking:server:sellInvestment', false, function(response)
        cb(response)
    end, data)
end)

RegisterNUICallback('banking:server:getWatchlist', function(data, cb)
    lib.callback('banking:server:getWatchlist', false, function(response)
        cb(response)
    end)
end)

RegisterNUICallback('banking:server:updateWatchlist', function(data, cb)
    lib.callback('banking:server:updateWatchlist', false, function(response)
        cb(response)
    end, data)
end)

-- ============================================================================
-- BUSINESS (FRAKTIONSKONTEN) CALLBACKS
-- ============================================================================

RegisterNUICallback('getBusinessAccount', function(data, cb)
    lib.callback('banking:server:getBusinessAccount', false, function(response)
        cb(response)
    end)
end)

RegisterNUICallback('businessDeposit', function(data, cb)
    lib.callback('banking:server:businessDeposit', false, function(success, errorMsg)
        cb({ success = success, error = errorMsg })
    end, data.amount)
end)

RegisterNUICallback('businessWithdraw', function(data, cb)
    lib.callback('banking:server:businessWithdraw', false, function(success, errorMsg)
        cb({ success = success, error = errorMsg })
    end, data.amount)
end)

RegisterNUICallback('getSocietyPermissions', function(data, cb)
    lib.callback('banking:server:getSocietyPermissions', false, function(permissions)
        cb(permissions)
    end)
end)

RegisterNUICallback('updateSocietyPermissions', function(data, cb)
    lib.callback('banking:server:updateSocietyPermissions', false, function(success)
        cb(success)
    end, data.grade, data.permissions)
end)

-- ============================================================================
-- EVENTS
-- ============================================================================

RegisterNetEvent('banking:client:open', function()
    Banking.Client.OpenBanking(false)
end)

RegisterNetEvent('banking:client:close', function()
    Banking.Client.CloseBanking()
end)

RegisterNetEvent('banking:client:marketUpdate', function()
    if Banking.IsOpen then
        SendNUIMessage({
            action = 'marketUpdate'
        })
    end
end)

-- Handle custom notifications from server
RegisterNetEvent('unicore_banking:notify', function(data)
    Banking.Notify(data)
end)

RegisterNetEvent('banking:client:newsUpdate', function(newsData)
    if Banking.IsOpen then
        SendNUIMessage({
            action = 'newsUpdate',
            data = newsData
        })
    end
end)

RegisterNetEvent('unicore_banking:client:refreshSavings', function()
    if Banking.IsOpen then
        SendNUIMessage({ action = 'refreshSavings' })
        -- Also refresh balance header
        lib.callback('banking:server:getPlayerData', false, function(playerData)
            if playerData then
                SendNUIMessage({
                    action = 'updateBalance',
                    data = playerData.money
                })
            end
        end)
    end
end)

RegisterNetEvent('unicore_banking:client:updateBalance', function(money)
    if not money then
        -- If no money provided, try to fetch it
        lib.callback('banking:server:getPlayerData', false, function(playerData)
            if playerData and Banking.IsOpen then
                SendNUIMessage({
                    action = 'updateBalance',
                    data = playerData.money
                })
            end
        end)
        return
    end

    if Banking.IsOpen then
        SendNUIMessage({
            action = 'updateBalance',
            data = money
        })
    end
end)

RegisterNetEvent('unicore_banking:client:refreshLoans', function()
    if Banking.IsOpen then
        SendNUIMessage({
            action = 'refreshLoans'
        })
    end
end)

-- ============================================================================
-- MULTI-ACCOUNT SYSTEM
-- ============================================================================

RegisterNUICallback('getAllAccounts', function(data, cb)
    lib.callback('banking:server:getAllAccounts', false, function(accounts)
        cb(accounts)
    end)
end)

RegisterNUICallback('getAccountDetails', function(data, cb)
    lib.callback('banking:server:getAccountDetails', false, function(account)
        cb(account)
    end, data.accountNumber)
end)

RegisterNUICallback('updateAccountDetails', function(data, cb)
    lib.callback('banking:server:updateAccountDetails', false, function(result)
        cb(result)
    end, data)
end)

-- ============================================================================
-- LOCKER CALLBACKS
-- ============================================================================

RegisterNUICallback('banking:server:getMyLockers', function(data, cb)
    ESX.TriggerServerCallback('banking:server:getMyLockers', function(lockers)
        cb(lockers)
    end)
end)

RegisterNUICallback('banking:server:rentLocker', function(data, cb)
    ESX.TriggerServerCallback('banking:server:rentLocker', function(response)
        cb(response)
    end, data)
end)

RegisterNUICallback('banking:server:extendLocker', function(data, cb)
    ESX.TriggerServerCallback('banking:server:extendLocker', function(response)
        cb(response)
    end, data)
end)

RegisterNUICallback('banking:server:changeLockerPin', function(data, cb)
    ESX.TriggerServerCallback('banking:server:changeLockerPin', function(response)
        cb(response)
    end, data)
end)

RegisterNUICallback('closeLockerAccess', function(data, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('banking:server:openLocker', function(data, cb)
    if not data.lockerId then
        cb({ success = false, message = 'Missing Locker ID' })
        return
    end
    TriggerServerEvent('banking:server:openLocker', data.lockerId, data.pin)
    -- We optimistically return success because the server event handles the actual opening/notification.
    -- If we wanted real confirmation, we'd need a server callback, but this is sufficient for now.
    cb({ success = true })
end)

-- ============================================================================
-- PHYSICAL CARD NUI CALLBACKS
-- ============================================================================

RegisterNUICallback('getPhysicalCards', function(data, cb)
    if not Banking.HasOxInventory then
        cb({ cards = {} })
        return
    end

    local cards = Banking.Client.GetPhysicalCards()
    cb({ cards = cards })
end)

RegisterNUICallback('authenticatePhysicalCard', function(data, cb)
    if not data.cardNumber or not data.pin then
        cb({ success = false, error = 'missing_data' })
        return
    end

    local response = Banking.Client.AuthenticatePhysicalCard(data.cardNumber, data.pin, data.isAtm or false)
    cb(response)
end)

RegisterNUICallback('getCardOwnerData', function(data, cb)
    local response = lib.callback.await('banking:server:getCardOwnerData', false, data.cardNumber, data.pin)
    cb(response)
end)

RegisterNUICallback('getCardOwnerAccounts', function(data, cb)
    local response = lib.callback.await('banking:server:getCardOwnerAccounts', false, data.cardNumber, data.pin)
    cb(response)
end)

RegisterNUICallback('getCardOwnerCards', function(data, cb)
    local response = lib.callback.await('banking:server:getCardOwnerCards', false, data.cardNumber, data.pin)
    cb(response)
end)

RegisterNUICallback('getCardOwnerTransactions', function(data, cb)
    local response = lib.callback.await('banking:server:getCardOwnerTransactions', false, data.cardNumber, data.pin,
        data.limit)
    cb(response)
end)

RegisterNUICallback('depositToCard', function(data, cb)
    local success, error = lib.callback.await('banking:server:depositToCard', false, data.cardNumber, data.pin,
        data.amount)
    cb({ success = success, error = error })
end)

RegisterNUICallback('withdrawFromCard', function(data, cb)
    local success, error = lib.callback.await('banking:server:withdrawFromCard', false, data.cardNumber, data.pin,
        data.amount)
    cb({ success = success, error = error })
end)

RegisterNUICallback('banking:server:cancelLocker', function(data, cb)
    ESX.TriggerServerCallback('banking:server:cancelLocker', function(response)
        cb(response)
    end, data)
end)

-- ============================================================================
-- KEYBIND (Optional)
-- ============================================================================

if Config.Interaction.OpenKey then
    RegisterCommand('banking', function()
        Banking.Client.OpenBanking(false)
    end, false)
end
