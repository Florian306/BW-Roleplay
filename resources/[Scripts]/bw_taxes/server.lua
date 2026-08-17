-- Datenbank-Patch beim Start ausführen
CreateThread(function()
    MySQL.query([[
        ALTER TABLE player_vehicles ADD COLUMN IF NOT EXISTS insured TINYINT(1) DEFAULT 0
    ]], {}, function(success)
        if success then
            print("^2[bw_taxes] Spalte 'insured' erfolgreich in player_vehicles hinzugefügt oder existiert bereits.^0")
        end
    end)
end)

-- Hilfsfunktion: Kürzung von Zahlen für NUI
local function formatNumber(val)
    return tostring(math.floor(val))
end

-- Menü öffnen und Daten senden
RegisterNetEvent('bw_taxes:server:openMenu', function()
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local citizenId = player.PlayerData.citizenid
    local krankenStatus = player.PlayerData.metadata.krankenversicherung or false

    -- Fahrzeuge aus der Datenbank holen
    local vehicles = MySQL.query.await('SELECT plate, vehicle, insured FROM player_vehicles WHERE citizenid = ?', { citizenId })
    local fahrzeuge = {}

    if vehicles then
        for i = 1, #vehicles do
            local vehicleData = vehicles[i]
            local label = vehicleData.vehicle or "Unbekannt"
            
            fahrzeuge[#fahrzeuge + 1] = {
                plate = vehicleData.plate,
                label = label:upper(),
                insured = vehicleData.insured == 1 or vehicleData.insured == true
            }
        end
    end

    TriggerClientEvent('bw_taxes:client:openMenu', src, {
        krankenStatus = krankenStatus,
        fahrzeuge = fahrzeuge
    })
end)

-- Krankenversicherung umschalten
RegisterNetEvent('bw_taxes:server:toggleKranken', function(state)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    player.Functions.SetMetaData('krankenversicherung', state)
    
    if state then
        exports.qbx_core:Notify(src, 'Du hast eine Krankenversicherung abgeschlossen.', 'success')
    else
        exports.qbx_core:Notify(src, 'Du hast deine Krankenversicherung gekündigt.', 'warning')
    end
end)

-- Fahrzeugversicherung umschalten
RegisterNetEvent('bw_taxes:server:toggleFahrzeug', function(plate, state)
    local src = source
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return end

    local citizenId = player.PlayerData.citizenid
    local stateInt = state and 1 or 0

    local affectedRows = MySQL.update.await('UPDATE player_vehicles SET insured = ? WHERE plate = ? AND citizenid = ?', {
        stateInt, plate, citizenId
    })

    if affectedRows > 0 then
        if state then
            exports.qbx_core:Notify(src, ('Haftpflicht für Fahrzeug [%s] abgeschlossen.'):format(plate), 'success')
        else
            exports.qbx_core:Notify(src, ('Haftpflicht für Fahrzeug [%s] gekündigt.'):format(plate), 'warning')
        end
    else
        exports.qbx_core:Notify(src, 'Fehler beim Ändern des Versicherungsstatus.', 'error')
    end
end)

