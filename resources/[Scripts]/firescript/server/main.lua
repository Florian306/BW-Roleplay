--================================--
--       FIRE SCRIPT v2.0.0       --
--  by GIMI (+ foregz, Albo1125)  --
--      License: GNU GPL 3.0      --
--================================--

--================================--
--         VERSION CHECK          --
--================================--

Version = GetResourceMetadata(GetCurrentResourceName(), "version")
LatestVersionFeed = "https://api.github.com/repos/gimicze/firescript/releases/latest"

Citizen.CreateThread(
	checkVersion
)

--================================--
--          INITIALIZE            --
--================================--

function onResourceStart(resourceName)
	if (GetCurrentResourceName() == resourceName) then
		
		Fire:loadScenarios()
		if Config.Fire.spawner.enableOnStartup and Config.Fire.spawner.interval then
			if not Fire:startSpawner() then
				TriggerClientEvent('ox_lib:notify', 0, { description = "Couldn't start fire spawner.", type = 'info' })
			end
		end

	elseif Config.Dispatch.enableFramework == 3 then
		-- Qbox Implementation
		AddEventHandler(
			'qbx_core:server:onPlayerLoaded',
			function(player)
				if player.PlayerData.job.onduty and allowedJobs[player.PlayerData.job.name] then
					Dispatch:subscribe(player.PlayerData.source, firefighterJobs[player.PlayerData.job.name])
				end
			end
		)

		AddEventHandler(
			'qbx_core:server:onJobUpdate',
			function(source, job)
				if allowedJobs[job.name] and job.onduty then
					Dispatch:subscribe(source, firefighterJobs[job.name])
				else
					Dispatch:unsubscribe(source)
				end
			end
		)

	end
end

RegisterNetEvent('onResourceStart')
AddEventHandler(
	'onResourceStart',
	onResourceStart
)

--================================--
--           CLEAN-UP             --
--================================--

function onPlayerDropped()
	
	Dispatch:unsubscribe(source)
end

RegisterNetEvent('playerDropped')
AddEventHandler(
	'playerDropped',
	onPlayerDropped
)

--================================--
--           COMMANDS             --
--================================--

RegisterNetEvent('fireManager:command:startfire')
AddEventHandler(
	'fireManager:command:startfire',
	function(coords, maxSpread, chance, triggerDispatch, dispatchMessage)
		if not IsPlayerAceAllowed(source, "firescript.start") then
			TriggerClientEvent('ox_lib:notify', source, { description = "Insufficient permissions.", type = 'info' })
			return
		end

		local _source = source

		local maxSpread = (maxSpread ~= nil and tonumber(maxSpread) ~= nil) and tonumber(maxSpread) or Config.Fire.maximumSpreads
		local chance = (chance ~= nil and tonumber(chance) ~= nil) and tonumber(chance) or Config.Fire.fireSpreadChance

		local fireIndex = Fire:create(coords, maxSpread, chance)

		TriggerClientEvent('ox_lib:notify', source, { description = "Spawned fire #" .. fireIndex, type = 'info' })

		if triggerDispatch then
			if Config.Dispatch.toneSources and type(Config.Dispatch.toneSources) == "table" then
				TriggerClientEvent('fireClient:playTone', -1)
			end
			
			Citizen.SetTimeout(
				Config.Dispatch.timeout,
				function()
					if Config.Dispatch.enabled and not Config.Dispatch.disableCalls then
						if dispatchMessage then
							Dispatch:create(dispatchMessage, coords)
						else
							Dispatch.expectingInfo[_source] = true
							TriggerClientEvent('fd:dispatch', _source, coords)
						end
					end
				end
			)
		end
	end
)

RegisterNetEvent('fireManager:command:registerscenario')
AddEventHandler(
	'fireManager:command:registerscenario',
	function(coords)
		if not IsPlayerAceAllowed(source, "firescript.manage") then
			TriggerClientEvent('ox_lib:notify', source, { description = "Insufficient permissions.", type = 'info' })
			return
		end

		local scenarioID = Fire:register(coords)

		TriggerClientEvent('ox_lib:notify', source, { description = "Created scenario #" .. scenarioID, type = 'info' })
	end
)

