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

local function notify(msg, type, length)
    if QBCore then
        QBCore.Functions.Notify(msg, type, length)
    else
        exports.qbx_core:Notify(msg, type, length)
    end
end

local function getPlayerData()
    local data = nil
    if QBCore then
        data = QBCore.Functions.GetPlayerData()
    else
        data = exports.qbx_core:GetPlayerData()
    end
    if not data or not data.metadata or not data.metadata.licences then
        data = { metadata = { licences = {} } }
    end
    return data
end

local function getPlate(vehicle)
    if not vehicle or vehicle == 0 then return "" end
    local plate = GetVehicleNumberPlateText(vehicle)
    if not plate then return "" end
    return plate:gsub("^%s*(.-)%s*$", "%1")
end

local function spawnVehicle(model, cb, coords, warp)
    if QBCore then
        QBCore.Functions.SpawnVehicle(model, cb, coords, warp)
    else
        local netId, vehicle = qbx.spawnVehicle({
            model = model,
            spawnSource = coords,
            warp = warp
        })
        cb(vehicle)
    end
end

local CurrentTest = nil
local CurrentTestType = nil
local CurrentVehicle = nil
local CurrentCheckPoint = 0
local LastCheckPoint = -1
local CurrentBlip = nil
local CurrentZoneType = nil
local DriveErrors = 0
local IsAboveSpeedLimit = false
local LastVehicleHealth = nil
local seatbelterr = {}
local wrongvehicle = false
local StartPedCoords = nil
local StartPedHeading = nil
local notinvehicle = false
local peds = {}
local multilang = {}

local function StartTheoryTest()
	CurrentTest = 'theory'
	SendNUIMessage({
		openQuestion = true,
		multilang = {
			question = Lang:t('info.question'),
			mtheader = Lang:t('info.driving_school'),
			mlcontent = Lang:t('info.mlcontent'),
			mlbt = Lang:t('info.mlbt'),
			mlprogression = Lang:t('info.mlprogression'),
			mlresultgood = Lang:t('info.mlresultgood'),
			mlresultbad = Lang:t('info.mlresultbad'),
			submit = Lang:t('info.mlsubmit'),
			mlclose = Lang:t('info.mlclose'),
			questionlist = {
				{
					question = Lang:t('info.questionlist1q'),
					propositionA = Lang:t('info.questionlist1a'),
					propositionB = Lang:t('info.questionlist1b'),
					propositionC = Lang:t('info.questionlist1c'),
					propositionD = Lang:t('info.questionlist1d'),
					reponse = Lang:t('info.questionlist1r'),
				},
				{
					question = Lang:t('info.questionlist2q'),
					propositionA = Lang:t('info.questionlist2a'),
					propositionB = Lang:t('info.questionlist2b'),
					propositionC = Lang:t('info.questionlist2c'),
					propositionD = Lang:t('info.questionlist2d'),
					reponse = Lang:t('info.questionlist2r'),
				},
				{
					question = Lang:t('info.questionlist3q'),
					propositionA = Lang:t('info.questionlist3a'),
					propositionB = Lang:t('info.questionlist3b'),
					propositionC = Lang:t('info.questionlist3c'),
					propositionD = Lang:t('info.questionlist3d'),
					reponse = Lang:t('info.questionlist3r'),
				},
				{
					question = Lang:t('info.questionlist4q'),
					propositionA = Lang:t('info.questionlist4a'),
					propositionB = Lang:t('info.questionlist4b'),
					propositionC = Lang:t('info.questionlist4c'),
					propositionD = Lang:t('info.questionlist4d'),
					reponse = Lang:t('info.questionlist4r'),
				},
				{
					question = Lang:t('info.questionlist5q'),
					propositionA = Lang:t('info.questionlist5a'),
					propositionB = Lang:t('info.questionlist5b'),
					propositionC = Lang:t('info.questionlist5c'),
					propositionD = Lang:t('info.questionlist5d'),
					reponse = Lang:t('info.questionlist5r'),
				},
				{
					question = Lang:t('info.questionlist6q'),
					propositionA = Lang:t('info.questionlist6a'),
					propositionB = Lang:t('info.questionlist6b'),
					propositionC = Lang:t('info.questionlist6c'),
					propositionD = Lang:t('info.questionlist6d'),
					reponse = Lang:t('info.questionlist6r'),
				},
				{
					question = Lang:t('info.questionlist7q'),
					propositionA = Lang:t('info.questionlist7a'),
					propositionB = Lang:t('info.questionlist7b'),
					propositionC = Lang:t('info.questionlist7c'),
					propositionD = Lang:t('info.questionlist7d'),
					reponse = Lang:t('info.questionlist7r'),
				},
				{
					question = Lang:t('info.questionlist8q'),
					propositionA = Lang:t('info.questionlist8a'),
					propositionB = Lang:t('info.questionlist8b'),
					propositionC = Lang:t('info.questionlist8c'),
					propositionD = Lang:t('info.questionlist8d'),
					reponse = Lang:t('info.questionlist8r'),
				},
				{
					question = Lang:t('info.questionlist9q'),
					propositionA = Lang:t('info.questionlist9a'),
					propositionB = Lang:t('info.questionlist9b'),
					propositionC = Lang:t('info.questionlist9c'),
					propositionD = Lang:t('info.questionlist9d'),
					reponse = Lang:t('info.questionlist9r'),
				},
				{
					question = Lang:t('info.questionlist10q'),
					propositionA = Lang:t('info.questionlist10a'),
					propositionB = Lang:t('info.questionlist10b'),
					propositionC = Lang:t('info.questionlist10c'),
					propositionD = Lang:t('info.questionlist10d'),
					reponse = Lang:t('info.questionlist10r'),
				},
			}
		}
	})
	SetTimeout(200, function()
		SetNuiFocus(true, true)
	end)
