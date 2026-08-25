--================================--
--       FIRE SCRIPT v2.0.2       --
--  by GIMI (+ foregz, Albo1125)  --
--      License: GNU GPL 3.0      --
--================================--

Fire = {
	active = {},
	removed = {},
	__index = self,
	init = function(o)
		o = o or {active = {}, removed = {}}
		setmetatable(o, self)
		self.__index = self
		return o
	end
}

function Fire:createFlame(fireIndex, flameIndex, coords, scale)
	if not self.removed[fireIndex] then
		if self.active[fireIndex] == nil then
			self.active[fireIndex] = {
				flameCoords = {},
				flames = {},
				particles = {},
				flameParticles = {},
				sound = {},
				scales = {}
			}
        end
		self.active[fireIndex].flameCoords[flameIndex] = coords
		self.active[fireIndex].scales[flameIndex] = scale
	end
end

function Fire:removeFlame(fireIndex, flameIndex)
	if not (fireIndex and flameIndex and self.active[fireIndex]) then
		return
	end

	if self.active[fireIndex].flames[flameIndex] and self.active[fireIndex].flames[flameIndex] > -1 then
		RemoveScriptFire(self.active[fireIndex].flames[flameIndex])
        self.active[fireIndex].flames[flameIndex] = nil
    end

	if self.active[fireIndex].particles[flameIndex] and self.active[fireIndex].particles[flameIndex] ~= 0 then
		local particles = self.active[fireIndex].particles[flameIndex]
		Citizen.SetTimeout(
			5000,
			function()
				StopParticleFxLooped(particles, false)
				Citizen.Wait(1500)
				RemoveParticleFx(particles, true)
			end
		)
		self.active[fireIndex].particles[flameIndex] = nil
	end

	if self.active[fireIndex].flameParticles[flameIndex] then
		local flameParticles = self.active[fireIndex].flameParticles[flameIndex]
		local soundID = self.active[fireIndex].sound[flameIndex]

		Citizen.SetTimeout(
			1000,
			function()
				local scale = 1.0
				while scale > 0.3 do
					scale = scale - 0.01
					SetParticleFxLoopedScale(flameParticles, scale)
					Citizen.Wait(60)
				end

				StopSound(soundID)
				ReleaseSoundId(soundID)

				StopParticleFxLooped(flameParticles, false)
				RemoveParticleFx(flameParticles, true)
			end
		)
		self.active[fireIndex].flameParticles[flameIndex] = nil
	end
	
	local coords = self.active[fireIndex].flameCoords[flameIndex]
	if coords then
		-- Spawn scorched earth decal (burn1, 900.0 seconds = 15 minutes)
		AddDecal(4421, coords.x, coords.y, coords.z, 0.0, 0.0, -1.0, 0.0, 1.0, 0.0, 3.0, 3.0, 0.1, 0.1, 0.1, 1.0, 900.0, 0, 0, 0)
	end
	
	self.active[fireIndex].flameCoords[flameIndex] = nil

	if self.active[fireIndex] ~= nil and countElements(self.active[fireIndex].flames) < 1 then
		if self.active[fireIndex].lodParticle then
			StopParticleFxLooped(self.active[fireIndex].lodParticle, false)
			RemoveParticleFx(self.active[fireIndex].lodParticle, true)
		end
		self.active[fireIndex] = nil
		self.removed[fireIndex] = true
	end
end

function Fire:remove(fireIndex, callback)
	if not (self.active[fireIndex] and self.active[fireIndex].particles) then
		return
	end

	for k, v in pairs(self.active[fireIndex].flameCoords) do
        self:removeFlame(fireIndex, k)
        Citizen.Wait(20)
	end

	Citizen.SetTimeout(
		200,
		function()
			if self.active[fireIndex] and next(self.active[fireIndex].flames) ~= nil then
				print("WARNING: A fire persisted!")
				self:remove(fireIndex)
			elseif callback then
				callback(fireIndex)
			end
		end
	)
end

function Fire:removeAll(callback)
	for k, v in pairs(self.active) do
		self:remove(k)
        Citizen.Wait(20)
	end

	self.active = {}
	self.removed = {}
	
	if callback then
		callback()
	end
end

--================================--
-- PARTICLES & FIRE EXTINGUISHING --
--================================--

