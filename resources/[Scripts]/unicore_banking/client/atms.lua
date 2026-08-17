-- ============================================================================
-- UniCore Banking - Player Owned ATMs (ATM Tycoon)
-- Client-side Interactions (Placement & Targeting)
-- ============================================================================

if not Config.ATMTycoon or not Config.ATMTycoon.Enabled then return end

local placingATM = false
local currentProp = nil
local currentHeading = 0.0

-- ============================================================================
-- [1] ATM PLACEMENT MODE (Raycasting)
-- ============================================================================

-- Starts the placement mode when using the 'atm_hardware_kit' item
RegisterNetEvent('unicore_banking:client:startATMPlacement', function(model)
    if placingATM then return end

    local playerPed = PlayerPedId()
    local modelHash = GetHashKey(model or 'prop_atm_02')

    RequestModel(modelHash)
    while not HasModelLoaded(modelHash) do Wait(10) end

    placingATM = true
    currentHeading = GetEntityHeading(playerPed)

    currentProp = CreateObject(modelHash, 0.0, 0.0, 0.0, false, false, false)
    SetEntityAlpha(currentProp, 200, false)
    SetEntityCollision(currentProp, false, false)

    -- ox_lib notification to show instructions
    lib.showTextUI('[SCROLL] Rotate | [ENTER] Place | [BACKSPACE] Cancel')

    Citizen.CreateThread(function()
        while placingATM do
            Citizen.Wait(0)

            -- Raycast from camera to world to get placement coordinate
            local hit, entity, coords = lib.raycast.cam(511, 4, 10.0)

            if hit then
                SetEntityCoords(currentProp, coords.x, coords.y, coords.z)
                SetEntityHeading(currentProp, currentHeading)

                -- Controls
                if IsControlJustPressed(0, 14) then     -- Scroll Down
                    currentHeading = currentHeading - 5.0
                elseif IsControlJustPressed(0, 15) then -- Scroll Up
                    currentHeading = currentHeading + 5.0
                end

                if IsControlJustPressed(0, 18) then -- Enter (Confirm)
                    placingATM = false
                    local finalCoords = { x = coords.x, y = coords.y, z = coords.z, h = currentHeading }

                    -- Check limits and save on server
                    TriggerServerEvent('unicore_banking:server:placeATM', model, finalCoords)

                    DeleteEntity(currentProp)
                    lib.hideTextUI()
                end
            end

            if IsControlJustPressed(0, 177) then -- Backspace (Cancel)
                placingATM = false
                DeleteEntity(currentProp)
                lib.hideTextUI()
                lib.notify({ title = 'Cancelled', description = 'ATM placement cancelled.', type = 'error' })
            end
        end
    end)
end)

-- ============================================================================
-- [2] GELDKASSETTEN SHOP ZONEN
-- Spieler können hier Kassetten mit Bankgeld kaufen (ox_target Sphere Zone)
-- ============================================================================

---@param shopCfg table
local function setupCassetteShop(shopCfg)
    local zoneName = 'cassette_shop_' .. tostring(shopCfg.coords.x)

    -- Blip auf der Karte setzen
    local blip = AddBlipForCoord(shopCfg.coords.x, shopCfg.coords.y, shopCfg.coords.z)
    SetBlipSprite(blip, shopCfg.blip.sprite)
    SetBlipColour(blip, shopCfg.blip.color)
    SetBlipScale(blip, shopCfg.blip.scale)
    SetBlipAsShortRange(blip, true)

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(shopCfg.blip.label or "Shop")
    EndTextCommandSetBlipName(blip)

    print("[Banking DEBUG] Created Cassette Shop Blip at", shopCfg.coords.x, shopCfg.coords.y)

    -- ox_target Zone registrieren
    exports.ox_target:addSphereZone({
        coords = shopCfg.coords,
        radius = shopCfg.radius,
        options = {
            {
                name = zoneName,
                icon = 'fas fa-cash-register',
                label = 'Geldkassetten kaufen',
                distance = shopCfg.radius + 0.5,
                onSelect = function()
                    local types = Config.ATMTycoon.CassetteTypes
                    local maxBuy = Config.ATMTycoon.MaxCassettesPerBuy or 10
                    if not types or #types == 0 then return end

                    -- Schritt 1: Kassettentyp wählen
                    local typeOptions = {}
                    for i, t in ipairs(types) do
                        typeOptions[i] = string.format('%s — %d€ / Stück', t.label, t.price)
                    end

                    local choice = lib.alertDialog({
                        header = '🏧 Geldkassetten Shop',
                        content = 'Wähle die Kassettengröße:\n\n' ..
                            '■ **Klein** — 5.000€ pro Stück\n' ..
                            '■ **Mittel** — 20.000€ pro Stück\n' ..
                            '■ **Groß** — 50.000€ pro Stück',
                        centered = true,
                        cancel = true,
                        labels = { cancel = 'Abbrechen', confirm = 'Weiter' }
                    })
                    if choice ~= 'confirm' then return end

                    -- Schritt 2: inputDialog mit Typ-Auswahl + Anzahl
                    local input = lib.inputDialog(
                        '🏧 Geldkassetten kaufen',
                        {
                            {
                                type = 'select',
                                label = 'Kassettentyp',
                                options = (function()
                                    local opts = {}
                                    for _, t in ipairs(types) do
                                        opts[#opts + 1] = {
                                            label = string.format('%s — %d€', t.label, t.price),
                                            value = t.itemName
                                        }
                                    end
                                    return opts
                                end)(),
                                required = true,
                            },
                            {
                                type = 'number',
                                label = 'Anzahl (max. ' .. maxBuy .. ')',
                                min = 1,
                                max = maxBuy,
                                default = 1,
                                required = true,
                                icon = 'box'
                            }
                        }
                    )

                    if not input or not input[1] or not input[2] then return end

                    local itemName = input[1]
                    local amount   = math.floor(tonumber(input[2]) or 0)
                    if amount < 1 then return end

                    TriggerServerEvent('unicore_banking:server:buyCassettes', itemName, amount)
                end
            }
        },
        debug = Config.Debug
    })
end

-- Alle konfigurierten Shops aufbauen
CreateThread(function()
    while not exports.ox_target do
        Wait(100)
    end

    if Config.ATMTycoon and Config.ATMTycoon.CassetteShops then
        for _, shop in ipairs(Config.ATMTycoon.CassetteShops) do
            setupCassetteShop(shop)
        end
    end
end)