end

local function StopTheoryTest(success)
	CurrentTest = nil
	SendNUIMessage({
		openQuestion = false,
		multilang = {}
	})
	SetNuiFocus(false)
	if success then
		TriggerServerEvent('driverschool:server:addLicense', 'N')
		notify(Lang:t('info.you_have_passed_the_driving_theory_test_congratulations'), 'success', 2000)
	else
		notify(Lang:t('info.you_have_failed_the_driving_theory_test_prepare_well_for_next_time'), 'error', 2000)
	end
end

local function StartDriveTest(type)
	local playerCoords = GetEntityCoords(PlayerPedId())
	local minDistance = 99999.0
	StartPedCoords = vector3(210.49, -1381.94, 29.58)
	StartPedHeading = 140.35
	for k = 1, #Config.PedList, 1 do
		local dist = #(playerCoords - Config.PedList[k].coords)
		if dist < minDistance then
			minDistance = dist
			StartPedCoords = Config.PedList[k].coords
			StartPedHeading = Config.PedList[k].heading
		end
	end

	notify(Lang:t('info.get_in_the_vehicle_at_the_starting_line_and_start_the_test'), 'info', 4000)
	spawnVehicle(Config.VehicleModels[type], function(vehicle)
		SetVehicleNumberPlateText(vehicle, 'TL' .. string.format('%06d', math.random(1, 999999)))
		SetEntityHeading(vehicle, Config.Zones.VehicleSpawnPoint.Pos.w)
		exports['LegacyFuel']:SetFuel(vehicle, 100.0)
		Config.GiveKeys(vehicle)		
		SetVehicleCustomPrimaryColour(vehicle, 0, 0, 0)
        SetVehicleDirtLevel(vehicle)
        SetVehicleUndriveable(vehicle, false)
        WashDecalsFromVehicle(vehicle, 1.0)
		CurrentTest = 'drive'
		CurrentTestType = type
		CurrentCheckPoint = 0
		LastCheckPoint = -1
		CurrentZoneType = 'residence'
		DriveErrors = 0
		IsAboveSpeedLimit = false
		CurrentVehicle = vehicle
		LastVehicleHealth = GetEntityHealth(vehicle) + GetVehicleBodyHealth(vehicle)
		local playerPed = PlayerPedId()
		
		SendNUIMessage({
			action = "showHUD",
			maxErrors = 100 - Config.scoretopass,
			speedLimit = Config.SpeedLimits['residence'],
			translations = {
				title = Lang:t('info.hud_title'),
				errorsLabel = Lang:t('info.hud_errors'),
				speedLabel = Lang:t('info.hud_speed'),
				warningText = Lang:t('info.hud_warning')
			}
		})
	end, Config.Zones.VehicleSpawnPoint.Pos, true)