-- Steuer- und Versicherungs-Schleife
CreateThread(function()
    while true do
        Wait(Config.SteuerIntervall * 60 * 1000)
        
        local players = GetPlayers()
        for i = 1, #players do
            local src = tonumber(players[i])
            local player = exports.qbx_core:GetPlayer(src)
            
            if player then
                local citizenId = player.PlayerData.citizenid
                local cash = player.Functions.GetMoney('cash') or 0
                local bank = player.Functions.GetMoney('bank') or 0
                
                -- 1. Bargeldsteuer berechnen
                local bargeldSteuer = 0
                if cash > Config.Steuern.bargeld.limit then
                    bargeldSteuer = math.floor((cash - Config.Steuern.bargeld.limit) * Config.Steuern.bargeld.satz)
                end
                
                -- 2. Banksteuer (Vermögenssteuer) berechnen
                local bankSteuer = 0
                if bank > Config.Steuern.bank.limit then
                    bankSteuer = math.floor((bank - Config.Steuern.bank.limit) * Config.Steuern.bank.satz)
                end
                
                -- Fahrzeuge aus DB laden
                local vehicles = MySQL.query.await('SELECT insured FROM player_vehicles WHERE citizenid = ?', { citizenId }) or {}
                local fahrzeugAnzahl = #vehicles
                local versicherteFahrzeuge = 0
                
                for j = 1, fahrzeugAnzahl do
                    if vehicles[j].insured == 1 or vehicles[j].insured == true then
                        versicherteFahrzeuge = versicherteFahrzeuge + 1
                    end
                end
                
                -- 3. Kfz-Besitzsteuer berechnen
                local fahrzeugSteuer = fahrzeugAnzahl * Config.Steuern.fahrzeug.steuerProFahrzeug
                
                -- 4. Versicherungen berechnen
                local krankenKosten = 0
                if player.PlayerData.metadata.krankenversicherung then
                    krankenKosten = Config.Versicherung.kranken.kosten
                end
                
                local kfzVersicherungsKosten = versicherteFahrzeuge * Config.Versicherung.fahrzeug.kostenProFahrzeug
                
                -- Gesamtsummen
                local gesamtSteuern = bargeldSteuer + bankSteuer + fahrzeugSteuer
                local gesamtVersicherungen = krankenKosten + kfzVersicherungsKosten
                local gesamtabzug = gesamtSteuern + gesamtVersicherungen
                
                if gesamtabzug > 0 then
                    -- Geld abziehen (Bankkonto)
                    player.Functions.RemoveMoney('bank', gesamtabzug, "Steuern & Versicherungen")
                    
                    -- Unicore Banking Integration
                    if GetResourceState('unicore_banking') == 'started' then
                        pcall(function()
                            -- Kontonummer des Spielers holen
                            local accounts = MySQL.query.await('SELECT account_number FROM bank_accounts WHERE identifier = ? AND account_type = ?', { citizenId, 'personal' })
                            local accNum = accounts and accounts[1] and accounts[1].account_number
                            
                            if accNum then
                                -- Detail-Aufschlüsselung für das Banking-NUI erstellen
                                local taxDetails = {}
                                if bargeldSteuer > 0 then taxDetails["Bargeldsteuer"] = string.format("%.2f €", bargeldSteuer) end
                                if bankSteuer > 0 then taxDetails["Vermögenssteuer"] = string.format("%.2f €", bankSteuer) end
                                if fahrzeugSteuer > 0 then taxDetails["Kfz-Steuer"] = string.format("%.2f € (%d Fahrzeuge)", fahrzeugSteuer, #eigeneliste) end
                                if krankenKosten > 0 then taxDetails["Krankenversicherung"] = string.format("%.2f €", krankenKosten) end
                                if kfzVersicherungsKosten > 0 then taxDetails["Kfz-Versicherung"] = string.format("%.2f € (%d versichert)", kfzVersicherungsKosten, versicherteFahrzeuge) end

                                exports['unicore_banking']:LogTransaction({
                                    from_account = "Finanzamt",
                                    to_account = accNum,
                                    from_identifier = "state",
                                    to_identifier = citizenId,
                                    amount = gesamtabzug,
                                    type = 'fee',
                                    description = 'Abbuchung: Steuern & Versicherungen',
                                    metadata = json.encode({ tax_details = taxDetails })
                                })
                                -- NUI Refresh für Banking
                                TriggerClientEvent('unicore_banking:client:refreshSavings', src)
                            end
                        end)
                    end
                    
                    -- Detaillierte Benachrichtigung senden
                    local msg = ("^2--- STEUERBESCHEID ---^7\n")
                    if bargeldSteuer > 0 then msg = msg .. ("Bargeldsteuer: ^1-%s €^7\n"):format(bargeldSteuer) end
                    if bankSteuer > 0 then msg = msg .. ("Vermögenssteuer: ^1-%s €^7\n"):format(bankSteuer) end
                    if fahrzeugSteuer > 0 then msg = msg .. ("Kfz-Steuer (%s Autos): ^1-%s €^7\n"):format(fahrzeugAnzahl, fahrzeugSteuer) end
                    if krankenKosten > 0 then msg = msg .. ("Krankenversicherung: ^1-%s €^7\n"):format(krankenKosten) end
                    if kfzVersicherungsKosten > 0 then msg = msg .. ("Kfz-Versicherung (%s Autos): ^1-%s €^7\n"):format(versicherteFahrzeuge, kfzVersicherungsKosten) end
                    msg = msg .. ("-----------------------\nGesamtabzug: ^1-%s €^7"):format(gesamtabzug)
                    
                    TriggerClientEvent('chat:addMessage', src, {
                        color = { 0, 255, 0 },
                        multiline = true,
                        args = { "Finanzamt", msg }
                    })
                end
            end
        end
    end
end)
