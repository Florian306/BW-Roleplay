local locations = Config.Crack.Locations

local wearingGasmask = false
local savedMask = 0
local savedTexture = 0

RegisterNetEvent('md-drugs:client:toggleGasmask', function()
	local ped = PlayerPedId()
	Bridge.Anim.RequestDict("mp_masks@on_foot")
	TaskPlayAnim(ped, "mp_masks@on_foot", "put_on_mask", 8.0, -8.0, 1000, 49, 0, false, false, false)
	Wait(800)

	local currentMask = GetPedDrawableVariation(ped, 1)
	if currentMask == 38 or wearingGasmask or LocalPlayer.state.hasGasMask then
		SetPedComponentVariation(ped, 1, savedMask, savedTexture, 0)
		wearingGasmask = false
		LocalPlayer.state:set('hasGasMask', false, true)
		Bridge.Notify.SendNotify("Du hast deine Gasmaske abgesetzt.", "info")
	else
		savedMask = currentMask
		savedTexture = GetPedTextureVariation(ped, 1)
		SetPedComponentVariation(ped, 1, 38, 0, 0)
		wearingGasmask = true
		LocalPlayer.state:set('hasGasMask', true, true)
		Bridge.Notify.SendNotify("Du hast eine Gasmaske aufgesetzt.", "success")
	end
end)

local function isGasmaskEquipped()
	local ped = PlayerPedId()
	if LocalPlayer.state.hasGasMask then return true end
	if GetPedDrawableVariation(ped, 1) == 38 then return true end
	return false
end

local function applyToxicFumeEffect()
	local ped = PlayerPedId()
	SetEntityHealth(ped, math.max(10, GetEntityHealth(ped) - 30))

	CreateThread(function()
		Bridge.Anim.RequestDict("ambient@world_human_coughing@male@base")
		TaskPlayAnim(ped, "ambient@world_human_coughing@male@base", "base", 8.0, -8.0, 4000, 49, 0, false, false, false)

		StartScreenEffect("DrugsTrevorClownsFightIn", 0, true)
		ShakeGameplayCam("FAMILY5_DRUG_TRIP_SHAKE", 1.0)

		Wait(5000)

		StopScreenEffect("DrugsTrevorClownsFightIn")
		StopGameplayCamShaking(true)
	end)
end

local activeStovePtfx = {}
local isSmokeRunning = false

local function stopStovePtfx()
	isSmokeRunning = false
	if #activeStovePtfx > 0 then
		for _, handle in ipairs(activeStovePtfx) do
			StopParticleFxLooped(handle, false)
			RemoveParticleFx(handle, false)
		end
		activeStovePtfx = {}
	end
end

RegisterNUICallback('stoveSmoke', function(data, cb)
	stopStovePtfx()
	local index = data.index or 1
	local color = data.color or 'white'
	local loc = locations.makecrack[index] and locations.makecrack[index].loc or GetEntityCoords(PlayerPedId())
	isSmokeRunning = true

	CreateThread(function()
		RequestNamedPtfxAsset("core")
		while not HasNamedPtfxAssetLoaded("core") do
			Wait(10)
		end

		local ptfxName = (color == 'yellow') and "exp_grd_bzgas" or "exp_grd_grenade_smoke"
		local scale = (color == 'yellow') and 2.5 or 3.2

		UseParticleFxAssetNextCall("core")
		local p1 = StartParticleFxLoopedAtCoord(ptfxName, loc.x, loc.y, loc.z + 0.1, 0.0, 0.0, 0.0, scale, false, false, false, false)

		UseParticleFxAssetNextCall("core")
		local p2 = StartParticleFxLoopedAtCoord(ptfxName, loc.x + 0.15, loc.y - 0.15, loc.z + 0.35, 0.0, 0.0, 0.0, scale, false, false, false, false)

		UseParticleFxAssetNextCall("core")
		local p3 = StartParticleFxLoopedAtCoord(ptfxName, loc.x - 0.15, loc.y + 0.15, loc.z + 0.25, 0.0, 0.0, 0.0, scale * 0.9, false, false, false, false)

		activeStovePtfx = { p1, p2, p3 }
	end)
	cb('ok')
end)

RegisterNUICallback('stoveSmokeStop', function(data, cb)
	stopStovePtfx()
	cb('ok')
end)

RegisterNUICallback('stoveOverheat', function(data, cb)
	if not isGasmaskEquipped() then
		Bridge.Notify.SendNotify("Der Kocher überhitzt! Giftige Dämpfe schaden dir!", "error")
		applyToxicFumeEffect()
	end
	cb('ok')
end)

RegisterNUICallback('stoveExplode', function(data, cb)
	stopStovePtfx()
	local index = data.index or 1
	local loc = locations.makecrack[index] and locations.makecrack[index].loc or GetEntityCoords(PlayerPedId())
	
	-- FiveM Explosion (EXP_TAG_GRENADE = 2)
	AddExplosion(loc.x, loc.y, loc.z + 0.2, 2, 0.8, true, false, 1.0)
	Bridge.Notify.SendNotify("DER KESSEL IST EXPLODIERT! Die Zutaten wurden zerstört!", "error")
	
	-- Apply damage to player if close
	local ped = PlayerPedId()
	local pCoords = GetEntityCoords(ped)
	if #(pCoords - loc) < 4.0 then
		ApplyDamageToPed(ped, 40, false)
	end
	cb('ok')
end)


RegisterNUICallback('stoveFinish', function(data, cb)
	stopStovePtfx()
	SetNuiFocus(false, false)
	local index = data.index or 1
	if not isGasmaskEquipped() then
		Bridge.Notify.SendNotify("Ohne Gasmaske hast du giftige Dämpfe eingeatmet!", "error")
		applyToxicFumeEffect()
	end
	if progressbar("Crack-Stein entnehmen...", 2000) then
		TriggerServerEvent('md-drugs:server:makecrackone', index)
	end
	cb('ok')
end)

RegisterNUICallback('stoveCancel', function(data, cb)
	stopStovePtfx()
	SetNuiFocus(false, false)
	cb('ok')
end)

for k, v in pairs (locations.makecrack) do
	Bridge.Target.AddBoxZone('makeCrack'..k,  v.loc, v.size, v.loc.w or 180.0, {
		{
			label = Bridge.Language.Locale('crack.targetMake'),
			icon = Bridge.Language.Locale('crack.makeIcon'),
			action = function()
				if not itemCheck('bakingsoda') then return end
				if not isGasmaskEquipped() then
					Bridge.Notify.SendNotify("Achtung: Du hast keine Gasmaske an! Ziehe sie an, um keinen Schaden durch Dämpfe zu erleiden.", "error")
				end
				SetNuiFocus(true, true)
				SendNUIMessage({
					action = 'openStove',
					data = { index = k }
				})
			end,
			canInteract = function()
				if not handleGang(v.gang) then return false end
				return true
			end
		}
	})
	targets[#targets+1] = 'makeCrack'..k
end

for k, v in pairs (locations.bagcrack) do
	Bridge.Target.AddBoxZone('bagCrack'..k, v.loc, v.size, v.loc.w or 180.0, {
		{
			label = Bridge.Language.Locale('crack.targetBag'),
			icon = Bridge.Language.Locale('crack.bagIcon'),
			action = function()
				if not itemCheck('empty_weed_bag') then return end
				if not progressbar(Bridge.Language.Locale('crack.bag')) then return end
				TriggerServerEvent("md-drugs:server:bagcrack", k)
			end,
			canInteract = function()
				if not handleGang(v.gang) then return false end
				return true
			end
		}
	})
	targets[#targets+1] = 'bagCrack'..k
end