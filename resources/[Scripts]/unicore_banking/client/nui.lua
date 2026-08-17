-- ============================================================================
-- UniCore Banking - Client NUI Helper
-- ============================================================================

-- This file is intentionally minimal as most NUI logic is in main.lua
-- You can add additional NUI-specific helpers here if needed

---Send notification from NUI
RegisterNUICallback('notify', function(data, cb)
    lib.notify({
        title = data.title or L('banking'),
        description = data.message,
        type = data.type or 'info'
    })
    
    cb({ status = 'ok' })
end)

---Play sound from NUI
RegisterNUICallback('playSound', function(data, cb)
    if Config.UI.Sounds then
        -- print("[DEBUG] Playing Sound: " .. tostring(data.sound) .. " Set: " .. tostring(data.soundSet))
        PlaySoundFrontend(-1, data.sound or 'CLICK_BACK', data.soundSet or 'WEB_NAVIGATION_SOUNDS_PHONE', true)
    end
    
    cb({ status = 'ok' })
end)


