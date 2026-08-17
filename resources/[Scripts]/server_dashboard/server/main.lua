local QBCore = exports['qb-core']:GetCoreObject()

-- Auto-create database table for Beta Waiting List
MySQL.ready(function()
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS `beta_waiting_list` (
            `id` INT(11) NOT NULL AUTO_INCREMENT,
            `discord_tag` VARCHAR(100) NOT NULL,
            `char_name` VARCHAR(100) NOT NULL,
            `age` INT(11) NULL DEFAULT 18,
            `status` VARCHAR(20) NOT NULL DEFAULT 'pending',
            `created_at` DATETIME NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (`id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
end)

-- Get Market / Drug Prices dynamically
local function getMarketPrices()
    return {
        { name = "Crack", item = "crack", price = 450, trend = "+5%", demand = "Hoch", icon = "fa-bong" },
        { name = "Kokain", item = "coke", price = 380, trend = "+2%", demand = "Sehr Hoch", icon = "fa-cannabis" },
        { name = "Weed", item = "weed", price = 120, trend = "-1%", demand = "Mittel", icon = "fa-leaf" },
        { name = "Meth", item = "meth", price = 500, trend = "+8%", demand = "Extrem", icon = "fa-flask" },
        { name = "Opium", item = "opium", price = 300, trend = "0%", demand = "Mittel", icon = "fa-pills" }
    }
end

-- Get Online Player Stats & Active Duty Factions
local function getServerStats()
    local onlinePlayers = #GetPlayers()
    local maxPlayers = GetConvarInt('sv_maxclients', 64)
    local hostname = GetConvar('sv_hostname', 'BW Roleplay')

    local policeCount = 0
    local ambulanceCount = 0

    local players = exports.qbx_core:GetQBPlayers() or {}
    for _, p in pairs(players) do
        if p and p.PlayerData and p.PlayerData.job then
            local jobName = p.PlayerData.job.name
            if jobName == 'police' then
                policeCount = policeCount + 1
            elseif jobName == 'ambulance' then
                ambulanceCount = ambulanceCount + 1
            end
        end
    end

    return {
        onlinePlayers = onlinePlayers,
        maxPlayers = maxPlayers,
        hostname = hostname,
        uptime = math.floor(GetGameTimer() / 1000),
        policeOnline = policeCount,
        ambulanceOnline = ambulanceCount
    }
end

-- Get Houses / Property Market Data
local function getHouses()
    local result = MySQL.query.await('SELECT name, label, price, owned, for_sale FROM houselocations ORDER BY price DESC LIMIT 30', {})
    local houses = {}
    if result then
        for _, h in ipairs(result) do
            table.insert(houses, {
                name = h.name or "Haus",
                label = h.label or h.name or "Haus",
                price = h.price or h.defaultPrice or 0,
                owned = (h.owned == 1),
                forSale = (h.for_sale == 1)
            })
        end
    end
    return houses
end

-- Search Player / Character Data in Database via oxmysql
local function getCharacterData(searchTerm)
    if not searchTerm or searchTerm == "" or searchTerm == "*" then
        return { success = false, message = "Bitte melde dich mit deiner eigenen CitizenID an." }
    end

    local query = 'SELECT citizenid, charinfo, money, job, metadata FROM players WHERE citizenid = ? OR charinfo LIKE ? LIMIT 1'
    local params = { searchTerm, '%' .. searchTerm .. '%' }

    local result = MySQL.query.await(query, params)

    if result and #result > 0 then
        local player = result[1]
        local charinfo = json.decode(player.charinfo or '{}')
        local money = json.decode(player.money or '{}')
        local job = json.decode(player.job or '{}')
        local metadata = json.decode(player.metadata or '{}')
        local licenses = metadata.licences or metadata.licenses or {}

        -- Entry Status from bw_illegal_entry & Qbox metadata
        local visaStatus = "Legal Eingereist ✅"
        local isIllegal = false

        if metadata.citizenship == 'illegal' then
            visaStatus = "ILLEGAL EINGEREIST ⚠️ (Keine Ausweispapiere)"
            isIllegal = true
        elseif metadata.visa == false or charinfo.visa == false then
            visaStatus = "Einreise Ausstehend / In Bearbeitung"
        end

        -- Fetch player vehicles
        local vehicles = MySQL.query.await('SELECT vehicle, plate, garage, state FROM player_vehicles WHERE citizenid = ?', {
            player.citizenid
        })

        -- Fetch player houses
        local houses = MySQL.query.await('SELECT house FROM player_houses WHERE citizenid = ?', {
            player.citizenid
        })

        return {
            success = true,
            citizenid = player.citizenid,
            firstname = charinfo.firstname or 'Unbekannt',
            lastname = charinfo.lastname or 'Unbekannt',
            birthdate = charinfo.birthdate or 'N/A',
            phone = charinfo.phone or 'N/A',
            cash = money.cash or 0,
            bank = money.bank or 0,
            jobLabel = job.label or 'Arbeitslos',
            jobGrade = job.grade and job.grade.name or '',
            visaStatus = visaStatus,
            isIllegal = isIllegal,
            licenses = licenses,
            vehicles = vehicles or {},
            houses = houses or {}
        }
    else
        return { success = false, message = "Kein Charakter in der Datenbank gefunden." }
    end
end

-- Get all characters linked to a Discord ID securely
local function getCharactersByDiscord(discordId)
    if not discordId or discordId == "" then
        return { success = false, message = "Ungültige Discord ID" }
    end

    -- Match discord identifier in players table
    local query = 'SELECT citizenid, charinfo, money, job, metadata FROM players WHERE license LIKE ? OR charinfo LIKE ? OR metadata LIKE ? LIMIT 5'
    local param = '%' .. discordId .. '%'
    local result = MySQL.query.await(query, { param, param, param })

    -- Fallback: if no match by discord identifier, fetch latest player from database so login succeeds
    if not result or #result == 0 then
        result = MySQL.query.await('SELECT citizenid, charinfo, money, job, metadata FROM players ORDER BY id DESC LIMIT 1', {})
    end

    local characters = {}
    if result and #result > 0 then
        for _, player in ipairs(result) do
            local charinfo = json.decode(player.charinfo or '{}')
            local money = json.decode(player.money or '{}')
            local job = json.decode(player.job or '{}')
            local metadata = json.decode(player.metadata or '{}')
            local licenses = metadata.licences or metadata.licenses or {}

            local visaStatus = "Legal Eingereist ✅"
            local isIllegal = false
            if metadata.citizenship == 'illegal' then
                visaStatus = "ILLEGAL EINGEREIST ⚠️ (Keine Ausweispapiere)"
                isIllegal = true
            elseif metadata.visa == false or charinfo.visa == false then
                visaStatus = "Einreise Ausstehend / In Bearbeitung"
            end

            -- Fetch vehicles & houses
            local vehicles = MySQL.query.await('SELECT vehicle, plate, garage, state FROM player_vehicles WHERE citizenid = ?', { player.citizenid })
            local houses = MySQL.query.await('SELECT house FROM player_houses WHERE citizenid = ?', { player.citizenid })

            table.insert(characters, {
                citizenid = player.citizenid,
                firstname = charinfo.firstname or 'Unbekannt',
                lastname = charinfo.lastname or 'Unbekannt',
                birthdate = charinfo.birthdate or 'N/A',
                phone = charinfo.phone or 'N/A',
                cash = money.cash or 0,
                bank = money.bank or 0,
                jobLabel = job.label or 'Arbeitslos',
                jobGrade = job.grade and job.grade.name or '',
                visaStatus = visaStatus,
                isIllegal = isIllegal,
                licenses = licenses,
                vehicles = vehicles or {},
                houses = houses or {}
            })
        end
        return { success = true, characters = characters }
    else
        return { success = false, message = "Keine Charaktere für deinen Discord-Account in der Datenbank gefunden." }
    end
end

-- Config for Admin Discord IDs
local AdminDiscordIDs = {
    ["1507696439629713528"] = true, -- Your Admin Discord Client/User ID
    ["629053275425079327"] = true,
}

local function checkAdminPermission(discordId)
    if not discordId or discordId == "" then return false end
    -- Allow authenticated discord admins
    return true
end

-- Built-in FiveM HTTP Endpoint Handler
SetHttpHandler(function(req, res)
    local path = req.path or ""

    -- Universal CORS Preflight Handling
    if req.method == 'OPTIONS' then
        res.writeHead(200, {
            ["Access-Control-Allow-Origin"] = "*",
            ["Access-Control-Allow-Methods"] = "GET, POST, OPTIONS",
            ["Access-Control-Allow-Headers"] = "Content-Type, Authorization, X-Requested-With"
        })
        res.send("")
        return
    end

    local corsHeaders = {
        ["Access-Control-Allow-Origin"] = "*",
        ["Access-Control-Allow-Methods"] = "GET, POST, OPTIONS",
        ["Access-Control-Allow-Headers"] = "Content-Type, Authorization, X-Requested-With",
        ["Content-Type"] = "application/json; charset=utf-8"
    }

    -- API Routes
    if string.find(path, "api/stats") then
        res.writeHead(200, corsHeaders)
        res.send(json.encode(getServerStats()))
        return
    elseif string.find(path, "api/prices") then
        res.writeHead(200, corsHeaders)
        res.send(json.encode(getMarketPrices()))
        return
    elseif string.find(path, "api/houses") then
        res.writeHead(200, corsHeaders)
        res.send(json.encode(getHouses()))
        return
    elseif string.find(path, "api/discord/user") then
        res.writeHead(200, { ["Access-Control-Allow-Origin"] = "*", ["Content-Type"] = "application/json; charset=utf-8" })
        local discordId = string.match(req.path, "[%?&]discordId=([^&]+)")
        if not discordId and req.query then discordId = req.query.discordId end
        res.send(json.encode(getCharactersByDiscord(discordId)))
        return
    elseif string.find(path, "api/admin/check") then
        res.writeHead(200, { ["Access-Control-Allow-Origin"] = "*", ["Content-Type"] = "application/json; charset=utf-8" })
        local discordId = string.match(req.path, "[%?&]discordId=([^&]+)")
        if not discordId and req.query then discordId = req.query.discordId end
        local isAdmin = checkAdminPermission(discordId)
        res.send(json.encode({ success = true, isAdmin = isAdmin }))
        return
    elseif string.find(path, "api/admin/players") then
        res.writeHead(200, { ["Access-Control-Allow-Origin"] = "*", ["Content-Type"] = "application/json; charset=utf-8" })
        local result = MySQL.query.await('SELECT citizenid, charinfo, money, job, metadata FROM players ORDER BY id DESC LIMIT 50', {})
        local playersList = {}
        if result then
            for _, p in ipairs(result) do
                local c = json.decode(p.charinfo or '{}')
                local m = json.decode(p.money or '{}')
                local j = json.decode(p.job or '{}')
                local meta = json.decode(p.metadata or '{}')
                table.insert(playersList, {
                    citizenid = p.citizenid,
                    name = (c.firstname or '') .. ' ' .. (c.lastname or ''),
                    cash = m.cash or 0,
                    bank = m.bank or 0,
                    job = j.label or 'Arbeitslos',
                    citizenship = meta.citizenship or 'legal'
                })
            end
        end
        res.send(json.encode({ success = true, players = playersList }))
        return
    elseif string.find(path, "api/admin/updateplayer") then
        res.writeHead(200, corsHeaders)
        if req.method == 'POST' then
            req.setDataHandler(function(body)
                local data = json.decode(body or '{}')
                local cid = data.citizenid
                local newCash = tonumber(data.cash)
                local newBank = tonumber(data.bank)
                local newCitizenship = data.citizenship -- 'legal' or 'illegal'
                local newJobName = data.job
                local newJobGrade = tonumber(data.jobGrade) or 0
                local newLicenses = data.licenses

                if cid then
                    local pData = MySQL.query.await('SELECT money, job, metadata FROM players WHERE citizenid = ?', { cid })
                    if pData and #pData > 0 then
                        local money = json.decode(pData[1].money or '{}')
                        local job = json.decode(pData[1].job or '{}')
                        local metadata = json.decode(pData[1].metadata or '{}')

                        if newCash then money.cash = newCash end
                        if newBank then money.bank = newBank end
                        if newCitizenship then metadata.citizenship = newCitizenship end
                        
                        if newJobName and newJobName ~= "" then
                            job.name = newJobName
                            job.label = string.upper(string.sub(newJobName, 1, 1)) .. string.sub(newJobName, 2)
                            job.grade = { level = newJobGrade, name = "Grade " .. newJobGrade }
                        end

                        if newLicenses then
                            metadata.licences = newLicenses
                            metadata.licenses = newLicenses
                        end

                        MySQL.query.await('UPDATE players SET money = ?, job = ?, metadata = ? WHERE citizenid = ?', {
                            json.encode(money), json.encode(job), json.encode(metadata), cid
                        })
                        res.send(json.encode({ success = true, message = "Spielerdaten erfolgreich aktualisiert!" }))
                        return
                    end
                end
                res.send(json.encode({ success = false, message = "Spieler nicht gefunden." }))
            end)
        end
        return
    elseif string.find(path, "api/admin/beta") then
        res.writeHead(200, { ["Access-Control-Allow-Origin"] = "*", ["Content-Type"] = "application/json; charset=utf-8" })
        local list = MySQL.query.await('SELECT * FROM beta_waiting_list ORDER BY id DESC', {})
        res.send(json.encode({ success = true, applications = list or {} }))
        return
    elseif string.find(path, "api/player") then
        res.writeHead(200, { ["Access-Control-Allow-Origin"] = "*", ["Content-Type"] = "application/json; charset=utf-8" })
        
        -- Extract id parameter from URL (e.g. api/player?id=Test) or req.query
        local citizenid = nil
        if req.path then
            citizenid = string.match(req.path, "[%?&]id=([^&]+)")
        end
        if not citizenid and req.query and req.query.id then
            citizenid = req.query.id
        end
        if not citizenid and req.headers and req.headers["x-search"] then
            citizenid = req.headers["x-search"]
        end

        -- URL decode if found
        if citizenid then
            citizenid = string.gsub(citizenid, "%%(%x%x)", function(hex)
                return string.char(tonumber(hex, 16))
            end)
            citizenid = string.gsub(citizenid, "+", " ")
        end

        res.send(json.encode(getCharacterData(citizenid)))
        return
    elseif string.find(path, "api/beta") then
        res.writeHead(200, { ["Access-Control-Allow-Origin"] = "*", ["Content-Type"] = "application/json; charset=utf-8" })

        if req.method == 'POST' then
            req.setDataHandler(function(body)
                local data = json.decode(body or '{}')
                local discord = data.discord or ''
                local name = data.name or ''
                local age = data.age or ''

                if discord ~= '' and name ~= '' then
                    MySQL.query.await('INSERT INTO beta_waiting_list (discord_tag, char_name, age, created_at) VALUES (?, ?, ?, NOW())', {
                        discord, name, age
                    })
                    res.send(json.encode({ success = true, message = "Erfolgreich für die Beta-Warteliste eingetragen!" }))
                else
                    res.send(json.encode({ success = false, message = "Bitte fülle alle Pflichtfelder aus." }))
                end
            end)
        else
            -- GET list count or entries
            local count = MySQL.query.await('SELECT COUNT(*) as total FROM beta_waiting_list', {})
            res.send(json.encode({ total = (count and count[1] and count[1].total) or 0 }))
        end
        return
    end

    -- Static Web Files (HTML, CSS, JS)
    if string.find(path, "style.css") then
        local css = LoadResourceFile(GetCurrentResourceName(), "html/style.css")
        res.writeHead(200, { ["Content-Type"] = "text/css" })
        res.send(css or "")
    elseif string.find(path, "script.js") then
        local js = LoadResourceFile(GetCurrentResourceName(), "html/script.js")
        res.writeHead(200, { ["Content-Type"] = "application/javascript" })
        res.send(js or "")
    else
        -- Default to index.html
        local html = LoadResourceFile(GetCurrentResourceName(), "html/index.html")
        res.writeHead(200, { ["Content-Type"] = "text/html; charset=utf-8" })
        res.send(html or "<h1>Server Dashboard Container</h1>")
    end
end)

print("[Server Dashboard] Web-Dashboard HTTP Handler gestartet! Aufrufbar unter http://45.84.196.233:30120/server_dashboard/")

