RegisterCommand('testwheel', function()
    local veh = cache.vehicle
    if veh then
        BreakOffVehicleWheel(veh, 0, true, true, true, false)
        print("Wheel 0 broken off!")
        Wait(3000)
        SetVehicleTyreFixed(veh, 0)
        print("SetVehicleTyreFixed called!")
    end
end)