RegisterNetEvent('fireManager:command:addflame')
AddEventHandler(
	'fireManager:command:addflame',
	function(scenarioID, coords, spread, chance)
		if not IsPlayerAceAllowed(source, "firescript.manage") then
			TriggerClientEvent('ox_lib:notify', source, { description = "Insufficient permissions.", type = 'info' })
			return
		end

		local scenarioID = tonumber(scenarioID)
		local spread = tonumber(spread)
		local chance = tonumber(chance)

		if not (coords and scenarioID and spread and chance) then
			return
		end

		local flameID = Fire:addFlame(scenarioID, coords, spread, chance)

		if not flameID then
			TriggerClientEvent('ox_lib:notify', source, { description = "No such scenario.", type = 'info' })
			return
		end

		TriggerClientEvent('ox_lib:notify', source, { description = "Added flame #" .. flameID, type = 'info' })
	end
)

lib.addCommand('stopfire', {
    help = 'stopfire',
    restricted = 'command.firescript',
}, function(source, source, args, rawCommand)

		if not IsPlayerAceAllowed(source, "firescript.stop") then
			TriggerClientEvent('ox_lib:notify', source, { description = "Insufficient permissions.", type = 'info' })
			return
		end

		local fireIndex = tonumber(args[1])

		if not fireIndex then
			return
		end

		if Fire:remove(fireIndex) then
			TriggerClientEvent('ox_lib:notify', source, { description = "Stopping fire #" .. fireIndex, type = 'info' })
			TriggerClientEvent('ox_lib:notify', source, { description = , type = 'info' })
		end
	
end)

lib.addCommand('stopallfires', {
    help = 'stopallfires',
    restricted = 'command.firescript',
}, function(source, source, args, rawCommand)

		if not IsPlayerAceAllowed(source, "firescript.stop") then
			TriggerClientEvent('ox_lib:notify', source, { description = "Insufficient permissions.", type = 'info' })
			return
		end

		Fire:removeAll()

		TriggerClientEvent('ox_lib:notify', source, { description = "Stopping fires", type = 'info' })
		TriggerClientEvent('ox_lib:notify', source, { description = , type = 'info' })
	
end)

lib.addCommand('removeflame', {
    help = 'removeflame',
    restricted = 'command.firescript',
}, function(source, source, args, rawCommand)

		if not IsPlayerAceAllowed(source, "firescript.manage") then
			TriggerClientEvent('ox_lib:notify', source, { description = "Insufficient permissions.", type = 'info' })
			return
		end

		local scenarioID = tonumber(args[1])
		local flameID = tonumber(args[2])

		if not (scenarioID and flameID) then
			return
		end

		local success = Fire:deleteFlame(scenarioID, flameID)

		if not success then
			TriggerClientEvent('ox_lib:notify', source, { description = "No such fire or flame registered.", type = 'info' })
			return
		end

		TriggerClientEvent('ox_lib:notify', source, { description = "Removed flame #" .. flameID, type = 'info' })
	
end)

lib.addCommand('removescenario', {
    help = 'removescenario',
    restricted = 'command.firescript',
}, function(source, source, args, rawCommand)

		if not IsPlayerAceAllowed(source, "firescript.manage") then
			TriggerClientEvent('ox_lib:notify', source, { description = "Insufficient permissions.", type = 'info' })
			return
		end
		local scenarioID = tonumber(args[1])
		if not scenarioID then
			return
		end

		local success = Fire:deleteScenario(scenarioID)

		if not success then
			TriggerClientEvent('ox_lib:notify', source, { description = "No such scenario.", type = 'info' })
			return
		end

		TriggerClientEvent('ox_lib:notify', source, { description = "Removed scenario #" .. scenarioID, type = 'info' })
	
end)

lib.addCommand('startscenario', {
    help = 'startscenario',
    restricted = 'command.firescript',
}, function(source, source, args, rawCommand)

		if not IsPlayerAceAllowed(source, "firescript.start") then
			TriggerClientEvent('ox_lib:notify', source, { description = "Insufficient permissions.", type = 'info' })
			return
		end
		
		local scenarioID = tonumber(args[1])
		local triggerDispatch = args[2] == "true"

		if not scenarioID then
			return
		end

		local success = Fire:startScenario(scenarioID, triggerDispatch, source)

		if not success then
			TriggerClientEvent('ox_lib:notify', source, { description = "No such scenario.", type = 'info' })
			return
		end

		TriggerClientEvent('ox_lib:notify', source, { description = "Started scenario #" .. scenarioID, type = 'info' })
	
end)