end

local function StopDriveTest(success)
	SendNUIMessage({
		action = "hideHUD"
	})
	if DoesEntityExist(CurrentVehicle) then
		DeleteEntity(CurrentVehicle)
	end
	if success then
		TriggerServerEvent('driverschool:server:addLicense', CurrentTestType)
		notify(Lang:t('info.you_have_passed_the_x_class_driving_license_practice_test_congratulations', {class = CurrentTestType}), 'success', 2000)
	else
		notify(Lang:t('info.you_have_failed_the_practical_test_of_your_x_class_driver_s_license_prepare_well_for_the_next_time', {class = CurrentTestType}), 'error', 2000)
		local playerPed = PlayerPedId()
		DoScreenFadeOut(500)
		Wait(500)
		if StartPedCoords then
			SetEntityCoords(playerPed, StartPedCoords.x, StartPedCoords.y, StartPedCoords.z, false, false, false, true)
			if StartPedHeading then
				SetEntityHeading(playerPed, StartPedHeading)
			end
		else
			SetEntityCoords(playerPed, 210.49, -1381.94, 29.58, false, false, false, true)
			SetEntityHeading(playerPed, 140.35)
		end
		Wait(500)
		DoScreenFadeIn(500)
	end
	CurrentTest     = nil
	CurrentTestType = nil
	seatbelterr = {}
end

local function SetCurrentZoneType(type)
	CurrentZoneType = type
	SendNUIMessage({
		action = "updateHUD",
		speedLimit = Config.SpeedLimits[type]
	})
end

