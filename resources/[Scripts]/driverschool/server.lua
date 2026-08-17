QBCore = nil
if GetResourceState('qb-core') == 'started' then
    QBCore = exports['qb-core']:GetCoreObject()
end

if not Lang or not Lang.t then
    Lang = {}
    function Lang:t(key, data)
        local keys = {}
        for k in string.gmatch(key, "[^.]+") do
            table.insert(keys, k)
        end
        local current = Translations
        if not current then return key end
        for _, k in ipairs(keys) do
            if current[k] then
                current = current[k]
            else
                return key
            end
        end
        if type(current) == 'string' then
            local str = current
            if data then
                for k, v in pairs(data) do
                    str = str:gsub("%%{" .. k .. "}", tostring(v))
                end
            end
            return str
        end
        return key
    end
end

local function GetPlayer(source)
    if QBCore then
        return QBCore.Functions.GetPlayer(source)
    else
        return exports.qbx_core:GetPlayer(source)
    end
end

local function notify(src, msg, type)
    if QBCore then
        TriggerClientEvent('QBCore:Notify', src, msg, type)
    else
        exports.qbx_core:Notify(src, msg, type)
    end
end

RegisterNetEvent('driverschool:server:payTest', function(price, type)
	local src = source
	local isIllegal = false
	pcall(function()
		isIllegal = exports['bw_illegal_entry']:IsIllegalImmigrant(src)
	end)
	if isIllegal then
		TriggerClientEvent('bw_illegal_entry:client:showBanner', src,
			"ANMELDUNG ABGELEHNT",
			"Du besitzt keinen legalen Aufenthaltstitel in Baden-Württemberg! Eine Führerscheinprüfung kann ohne offizielle Papiere nicht absolviert werden.",
			"ILLEGALER STATUS",
			"fa-solid fa-id-card",
			"red",
			8000
		)
		return
	end

	local Player = GetPlayer(src)
	if not Player then return end

	local licences = Player.PlayerData.metadata['licences'] or {}
	if type ~= 'N' and not licences.N then
		notify(src, Lang:t('info.you_have_not_passed_the_theory_test'), 'error')
		return
	end

	if type == 'B' and (licences.B or licences.driver) then
		notify(src, "Du hast diesen Führerschein bereits!", 'error')
		return
	elseif type ~= 'N' and type ~= 'B' and licences[type] then
		notify(src, "Du hast diesen Führerschein bereits!", 'error')
		return
	end

	local bankBalance = Player.PlayerData.money['bank']
	local cashBalance = Player.PlayerData.money['cash']	
	if bankBalance >= price then
		Player.Functions.RemoveMoney('bank', price, 'Pay the driving school test fee')
		TriggerClientEvent('driverschool:client:startTest', src, type)
	elseif cashBalance >= price then
		Player.Functions.RemoveMoney('cash', price, 'Pay the driving school test fee')
		TriggerClientEvent('driverschool:client:startTest', src, type)
	else
		notify(src, Lang:t('error.you_dont_have_enough_money'), 'error')
	end
end)