Citizen.CreateThread(
	function()		
		while true do
			Citizen.Wait(1500)
			while syncInProgress do
				Citizen.Wait(10)
			end
			for fireIndex, v in pairs(Fire.active) do
				if countElements(v.particles) ~= 0 then
					for flameIndex, _v in pairs(v.particles) do
						if v.flameCoords[flameIndex] ~= nil then
							local isFirePresent = GetNumberOfFiresInRange(
								v.flameCoords[flameIndex].x,
								v.flameCoords[flameIndex].y,
								v.flameCoords[flameIndex].z,
								0.05
							)
							if isFirePresent == 0 then
								RemoveScriptFire(v.flames[flameIndex])
								v.flames[flameIndex] = StartScriptFire(v.flameCoords[flameIndex].x, v.flameCoords[flameIndex].y, v.flameCoords[flameIndex].z, 0, false)
								TriggerServerEvent('fireManager:removeFlame', fireIndex, flameIndex)
							end
						end
					end
				end
			end
		end
	end
)

Citizen.CreateThread(
	function()
		while true do
			while syncInProgress do
				Citizen.Wait(10)
			end
			local pedCoords = GetEntityCoords(PlayerPedId())
			syncInProgress = true
			for fireIndex, v in pairs(Fire.active) do
				for flameIndex, coords in pairs(Fire.active[fireIndex].flameCoords) do
					Citizen.Wait(10)

					if Fire.active[fireIndex] and Fire.active[fireIndex].flameCoords[flameIndex] and not Fire.active[fireIndex].particles[flameIndex] and #(coords - pedCoords) < 300.0 then						
						local z = coords.z
		
						repeat
							Wait(0)
							ground, newZ = GetGroundZFor_3dCoord(coords.x, coords.y, z)
							if not ground then
								z = z + 0.1
							end
						until ground
						z = newZ
	
						Fire.active[fireIndex].flames[flameIndex] = StartScriptFire(coords.x, coords.y, z, 0, false)

						if Fire.active[fireIndex].flames[flameIndex] then -- Make sure the fire has been spawned properly
							if not HasNamedPtfxAssetLoaded("scr_agencyheistb") then
								RequestNamedPtfxAsset("scr_agencyheistb")
								while not HasNamedPtfxAssetLoaded("scr_agencyheistb") do
									Wait(10)
								end
							end
	
							if not HasNamedPtfxAssetLoaded("scr_trevor3") then
								RequestNamedPtfxAsset("scr_trevor3")
								while not HasNamedPtfxAssetLoaded("scr_trevor3") do
									Wait(10)
								end
							end

							Fire.active[fireIndex].flameCoords[flameIndex] = vector3(coords.x, coords.y, z)

							Fire.active[fireIndex].sound[flameIndex] = GetSoundId()
							PlaySoundFromCoord(Fire.active[fireIndex].sound[flameIndex], "LAMAR1_WAREHOUSE_FIRE", coords.x, coords.y, z, 0, 0, 0, 0)
		
							SetPtfxAssetNextCall("scr_agencyheistb")
							
							Fire.active[fireIndex].particles[flameIndex] = StartParticleFxLoopedAtCoord(
								"scr_env_agency3b_smoke",
								Fire.active[fireIndex].flameCoords[flameIndex].x,
								Fire.active[fireIndex].flameCoords[flameIndex].y,
								Fire.active[fireIndex].flameCoords[flameIndex].z + 1.0,
								0.0,
								0.0,
								0.0,
								0.2, -- Start small
								false,
								false,
								false,
								false
							)
						
							SetPtfxAssetNextCall("scr_trevor3")
						
							Fire.active[fireIndex].flameParticles[flameIndex] = StartParticleFxLoopedAtCoord(
								"scr_trev3_trailer_plume",
								Fire.active[fireIndex].flameCoords[flameIndex].x,
								Fire.active[fireIndex].flameCoords[flameIndex].y,
								Fire.active[fireIndex].flameCoords[flameIndex].z + 1.2,
								0.0,
								0.0,
								0.0,
								0.2, -- Start small
								false,
								false,
								false,
								false
							)
                            -- Set thick black smoke
                            SetParticleFxLoopedColour(Fire.active[fireIndex].flameParticles[flameIndex], 0.0, 0.0, 0.0)
                            
                            -- LOD SMOKE LOGIC (Massive smoke column)
                            if countElements(Fire.active[fireIndex].flameCoords) >= 50 and not Fire.active[fireIndex].lodSpawned then
                                Fire.active[fireIndex].lodSpawned = true
                                local firstCoords = Fire.active[fireIndex].flameCoords[1] or coords
                                SetPtfxAssetNextCall("scr_agencyheistb")
                                Fire.active[fireIndex].lodParticle = StartParticleFxLoopedAtCoord(
                                    "scr_env_agency3b_smoke",
                                    firstCoords.x, firstCoords.y, firstCoords.z + 10.0,
                                    0.0, 0.0, 0.0,
                                    25.0, false, false, false, false
                                )
                                SetParticleFxLoopedColour(Fire.active[fireIndex].lodParticle, 0.1, 0.1, 0.1)
                            end
                            
                            -- Start a thread to scale up the fire
                            Citizen.CreateThread(function()
                                local particle1 = Fire.active[fireIndex].particles[flameIndex]
                                local particle2 = Fire.active[fireIndex].flameParticles[flameIndex]
                                local scale = 0.2
                                local maxScale = Fire.active[fireIndex].scales[flameIndex] or (1.0 + (math.random(0, 6) / 10.0))
                                
                                while scale < maxScale do
                                    Citizen.Wait(200)
                                    scale = scale + (maxScale / 20.0) -- Scale up proportionally
                                    if scale > maxScale then scale = maxScale end
                                    if DoesParticleFxLoopedExist(particle1) then
                                        SetParticleFxLoopedScale(particle1, scale)
                                    end
                                    if DoesParticleFxLoopedExist(particle2) then
                                        SetParticleFxLoopedScale(particle2, scale)
                                    end
                                end
                            end)

	
						else
							Fire.active[fireIndex].flames[flameIndex] = nil
						end
					end
				end
			end
			syncInProgress = false
			Citizen.Wait(1500)
		end
	end
)