local function EnumerateEntitiesWithinDistance(entities, isPlayerEntities, coords, maxDistance)
	local nearbyEntities = {}
	if coords then
		coords = vector3(coords.x, coords.y, coords.z)
	else
		local playerPed = PlayerPedId()
		coords = GetEntityCoords(playerPed)
	end
	for k, entity in pairs(entities) do
		local distance = #(coords - GetEntityCoords(entity))
		if distance <= maxDistance then
			nearbyEntities[#nearbyEntities+1] = isPlayerEntities and k or entity
		end
	end
	return nearbyEntities
end

local function GetVehiclesInArea(coords, maxDistance)
	return EnumerateEntitiesWithinDistance(GetGamePool('CVehicle'), false, coords, maxDistance) 
end

local function IsSpawnPointClear(coords, maxDistance)
	return #GetVehiclesInArea(coords, maxDistance) == 0 
end

RegisterNUICallback('question', function(data, cb)
	SendNUIMessage({
		openSection = 'question'
	})
	cb()
end)

RegisterNUICallback('close', function(data, cb)
	StopTheoryTest(true)
	cb()
end)

RegisterNUICallback('kick', function(data, cb)
	StopTheoryTest(false)
	cb()
end)

RegisterNUICallback('abortTest', function(data, cb)
	CurrentTest = nil
	SendNUIMessage({
		openQuestion = false,
		multilang = {}
	})
	SetNuiFocus(false)
	if data and data.started then
		notify(Lang:t('error.theory_test_aborted'), 'error', 3000)
	end
	cb()
end)

RegisterNetEvent('driverschool:client:startTheoryTest', function()
    CurrentTest = 'theory'
	SendNUIMessage({
		openQuestion = true
	})
	SetTimeout(200, function()
		SetNuiFocus(true, true)
	end)
end)

RegisterNetEvent('driverschool:client:startTest', function(type)
	if type ~= 'N' then
		StartDriveTest(type)
	else
		StartTheoryTest()
	end
end)

RegisterNetEvent('driverschool:client:payTest', function(data)
	-- CHECK ILLEGAL IMMIGRANT CITIZENSHIP STATUS
	local isIllegal = false
	pcall(function()
		isIllegal = exports['bw_illegal_entry']:IsIllegalImmigrant(cache.serverId or GetPlayerServerId(PlayerId()))
	end)
	if isIllegal then
		pcall(function()
			exports['bw_illegal_entry']:ShowBanner(
				"ANMELDUNG ABGELEHNT",
				"Du besitzt keinen legalen Aufenthaltstitel in Baden-Württemberg! Eine Führerscheinprüfung kann ohne offizielle Papiere nicht absolviert werden.",
				"ILLEGALER STATUS",
				"fa-solid fa-id-card",
				"red",
				8000
			)
		end)
		return
	end

	PlayerData = getPlayerData()
	local licences = PlayerData.metadata['licences'] or {}

	if data.type ~= 'N' and not licences.N then
		notify(Lang:t('info.you_have_not_passed_the_theory_test'), 'error', 2000)
		return
	end

	if data.type == 'B' and (licences.B or licences.driver) then
		notify("Du hast diesen Führerschein bereits!", 'error', 2000)
		return
	elseif data.type ~= 'N' and data.type ~= 'B' and licences[data.type] then
		notify("Du hast diesen Führerschein bereits!", 'error', 2000)
		return
	end

	if data.type ~= 'N' then
		if licences.N then
			if IsSpawnPointClear(vector3(Config.Zones.VehicleSpawnPoint.Pos.x, Config.Zones.VehicleSpawnPoint.Pos.y, Config.Zones.VehicleSpawnPoint.Pos.z), 2.5) then
				TriggerServerEvent('driverschool:server:payTest', Config.Prices[data.type], data.type)
			else
				notify(Lang:t('info.someone_is_at_the_starting_line_please_wait_a_moment'), 'error', 2000)
			end			
		end
	else
		if licences.N then
			notify(Lang:t('info.have_you_passed_the_theory_test'), 'error', 2000)
		else
			TriggerServerEvent('driverschool:server:payTest', Config.Prices[data.type], data.type)
		end
	end
end)

CreateThread(function() -- Drive test
	while true do
		Wait(0)
		if CurrentTest == 'drive' then
			local playerPed = PlayerPedId()
			local coords = GetEntityCoords(playerPed)
			local nextCheckPoint = CurrentCheckPoint + 1
			if Config.CheckPoints[nextCheckPoint] == nil then
				if DoesBlipExist(CurrentBlip) then
					RemoveBlip(CurrentBlip)
				end
				CurrentTest = nil
				QBCore.Functions.Notify(Lang:t('success.you_have_completed_your_driving_test'), 'success', 2000)
				if (100 - DriveErrors) >= Config.scoretopass then
					StopDriveTest(true)
				else
					StopDriveTest(false)
				end
			else
				if IsPedInAnyVehicle(playerPed, false) then
					notinvehicle = false
					local vehin = GetVehiclePedIsIn(playerPed)
					local vehinplate = QBCore.Functions.GetPlate(vehin)
					local vehplate = QBCore.Functions.GetPlate(CurrentVehicle)
					if vehinplate ~= vehplate then
						if not wrongvehicle then
							QBCore.Functions.Notify(Lang:t('error.you_can_only_use_the_vehicle_provided_by_the_driving_school_to_take_this_test'), 'error', 2000)
							wrongvehicle = true
						end
					else
						wrongvehicle = false
						if CurrentCheckPoint ~= LastCheckPoint then
							if DoesBlipExist(CurrentBlip) then
								RemoveBlip(CurrentBlip)
							end
							CurrentBlip = AddBlipForCoord(Config.CheckPoints[nextCheckPoint].Pos)
							SetBlipRoute(CurrentBlip, 1)
							LastCheckPoint = CurrentCheckPoint
						end
						local distance = #(coords - Config.CheckPoints[nextCheckPoint].Pos)
						if distance <= 100.0 then
							DrawMarker(1, Config.CheckPoints[nextCheckPoint].Pos, 0.0, 0.0, 0.0, 0, 0.0, 0.0, 1.5, 1.5, 1.5, 102, 204, 102, 100, false, true, 2, false, false, false, false)
						end
						if distance <= 3.0 then
							Config.CheckPoints[nextCheckPoint].Action(playerPed, CurrentVehicle, SetCurrentZoneType)
							CurrentCheckPoint = CurrentCheckPoint + 1
						end
					end
				else
					if CurrentCheckPoint > 1 then
						if not notinvehicle then
							QBCore.Functions.Notify(Lang:t('error.you_need_a_vehicle_to_take_the_test'), 'error', 2000)
							notinvehicle = true
						end
					end
				end
			end
		else			
			Wait(1000)-- not currently taking driver test
		end
	end
end)

local function AddDriveError(amount)
	local maxErrors = 100 - Config.scoretopass
	if DriveErrors < maxErrors then
		DriveErrors = DriveErrors + amount
		if DriveErrors > maxErrors then
			DriveErrors = maxErrors
		end
	end
end

local function updateHUDErrors()
	SendNUIMessage({
		action = "updateHUD",
		errors = DriveErrors,
		maxErrors = 100 - Config.scoretopass
	})
end

CreateThread(function() -- Speed / Damage control
	while true do
		Wait(10)
		if CurrentTest == 'drive' then
			local playerPed = PlayerPedId()
			if IsPedInAnyVehicle(playerPed, false) then
				local vehicle = GetVehiclePedIsIn(playerPed, false)
				local vehicleplate = getPlate(vehicle)
				local vehplate = getPlate(CurrentVehicle)
				if vehicleplate == vehplate then
					wrongvehicle = false
				else
					wrongvehicle = true
					CreateThread(function()
						notify(Lang:t('error.you_can_only_use_the_vehicle_provided_by_the_driving_school_to_take_this_test'), 'error', 2000)
						Wait(2000)
					end)
				end
				local speed = GetEntitySpeed(vehicle) * Config.SpeedMultiplier
				if speed > Config.SpeedLimits[CurrentZoneType] then
					if not IsAboveSpeedLimit then
						AddDriveError(5)
						IsAboveSpeedLimit = true
						notify(Lang:t('warning.you_drive_too_fast'), 'warning', 2000)
						notify(Lang:t('error.you_have_been_deducted_5_points'), 'error', 2000)
						notify(Lang:t('error.total_score_has_been_deducted_x', {score = DriveErrors}), 'error', 2000)
						updateHUDErrors()
					end
				else
					IsAboveSpeedLimit = false
				end
				local vehicleHealth = GetEntityHealth(vehicle) + GetVehicleBodyHealth(vehicle)
				if vehicleHealth < LastVehicleHealth then
					AddDriveError(5)
					LastVehicleHealth = vehicleHealth
					notify(Lang:t('warning.you_damaged_the_vehicle'), 'warning', 2000)
					notify(Lang:t('error.you_have_been_deducted_5_points'), 'error', 2000)
					notify(Lang:t('error.total_score_has_been_deducted_x', {score = DriveErrors}), 'error', 2000)
					updateHUDErrors()
				end
				local vehClass = GetVehicleClass(vehicle)
				if vehClass ~= 8 and vehClass ~= 13 then
					if not LocalPlayer.state.seatbelt then
						if CurrentCheckPoint > 1 and not seatbelterr[CurrentCheckPoint] then
							AddDriveError(5)
							seatbelterr[CurrentCheckPoint] = true
							notify(Lang:t('warning.youre_not_wearing_a_seat_belt'), 'warning', 2000)
							notify(Lang:t('error.you_have_been_deducted_5_points'), 'error', 2000)
							notify(Lang:t('error.total_score_has_been_deducted_x', {score = DriveErrors}), 'error', 2000)
							updateHUDErrors()
						end
					end
				end
				Wait(1500)
			end
		else
			Wait(1000)
		end
	end
end)

local outsideVehicleTimer = 60
CreateThread(function()
	while true do
		Wait(1000)
		if CurrentTest == 'drive' then
			local playerPed = PlayerPedId()
			local inVehicle = IsPedInAnyVehicle(playerPed, false)
			local currentVeh = GetVehiclePedIsIn(playerPed, false)
			
			if not inVehicle or currentVeh ~= CurrentVehicle then
				if CurrentCheckPoint > 0 then
					outsideVehicleTimer = outsideVehicleTimer - 1
					SendNUIMessage({
						action = "updateHUD",
						timer = outsideVehicleTimer
					})
					if outsideVehicleTimer <= 0 then
						notify(Lang:t('error.left_vehicle_failed'), 'error', 5000)
						StopDriveTest(false)
						outsideVehicleTimer = 60
					end
				end
			else
				if outsideVehicleTimer ~= 60 then
					outsideVehicleTimer = 60
					SendNUIMessage({
						action = "updateHUD",
						timer = 0
					})
				end
			end
		else
			outsideVehicleTimer = 60
			Wait(1000)
		end
	end
end)

local function NearPed(model, coords, heading, gender, animDict, animName, scenario)
	RequestModel(GetHashKey(model))
	while not HasModelLoaded(GetHashKey(model)) do
		Wait(1)
	end
	if gender == 'male' then
		genderNum = 4
	elseif gender == 'female' then 
		genderNum = 5
	else
	
	end	
	ped = CreatePed(genderNum, GetHashKey(v.model), coords, heading, false, true)
	SetEntityAlpha(ped, 0, false)
	FreezeEntityPosition(ped, true)
	SetEntityInvincible(ped, true)
	SetBlockingOfNonTemporaryEvents(ped, true)
	if animDict and animName then
		RequestAnimDict(animDict)
		while not HasAnimDictLoaded(animDict) do
			Wait(1)
		end
		TaskPlayAnim(ped, animDict, animName, 8.0, 0, -1, 1, 0, 0, 0)
	end
	if scenario then
		TaskStartScenarioInPlace(ped, scenario, 0, true) 
	end
	for i = 0, 255, 51 do
		Wait(50)
		SetEntityAlpha(ped, i, false)
	end
	return ped
end

CreateThread(function() -- Create Blips
    local blip = AddBlipForCoord(vector3(210.49, -1381.94, 29.58))
    SetBlipSprite(blip, 525)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, 0.7)
    SetBlipColour(blip, 4)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
	if CustomFont ~= nil then
		AddTextComponentString('<font face=\'' .. CustomFont ..'\'>' .. Lang:t('info.driving_school') .. '</font>')
	else
		AddTextComponentString(Lang:t('info.driving_school'))
	end
    EndTextCommandSetBlipName(blip)
end)

