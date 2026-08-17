local qbx = exports.qbx_core

-- Heartbeat & Pain Loop
CreateThread(function()
    while true do
        Wait(5000)
        local ped = cache.ped or PlayerPedId()
        local hp = GetEntityHealth(ped)
        
        -- Ignore if dead or last stand
        if hp > 0 and LocalPlayer.state.isLoggedIn then
            if LocalPlayer.state.isDead or LocalPlayer.state.inLastStand then
                Wait(5000)
            else
                -- Play pain groan if low HP
                if hp < 150 then
                    if math.random(1, 10) <= 4 then
                        PlayPain(ped, 6, 0)
                    end
                end
            end
        end
    end
end)

-- Sprint Blocking for Leg Injuries
CreateThread(function()
    while true do
        Wait(0)
        local ped = cache.ped or PlayerPedId()
        
        -- Check if either leg is injured
        local lleg = LocalPlayer.state['qbx_medical:injuries:LLEG']
        local rleg = LocalPlayer.state['qbx_medical:injuries:RLEG']
        
        if (lleg and lleg.severity > 0) or (rleg and rleg.severity > 0) then
            -- Disable Sprint
            DisableControlAction(0, 21, true) -- SPRINT
            
            -- Optional: Add screen effects or camera shake when trying to sprint
            if IsDisabledControlJustPressed(0, 21) then
                lib.notify({
                    title = 'Verletzung',
                    description = 'Dein Bein schmerzt zu sehr zum Rennen!',
                    type = 'error'
                })
                PlayPain(ped, 8, 0)
            end
        else
            Wait(1000) -- Sleep if no leg injuries
        end
    end
end)

-- Knockout Logic
AddEventHandler('gameEventTriggered', function(eventName, args)
    if eventName == 'CEventNetworkEntityDamage' then
        local victim = args[1]
        local attacker = args[2]
        local weaponHash = args[7]
        local isMelee = (weaponHash == `WEAPON_UNARMED` or weaponHash == `WEAPON_BAT` or weaponHash == `WEAPON_KNUCKLE` or weaponHash == `WEAPON_NIGHTSTICK` or weaponHash == `WEAPON_FLASHLIGHT`)
        
        -- Check if we are the victim and it's a melee hit
        if victim == cache.ped and attacker ~= cache.ped and isMelee then
            local hit, bone = GetPedLastDamageBone(victim)
            -- Check if head was hit
            if hit and (bone == 31086 or bone == 39317) then -- Head or Neck
                if math.random(1, 100) <= 30 then -- 30% chance for KO
                    CreateThread(function()
                        SetFlash(0, 0, 100, 7000, 100)
                        DoScreenFadeOut(500)
                        
                        SetPedToRagdoll(victim, 10000, 10000, 0, false, false, false)
                        
                        lib.notify({
                            title = 'Ausgeknockt!',
                            description = 'Du hast einen harten Schlag auf den Kopf kassiert.',
                            type = 'error'
                        })
                        
                        Wait(10000)
                        DoScreenFadeIn(2000)
                    end)
                end
            end
        end
    end
end)
