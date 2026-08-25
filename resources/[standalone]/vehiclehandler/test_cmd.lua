RegisterCommand('testptfx', function(source, args)
    local dict = args[1] or "core"
    local name = args[2] or "veh_engine_fire"
    RequestNamedPtfxAsset(dict)
    while not HasNamedPtfxAssetLoaded(dict) do Wait(10) end
    UseParticleFxAssetNextCall(dict)
    local ped = PlayerPedId()
    local ptfx = StartParticleFxLoopedOnEntity(name, ped, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, false, false, false)
    print("Spawned " .. name .. " from " .. dict .. " - Handle: " .. tostring(ptfx))
    Wait(5000)
    StopParticleFxLooped(ptfx, 0)
end, false)