lib.addCommand('stopscenario', {
    help = 'stopscenario',
    restricted = 'command.firescript',
}, function(source, source, args, rawCommand)

		if not IsPlayerAceAllowed(source, "firescript.stop") then
			TriggerClientEvent('ox_lib:notify', source, { description = "Insufficient permissions.", type = 'info' })
			return
		end
		local _source = source
		local scenarioID = tonumber(args[1])

		if not scenarioID then
			return
		end

		local success = Fire:stopScenario(scenarioID)

		if not success then
			TriggerClientEvent('ox_lib:notify', source, { description = "No such scenario active.", type = 'info' })
			return
		end

		TriggerClientEvent('ox_lib:notify', source, { description = "Stopping scenario #" .. scenarioID, type = 'info' })

		TriggerClientEvent('ox_lib:notify', source, { description = , type = 'info' })
	
end)

lib.addCommand('firewl', {
    help = 'firewl',
    restricted = 'command.firescript',
}, function(source, source, args, rawCommand)

		local action = args[1]
		local serverId = tonumber(args[2])

		if not (action and serverId) or serverId < 1 then
			return
		end

		local identifier = GetPlayerIdentifier(serverId, 0)

		if not identifier then
			TriggerClientEvent('ox_lib:notify', source, { description = "Player not online.", type = 'info' })
			return
		end

		if action == "add" then
			
			TriggerClientEvent('ox_lib:notify', source, { description = ("Added %s to the whitelist.", type = 'info' }):format(GetPlayerName(serverId)))
		elseif action == "remove" then
			
			TriggerClientEvent('ox_lib:notify', source, { description = ("Removed %s from the whitelist.", type = 'info' }):format(GetPlayerName(serverId)))
		else
			TriggerClientEvent('ox_lib:notify', source, { description = "Invalid action.", type = 'info' })
		end
	
end)

lib.addCommand('firewlreload', {
    help = 'firewlreload',
    restricted = 'command.firescript',
}, function(source, source, args, rawCommand)

		
		TriggerClientEvent('ox_lib:notify', source, { description = "Reloaded whitelist from config.", type = 'info' })
	
end)

lib.addCommand('firewlsave', {
    help = 'firewlsave',
    restricted = 'command.firescript',
}, function(source, source, args, rawCommand)

		
		TriggerClientEvent('ox_lib:notify', source, { description = "Saved whitelist.", type = 'info' })
	
end)