CreateThread(function() --Spawn Ped
	while true do
		Wait(500)
		for k = 1, #Config.PedList, 1 do
			v = Config.PedList[k]
			local playerCoords = GetEntityCoords(PlayerPedId())
			local dist = #(playerCoords - v.coords)
			if dist < 50.0 and not peds[k] then
				local ped = NearPed(v.model, v.coords, v.heading, v.gender, v.animDict, v.animName, v.scenario)
				peds[k] = {ped = ped}
			end
			if dist >= 50.0 and peds[k] then
				for i = 255, 0, -51 do
					Wait(50)
					SetEntityAlpha(peds[k].ped, i, false)
				end
				DeletePed(peds[k].ped)
				peds[k] = nil
			end
		end
	end
end)

local targetOptions = {
    {
        name = 'driverschool_theory',
        icon = 'fas fa-id-card',
        label = Lang:t('menu.driving_theory_test', {price = Config.Prices.N}),
        onSelect = function()
            TriggerEvent('driverschool:client:payTest', {type = 'N'})
        end,
        action = function()
            TriggerEvent('driverschool:client:payTest', {type = 'N'})
        end,
        canInteract = function()
            local PlayerData = getPlayerData()
            return not PlayerData.metadata['licences'].N
        end
    },
    {
        name = 'driverschool_moto',
        icon = 'fas fa-motorcycle',
        label = Lang:t('menu.a_class_driving_practice_test', {price = Config.Prices.A}),
        onSelect = function()
            TriggerEvent('driverschool:client:payTest', {type = 'A'})
        end,
        action = function()
            TriggerEvent('driverschool:client:payTest', {type = 'A'})
        end,
        canInteract = function()
            local PlayerData = getPlayerData()
            return PlayerData.metadata['licences'].N and not PlayerData.metadata['licences'].A
        end
    },
    {
        name = 'driverschool_car',
        icon = 'fas fa-car',
        label = Lang:t('menu.b_class_driving_practice_test', {price = Config.Prices.B}),
        onSelect = function()
            TriggerEvent('driverschool:client:payTest', {type = 'B'})
        end,
        action = function()
            TriggerEvent('driverschool:client:payTest', {type = 'B'})
        end,
        canInteract = function()
            local PlayerData = getPlayerData()
            return PlayerData.metadata['licences'].N and not PlayerData.metadata['licences'].B and not PlayerData.metadata['licences'].driver
        end
    },
    {
        name = 'driverschool_truck',
        icon = 'fas fa-truck',
        label = Lang:t('menu.c_class_driving_practice_test', {price = Config.Prices.C}),
        onSelect = function()
            TriggerEvent('driverschool:client:payTest', {type = 'C'})
        end,
        action = function()
            TriggerEvent('driverschool:client:payTest', {type = 'C'})
        end,
        canInteract = function()
            local PlayerData = getPlayerData()
            return PlayerData.metadata['licences'].N and not PlayerData.metadata['licences'].C
        end
    },
    {
        name = 'driverschool_bus',
        icon = 'fas fa-bus',
        label = Lang:t('menu.d_class_driving_practice_test', {price = Config.Prices.D}),
        onSelect = function()
            TriggerEvent('driverschool:client:payTest', {type = 'D'})
        end,
        action = function()
            TriggerEvent('driverschool:client:payTest', {type = 'D'})
        end,
        canInteract = function()
            local PlayerData = getPlayerData()
            return PlayerData.metadata['licences'].N and not PlayerData.metadata['licences'].D
        end
    }
}

if GetResourceState('ox_target') == 'started' then
    exports.ox_target:addModel(`ig_paper`, targetOptions)
elseif GetResourceState('qtarget') == 'started' then
    exports.qtarget:AddTargetModel(`ig_paper`, { options = targetOptions, distance = 10.0 })
elseif GetResourceState('qb-target') == 'started' then
    exports['qb-target']:AddTargetModel(`ig_paper`, { options = targetOptions, distance = 10.0 })
else
    exports.ox_target:addModel(`ig_paper`, targetOptions)
end

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        for _, v in pairs(peds) do
            if DoesEntityExist(v.ped) then
                DeletePed(v.ped)
            end
        end
    end
end)