RegisterNetEvent('driverschool:server:addLicense', function(type)
	local src = source
    local Player = GetPlayer(src)
	if not Player then return end
	
	local currentLicences = Player.PlayerData.metadata['licences'] or {}
    local licenses = {
		['N'] = currentLicences.N,
		['A'] = currentLicences.A,
		['B'] = currentLicences.B,
		['C'] = currentLicences.C,
		['D'] = currentLicences.D,
		['E'] = currentLicences.E,
		['F'] = currentLicences.F,
		['G'] = currentLicences.G,
		['driver'] = currentLicences.driver,
        ['business'] = currentLicences.business,
        ['weapon'] = currentLicences.weapon
	}
	if type == 'N' then
		licenses = {
			['N'] = true,
			['A'] = currentLicences.A,
			['B'] = currentLicences.B,
			['C'] = currentLicences.C,
			['D'] = currentLicences.D,
			['E'] = currentLicences.E,
			['F'] = currentLicences.F,
			['G'] = currentLicences.G,
			['driver'] = currentLicences.driver,
			['business'] = currentLicences.business,
			['weapon'] = currentLicences.weapon
		}
	elseif type == 'A' then
		licenses = {
			['N'] = currentLicences.N,
			['A'] = true,
			['B'] = currentLicences.B,
			['C'] = currentLicences.C,
			['D'] = currentLicences.D,
			['E'] = currentLicences.E,
			['F'] = currentLicences.F,
			['G'] = currentLicences.G,
			['driver'] = currentLicences.driver,
			['business'] = currentLicences.business,
			['weapon'] = currentLicences.weapon
		}
	elseif type == 'B' then
		licenses = {
			['N'] = currentLicences.N,
			['A'] = currentLicences.A,
			['B'] = true,
			['C'] = currentLicences.C,
			['D'] = currentLicences.D,
			['E'] = currentLicences.E,
			['F'] = currentLicences.F,
			['G'] = currentLicences.G,
			['driver'] = true,
			['business'] = currentLicences.business,
			['weapon'] = currentLicences.weapon
		}
	elseif type == 'C' then
		licenses = {
			['N'] = currentLicences.N,
			['A'] = currentLicences.A,
			['B'] = currentLicences.B,
			['C'] = true,
			['D'] = currentLicences.D,
			['E'] = currentLicences.E,
			['F'] = currentLicences.F,
			['G'] = currentLicences.G,
			['driver'] = currentLicences.driver,
			['business'] = currentLicences.business,
			['weapon'] = currentLicences.weapon
		}
	elseif type == 'D' then
		licenses = {
			['N'] = currentLicences.N,
			['A'] = currentLicences.A,
			['B'] = currentLicences.B,
			['C'] = currentLicences.C,
			['D'] = true,
			['E'] = currentLicences.E,
			['F'] = currentLicences.F,
			['G'] = currentLicences.G,
			['driver'] = currentLicences.driver,
			['business'] = currentLicences.business,
			['weapon'] = currentLicences.weapon
		}
	elseif type == 'E' then
		licenses = {
			['N'] = currentLicences.N,
			['A'] = currentLicences.A,
			['B'] = currentLicences.B,
			['C'] = currentLicences.C,
			['D'] = currentLicences.D,
			['E'] = true,
			['F'] = currentLicences.F,
			['G'] = currentLicences.G,
			['driver'] = currentLicences.driver,
			['business'] = currentLicences.business,
			['weapon'] = currentLicences.weapon
		}
	elseif type == 'F' then
		licenses = {
			['N'] = currentLicences.N,
			['A'] = currentLicences.A,
			['B'] = currentLicences.B,
			['C'] = currentLicences.C,
			['D'] = currentLicences.D,
			['E'] = currentLicences.E,
			['F'] = true,
			['G'] = currentLicences.G,
			['driver'] = currentLicences.driver,
			['business'] = currentLicences.business,
			['weapon'] = currentLicences.weapon
		}
	elseif type == 'G' then
		licenses = {
			['N'] = currentLicences.N,
			['A'] = currentLicences.A,
			['B'] = currentLicences.B,
			['C'] = currentLicences.C,
			['D'] = currentLicences.D,
			['E'] = currentLicences.E,
			['F'] = currentLicences.F,
			['G'] = true,
			['driver'] = currentLicences.driver,
			['business'] = currentLicences.business,
			['weapon'] = currentLicences.weapon
		}
	end
    Player.Functions.SetMetaData('licences', licenses)

    local info = {}
	info.firstname = Player.PlayerData.charinfo.firstname
	info.lastname = Player.PlayerData.charinfo.lastname
	info.birthdate = Player.PlayerData.charinfo.birthdate
	
	local activeLicenses = {}
	if licenses.A then table.insert(activeLicenses, "A") end
	if licenses.B or licenses.driver then table.insert(activeLicenses, "B") end
	if licenses.C then table.insert(activeLicenses, "C") end
	if licenses.D then table.insert(activeLicenses, "D") end
	if licenses.E then table.insert(activeLicenses, "E") end
	if licenses.F then table.insert(activeLicenses, "F") end
	if licenses.G then table.insert(activeLicenses, "G") end
	
	info.type = table.concat(activeLicenses, ", ")

	if type ~= 'N' then
		local hasLicense = false
		if GetResourceState('ox_inventory') == 'started' then
			local items = exports.ox_inventory:GetSlotsWithItem(src, 'driver_license')
			if items and #items > 0 then
				local slot = items[1]
				local metadata = slot.metadata or {}
				metadata.type = info.type
				exports.ox_inventory:SetMetadata(src, slot.slot, metadata)
				hasLicense = true
			end
		end

		if not hasLicense then
			Player.Functions.AddItem('driver_license', 1, nil, info)
			if QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items['driver_license'] then
				TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items['driver_license'], 'add')
			end
		end
	end
end)

RegisterNetEvent('driverschool:server:giveVehicleKeys', function(netId)
	local src = source
	local vehicle = NetworkGetEntityFromNetworkId(netId)
	if GetResourceState('qbx_vehiclekeys') == 'started' then
		exports.qbx_vehiclekeys:GiveKeys(src, vehicle)
	end
end)
