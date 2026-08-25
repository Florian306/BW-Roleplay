--================================--
--       FIRE SCRIPT v1.7.6       --
--  by GIMI (+ foregz, Albo1125)  --
--      License: GNU GPL 3.0      --
--================================--

Version = GetResourceMetadata(GetCurrentResourceName(), "version")

-- Removed chat command suggestions in favor of ox_lib addCommand in server/main.lua

--================================--
--        SYNC ON CONNECT         --
--================================--

RegisterNetEvent('playerSpawned')
AddEventHandler(
	'playerSpawned',
	function()
		print("Requested synchronization..")
		TriggerServerEvent('fireManager:requestSync')
	end
)

RegisterNetEvent('onClientResourceStart')
AddEventHandler(
	'onClientResourceStart',
	function(resourceName)
		if resourceName == GetCurrentResourceName() then
			-- Check the command whitelist
			TriggerServerEvent('fireManager:checkWhitelist')

			if Config.Dispatch.toneSources then
				while not RequestScriptAudioBank('toneaudio/firescript_alarm', false) do
					Citizen.Wait(10)
				end
			end
		end
	end
)

--================================--
--            CLEAN UP            --
--================================--

AddEventHandler(
	'onClientResourceStop',
	function(resourceName)
		if resourceName == GetCurrentResourceName() then
			ReleaseScriptAudioBank('toneaudio/firescript_alarm')
		end
	end
)

--================================--
--            COMMANDS            --
--================================--

RegisterCommand(
	'remindme',
	function(source, args, rawCommand)
		local dispatchNumber = tonumber(args[1])
		if not dispatchNumber then
			sendMessage("Invalid argument.")
			return
		end

		local success = Dispatch:remind(dispatchNumber)

		if not success then
			sendMessage("Couldn't find the specified dispatch.")
			return
		end
	end,
	false
)

RegisterCommand(
	'cleardispatch',
	function(source, args, rawCommand)
		Dispatch:clear(tonumber(args[1]))
	end,
	false
)

RegisterCommand(
	'startfire',
	function(source, args, rawCommand)
		local maxSpread = tonumber(args[1])
		local probability = tonumber(args[2])
		local triggerDispatch = args[3] == "true"

		table.remove(args, 1)
		table.remove(args, 1)
		table.remove(args, 1)

		local dispatchMessage = next(args) and table.concat(args, " ") or nil

		TriggerServerEvent('fireManager:command:startfire', GetEntityCoords(PlayerPedId()), maxSpread, probability, triggerDispatch, dispatchMessage)
	end,
	false
)

RegisterCommand(
	'registerscenario',
	function(source, args, rawCommand)
		local coords = nil

		local x = tonumber(args[1])
		local y = tonumber(args[2])
		local z = tonumber(args[3])

		if x and y and z then
			coords = vector3(x, y, z)
		end

		TriggerServerEvent('fireManager:command:registerscenario', coords or GetEntityCoords(PlayerPedId()))
	end,
	false
)

RegisterCommand(
	'addflame',
	function(source, args, rawCommand)
		local scenarioID = tonumber(args[1])
		local spread = tonumber(args[2])
		local chance = tonumber(args[3])

		local coords = nil

		local x = tonumber(args[4])
		local y = tonumber(args[5])
		local z = tonumber(args[6])

		if x and y and z then
			coords = vector3(x, y, z)
		end

		if scenarioID and spread and chance then
			TriggerServerEvent('fireManager:command:addflame', scenarioID, coords or GetEntityCoords(PlayerPedId()), spread, chance)
		end
	end,
	false
)

-- Aliases

RegisterCommand(
	'registerfire',
	function(source, args, rawCommand)
		ExecuteCommand("registerscenario" .. rawCommand:sub(13))
	end,
	false
)

RegisterCommand(
	'removeregisteredfire',
	function(source, args, rawCommand)
		ExecuteCommand("removescenario" .. rawCommand:sub(21))
	end,
	false
)

RegisterCommand(
	'startregisteredfire',
	function(source, args, rawCommand)
		ExecuteCommand("startscenario" .. rawCommand:sub(20))
	end,
	false
)

RegisterCommand(
	'stopregisteredfire',
	function(source, args, rawCommand)
		ExecuteCommand("stopscenario" .. rawCommand:sub(19))
	end,
	false
)

--================================--
--             EVENTS             --
--================================--

RegisterNetEvent('fireClient:synchronizeFlames')
AddEventHandler(
	'fireClient:synchronizeFlames',
	function(fires)
		syncInProgress = true
		Fire:removeAll(
			function()
				for k, v in pairs(fires) do
					for _k, _v in ipairs(v) do
						Fire:createFlame(k, _k, _v.c)
					end
				end
				syncInProgress = false
			end
		)
	end
)

RegisterNetEvent('fireClient:removeFire')
AddEventHandler(
	'fireClient:removeFire',
	function(fireIndex)
		while syncInProgress do
			Citizen.Wait(10)
		end
		syncInProgress = true
		Fire:remove(fireIndex)
		syncInProgress = false
	end
)

RegisterNetEvent('fireClient:removeAllFires')
AddEventHandler(
	'fireClient:removeAllFires',
	function()
		while syncInProgress do
			Citizen.Wait(10)
		end
		syncInProgress = true
		Fire:removeAll(
			function()
				syncInProgress = false
			end
		)
	end
)

RegisterNetEvent("fireClient:removeFlame")
AddEventHandler(
    "fireClient:removeFlame",
	function(fireIndex, flameIndex)
		while syncInProgress do
			Citizen.Wait(10)
		end
		syncInProgress = true
		Fire:removeFlame(fireIndex, flameIndex)
		syncInProgress = false
    end
)

RegisterNetEvent("fireClient:createFlame")
AddEventHandler(
    "fireClient:createFlame",
	function(fireIndex, flameIndex, coords, scale)
		while syncInProgress do
			Citizen.Wait(10)
		end
		syncInProgress = true
		Fire:createFlame(fireIndex, flameIndex, coords, scale)
		syncInProgress = false
    end
)

-- Dispatch

if Config.Dispatch.enabled == true then
	RegisterNetEvent('fd:dispatch')
	AddEventHandler(
		'fd:dispatch',
		function(coords)
			local streetName, crossingRoad = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
			local streetName = GetStreetNameFromHashKey(streetName)
			local text = ("Fire near %s."):format((crossingRoad > 0) and streetName .. " / " .. GetStreetNameFromHashKey(crossingRoad) or streetName)
			TriggerServerEvent('fireDispatch:create', text, coords)
		end
	)
end

RegisterNetEvent('fireClient:createDispatch')
AddEventHandler(
	'fireClient:createDispatch',
	function(dispatchNumber, coords)
		Dispatch:create(dispatchNumber, coords)
	end
)

RegisterNetEvent('fireClient:playTone')
AddEventHandler(
	'fireClient:playTone',
	function()
		Dispatch:playTone()
	end
)