lib.addCommand('firedispatch', {
    help = 'firedispatch',
    restricted = 'command.firescript',
}, function(source, source, args, rawCommand)

		local action = args[1]
		local serverId = tonumber(args[2])

		if not (action and serverId) or serverId < 1 then
			return
		end

		if action == "scenario" then
			if not Fire.scenario[serverId] then
				TriggerClientEvent('ox_lib:notify', source, { description = "The specified scenario hasn't been found.", type = 'info' })
				return
			end

			table.remove(args, 1)
			table.remove(args, 1)

			Fire.scenario[serverId].message = next(args) and table.concat(args, " ") or nil
			Fire:saveScenarios()
			TriggerClientEvent('ox_lib:notify', source, { description = ("Changed scenario's (#%s, type = 'info' }) dispatch message."):format(serverId))
		else
			local identifier = GetPlayerIdentifier(serverId, 0)

			if not identifier then
				TriggerClientEvent('ox_lib:notify', source, { description = "Player not online.", type = 'info' })
				return
			end

			if action == "add" then
				Dispatch:subscribe(serverId, (not args[3] or args[3] ~= "false"))
				TriggerClientEvent('ox_lib:notify', source, { description = ("Subscribed %s to dispatch.", type = 'info' }):format(GetPlayerName(serverId)))
			elseif action == "remove" then
				Dispatch:unsubscribe(serverId, identifier)
				TriggerClientEvent('ox_lib:notify', source, { description = ("Unsubscribed %s from the dispatch.", type = 'info' }):format(GetPlayerName(serverId)))
			else
				TriggerClientEvent('ox_lib:notify', source, { description = "Invalid action.", type = 'info' })
			end
		end
	
end)

lib.addCommand('randomfires', {
    help = 'randomfires',
    restricted = 'command.firescript',
}, function(source, source, args, rawCommand)

		if not IsPlayerAceAllowed(source, "firescript.manage") then
			TriggerClientEvent('ox_lib:notify', source, { description = "Insufficient permissions.", type = 'info' })
			return
		end

		local _source = source
		local action = args[1]
		local scenarioID = tonumber(args[2])

		if not action then
			return
		end

		if action == "add" then
			if not scenarioID then
				TriggerClientEvent('ox_lib:notify', source, { description = "Invalid argument (2, type = 'info' }).")
				return
			end
			Fire:setRandom(scenarioID, true)
			TriggerClientEvent('ox_lib:notify', source, { description = ("Set scenario #%s to start randomly.", type = 'info' }):format(scenarioID))
		elseif action == "remove" then
			if not scenarioID then
				TriggerClientEvent('ox_lib:notify', source, { description = "Invalid argument (2, type = 'info' }).")
				return
			end
			Fire:setRandom(scenarioID, false)
			TriggerClientEvent('ox_lib:notify', source, { description = ("Set scenario #%s not to start randomly.", type = 'info' }):format(scenarioID))
		elseif action == "disable" then
			Fire:stopSpawner()
			TriggerClientEvent('ox_lib:notify', source, { description = "Disabled random fire spawn.", type = 'info' })
		elseif action == "enable" then
			Fire:startSpawner()
			TriggerClientEvent('ox_lib:notify', source, { description = "Enabled random fire spawn.", type = 'info' })
		else
			TriggerClientEvent('ox_lib:notify', source, { description = "Invalid action.", type = 'info' })
		end
	
end)

RegisterCommand(
	'setscenariodifficulty',
	function(source, args, rawCommand)
		if not IsPlayerAceAllowed(source, "firescript.manage") then
			TriggerClientEvent('ox_lib:notify', source, { description = "Insufficient permissions.", type = 'info' })
			return
		end

		local scenarioID = tonumber(args[1])
		local difficulty = tonumber(args[2])

		if not scenarioID or not difficulty or difficulty < 0 then
			TriggerClientEvent('ox_lib:notify', source, { description = "Invalid argument", type = 'info' })
			return
		end

		local message = Fire:setScenarioDifficulty(scenarioID, difficulty) and ("Scenario #%s set to difficulty %s"):format(scenarioID, difficulty) or ("Scenario #%s doesn't exist"):format(scenarioID)

		TriggerClientEvent('ox_lib:notify', source, { description = message, type = 'info' })
	end
)

--================================--
--           FIRE SYNC            --
--================================--

RegisterNetEvent('fireManager:requestSync')
AddEventHandler(
	'fireManager:requestSync',
	function()
		if source > 0 then
			TriggerClientEvent('fireClient:synchronizeFlames', source, Fire.active)
		end
	end
)

RegisterNetEvent('fireManager:createFlame')
AddEventHandler(
	'fireManager:createFlame',
	function(fireIndex, coords)
		Fire:createFlame(fireIndex, coords)
	end
)

RegisterNetEvent('fireManager:createFire')
AddEventHandler(
	'fireManager:createFire',
	function()
		Fire:create(coords, maximumSpread, spreadChance)
	end
)

RegisterNetEvent('fireManager:removeFire')
AddEventHandler(
	'fireManager:removeFire',
	function(fireIndex)
		Fire:remove(fireIndex)
	end
)

RegisterNetEvent('fireManager:removeAllFires')
AddEventHandler(
	'fireManager:removeAllFires',
	function()
		Fire:removeAll()
	end
)

RegisterNetEvent('fireManager:removeFlame')
AddEventHandler(
	'fireManager:removeFlame',
	function(fireIndex, flameIndex)
		Fire:removeFlame(fireIndex, flameIndex)
	end
)

--================================--
--           DISPATCH             --
--================================--

RegisterNetEvent('fireDispatch:registerPlayer')
AddEventHandler(
	'fireDispatch:registerPlayer',
	function(playerSource, isFirefighter)
		source = tonumber(source)
		playerSource = tonumber(playerSource)
		if (source and source > 0) or not playerSource or playerSource < 0 then
			return
		end

		Dispatch:subscribe(playerSource, not (isFirefighter))
	end
)

RegisterNetEvent('fireDispatch:removePlayer')
AddEventHandler(
	'fireDispatch:removePlayer',
	function(playerSource)
		source = tonumber(source)
		playerSource = tonumber(playerSource)
		if (source and source > 0) or not playerSource or playerSource < 0 then
			return
		end

		Dispatch:subscribe(playerSource)
	end
)

RegisterNetEvent('fireDispatch:create')
AddEventHandler(
	'fireDispatch:create',
	function(text, coords)
		if not Config.Dispatch.disableCalls and (source < 1 or Dispatch.expectingInfo[source]) then
			Dispatch:create(text, coords)
			if source > 0 then
				Dispatch.expectingInfo[source] = nil
			end
		end
	end
)

--================================--
--          WHITELIST             --
--================================--

RegisterNetEvent('fireManager:checkWhitelist')
AddEventHandler(
	'fireManager:checkWhitelist',
	function(serverId)
		if serverId then
			source = tonumber(serverId) or source
		end

		
	end
)

--================================--
--         AUTO-SUBSCRIBE         --
--================================--

if Config.Dispatch.enabled then
	local allowedJobs = {}
	local firefighterJobs = {}

	if Config.Dispatch.enableFramework then
		if type(Config.Dispatch.jobs) == "table" then
			for k, v in pairs(Config.Dispatch.jobs) do
				allowedJobs[v] = true
			end
		else
			allowedJobs[Config.Dispatch.jobs] = true
		end

		firefighterJobs = Config.Fire.spawner.firefighterJobs or allowedJobs
	end

	if Config.Dispatch.enableFramework == 1 then
		ESX = exports["es_extended"]:getSharedObject()
	
		AddEventHandler(
			"esx:setJob",
			function(source)
				local xPlayer = ESX.GetPlayerFromId(source)
		
				if allowedJobs[xPlayer.job.name] then
					Dispatch:subscribe(source, firefighterJobs[xPlayer.job.name])
				else
					Dispatch:unsubscribe(source)
				end
			end
		)
		
		AddEventHandler(
			"esx:playerLoaded",
			function(source, xPlayer)
				if allowedJobs[xPlayer.job.name] then
					Dispatch:subscribe(source, firefighterJobs[xPlayer.job.name])
				else
					Dispatch:unsubscribe(source)
				end
			end
		)
	elseif Config.Dispatch.enableFramework == 2 then
		AddEventHandler(
			'QBCore:Server:PlayerLoaded',
			function(Player)
				if Player.PlayerData.job.onduty and allowedJobs[Player.PlayerData.job.name] then
					Dispatch:subscribe(Player.PlayerData.source, firefighterJobs[Player.PlayerData.job.name])
				end
			end
		)

		AddEventHandler(
			'QBCore:Server:OnJobUpdate',
			function(source, job)
				if allowedJobs[job.name] and job.onduty then
					Dispatch:subscribe(source, firefighterJobs[job.name])
				else
					Dispatch:unsubscribe(source)
				end
			end
		)

		AddEventHandler(
			'QBCore:Server:OnPlayerUnload',
			function(source)
				Dispatch:unsubscribe(source)
			end
		)

	elseif Config.Dispatch.enableFramework == 3 then
		-- Qbox Implementation
		AddEventHandler(
			'qbx_core:server:onPlayerLoaded',
			function(player)
				if player.PlayerData.job.onduty and allowedJobs[player.PlayerData.job.name] then
					Dispatch:subscribe(player.PlayerData.source, firefighterJobs[player.PlayerData.job.name])
				end
			end
		)

		AddEventHandler(
			'qbx_core:server:onJobUpdate',
			function(source, job)
				if allowedJobs[job.name] and job.onduty then
					Dispatch:subscribe(source, firefighterJobs[job.name])
				else
					Dispatch:unsubscribe(source)
				end
			end
		)

	end
end