Citizen.CreateThread(function()
    while true do
        Citizen.Wait(500)
        local ped = PlayerPedId()
        if not IsEntityDead(ped) then
            local pedCoords = GetEntityCoords(ped)
            local tookDamage = false
            for fireIndex, v in pairs(Fire.active) do
                if v.flameCoords then
                    for flameIndex, coords in pairs(v.flameCoords) do
                        if v.particles[flameIndex] then
                            local dist = #(pedCoords - coords)
                            if dist < 2.5 then
                                -- Apply heat damage
                                ApplyDamageToPed(ped, 5, false)
                                tookDamage = true
                                break -- Only take damage from one flame per tick
                            end
                        end
                    end
                end
                if tookDamage then break end
            end
        end
    end
end)


--================================--
-- DYNAMIC SPREAD (WIND & MATS)   --
--================================--

RegisterNetEvent('fireClient:requestSpreadCalc')
AddEventHandler('fireClient:requestSpreadCalc', function(fireIndex, flameIndex, coords, spreadChance)
    Citizen.CreateThread(function()
        -- Wind influence
        local windDirX = GetWindDirection().x
        local windDirY = GetWindDirection().y
        local windSpeed = GetWindSpeed()

        -- Base random spread
        local xSpread = math.random(-6, 6)
        local ySpread = math.random(-6, 6)
        
        -- Apply wind bias
        if windSpeed > 1.0 then
            xSpread = xSpread + (windDirX * windSpeed * 0.7)
            ySpread = ySpread + (windDirY * windSpeed * 0.7)
        end

        local targetCoords = vector3(coords.x + xSpread, coords.y + ySpread, coords.z + 2.0)
        
        -- Raycast down to check material
        local rayHandle = StartShapeTestRay(targetCoords.x, targetCoords.y, targetCoords.z, targetCoords.x, targetCoords.y, targetCoords.z - 20.0, -1, PlayerPedId(), 0)
        
        local retval, hit, endCoords, surfaceNormal, materialHash, entityHit
        repeat
            retval, hit, endCoords, surfaceNormal, materialHash, entityHit = GetShapeTestResultIncludingMaterial(rayHandle)
            Citizen.Wait(0)
        until retval ~= 1
        
        
        local finalChance = spreadChance
        
        if hit and hit ~= 0 then
            targetCoords = endCoords
            
            -- Vehicle Explosions
            if entityHit and entityHit ~= 0 and IsEntityAVehicle(entityHit) then
                local engineHealth = GetVehicleEngineHealth(entityHit)
                if engineHealth > 0.0 then
                    SetVehicleEngineHealth(entityHit, engineHealth - 300.0)
                    if engineHealth - 300.0 <= 0.0 then
                        NetworkExplodeVehicle(entityHit, true, false, 0)
                    end
                else
                    NetworkExplodeVehicle(entityHit, true, false, 0)
                end
            end
            
            local flammableMaterials = {
                [-461750719] = 6.0, -- Specific grass hash from user's map
                [GetHashKey("DIRT")] = 4.0,
                [GetHashKey("GRASS")] = 6.0,
                [GetHashKey("GRASS_SHORT")] = 6.0,
                [GetHashKey("GRASS_LONG")] = 8.0,
                [GetHashKey("WOOD_SOLID")] = 4.0,
                [GetHashKey("WOOD_PLANK")] = 5.0,
                [GetHashKey("LEAVES")] = 8.0,
                [GetHashKey("CARPET")] = 5.0,
                [GetHashKey("CARPET_SOLID")] = 4.0,
                [GetHashKey("CLOTH")] = 6.0,
            }
            local nonFlammableMaterials = {
                [GetHashKey("CONCRETE")] = 0.2,
                [GetHashKey("TARMAC")] = 0.2,
                [GetHashKey("METAL_SOLID_SMALL")] = 0.1,
                [GetHashKey("WATER")] = 0.0,
            }
            
            if flammableMaterials[materialHash] then
                finalChance = finalChance * flammableMaterials[materialHash]
            elseif nonFlammableMaterials[materialHash] then
                finalChance = finalChance * nonFlammableMaterials[materialHash]
            else
                finalChance = finalChance * 0.8
            end
        end

        local rainLevel = GetRainLevel()
        if rainLevel > 0.0 then
            finalChance = finalChance * (1.0 - rainLevel)
        end

        local rndSpread = math.random(100)
        if rndSpread <= finalChance then
            TriggerServerEvent('fireManager:command:submitSpreadCalc', fireIndex, targetCoords)
            
            -- Baumstamm-Scanner (Horizontal Trunk Scanner)
            -- Da Blätter oft keine Kollision in GTA haben, scannen wir horizontal nach dem Baumstamm!
            Citizen.CreateThread(function()
                -- Sweep a thick capsule horizontally from the old flame to the new flame
                local trunkRay = StartShapeTestCapsule(coords.x, coords.y, coords.z + 0.5, targetCoords.x, targetCoords.y, targetCoords.z + 0.5, 2.0, -1, PlayerPedId(), 0)
                local uRetval, uHit, uEndCoords, uSurfaceNormal, uMaterialHash, uEntityHit
                repeat
                    uRetval, uHit, uEndCoords, uSurfaceNormal, uMaterialHash, uEntityHit = GetShapeTestResultIncludingMaterial(trunkRay)
                    Citizen.Wait(0)
                until uRetval ~= 1
                
                if uHit and uHit ~= 0 then
                    -- Debug print
                    print("[FireScript Debug] Trunk Scanner hit something! Hash: " .. tostring(uMaterialHash))
                    
                    local treeMaterials = {
                        [GetHashKey("WOOD_SOLID")] = true,
                        [GetHashKey("BARK")] = true,
                        [GetHashKey("TWIGS")] = true,
                        [-1915425863] = true -- Custom tree/trunk hash from the user's map
                    }
                    
                    if treeMaterials[uMaterialHash] then
                        -- Wir haben einen Baumstamm getroffen!
                        -- Zünde den Baum an (Die Flamme wird riesig und schluckt den ganzen Baum!)
                        -- Wir setzen die Flamme an den Baumstamm und geben ihr Scale 4.5 (riesig)
                        TriggerServerEvent('fireManager:command:submitSpreadCalc', fireIndex, vector3(uEndCoords.x, uEndCoords.y, uEndCoords.z + 3.0), 4.5)
                    end
                end
            end)
        end
        
        -- Spot Fires / Funkenflug
        -- Wenn Wind da ist, besteht eine 10% Chance, dass ein Funke weit weggetragen wird
        if windSpeed > 0.5 and math.random(100) <= 10 then
            local emberDist = math.random(15, 30)
            -- Start the raycast MUCH higher (50m) so it doesn't spawn under a hill!
            local emberTarget = vector3(coords.x + (windDirX * emberDist), coords.y + (windDirY * emberDist), coords.z + 50.0)
            
            Citizen.CreateThread(function()
                local emberRay = StartShapeTestRay(emberTarget.x, emberTarget.y, emberTarget.z, emberTarget.x, emberTarget.y, emberTarget.z - 100.0, -1, PlayerPedId(), 0)
                local eRetval, eHit, eEndCoords
                repeat
                    eRetval, eHit, eEndCoords = GetShapeTestResult(emberRay)
                    Citizen.Wait(0)
                until eRetval ~= 1
                
                if eHit and eHit ~= 0 then
                    print("[FireScript Debug] Funke (Ember) ist " .. tostring(emberDist) .. " Meter weit geflogen und gelandet!")
                    TriggerServerEvent('fireManager:command:submitSpreadCalc', fireIndex, eEndCoords)
                end
            end)
        end
    end)
end)
