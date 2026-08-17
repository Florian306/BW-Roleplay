local QBCore = exports['qb-core']:GetCoreObject()

-- Ensure DB Table exists
CreateThread(function()
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS `bw_sprays` (
            `id` INT AUTO_INCREMENT PRIMARY KEY,
            `identifier` VARCHAR(50) NOT NULL,
            `spray_type` ENUM('text', 'image') NOT NULL DEFAULT 'text',
            `content` TEXT NOT NULL,
            `color` VARCHAR(20) DEFAULT '#ffffff',
            `pos_x` FLOAT NOT NULL,
            `pos_y` FLOAT NOT NULL,
            `pos_z` FLOAT NOT NULL,
            `rot_x` FLOAT NOT NULL,
            `rot_y` FLOAT NOT NULL,
            `rot_z` FLOAT NOT NULL,
            `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            `expires_at` TIMESTAMP NOT NULL
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
    
    MySQL.query([[
        ALTER TABLE `bw_sprays`
        ADD COLUMN IF NOT EXISTS `scale` FLOAT DEFAULT 1.5,
        ADD COLUMN IF NOT EXISTS `custom_roll` FLOAT DEFAULT 0.0,
        ADD COLUMN IF NOT EXISTS `custom_pitch` FLOAT DEFAULT 0.0,
        ADD COLUMN IF NOT EXISTS `custom_yaw` FLOAT DEFAULT 0.0,
        ADD COLUMN IF NOT EXISTS `custom_z_offset` FLOAT DEFAULT 0.0;
    ]])
end)

-- Fetch Active Sprays
QBCore.Functions.CreateCallback('bw_spray:getActiveSprays', function(source, cb)
    local result = MySQL.query.await('SELECT *, UNIX_TIMESTAMP(expires_at) - UNIX_TIMESTAMP(NOW()) as remaining_seconds FROM bw_sprays WHERE expires_at > NOW()', {})
    cb(result or {})
end)

-- Save new Spray / Poster
RegisterNetEvent('bw_spray:saveSpray', function(sprayType, content, color, pos, rot, scale, customRoll, customPitch, customYaw, customZOffset)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local identifier = Player.PlayerData.citizenid
    local lifetimeHours = Config.DefaultLifetimeHours or 24

    MySQL.insert([[
        INSERT INTO bw_sprays (identifier, spray_type, content, color, pos_x, pos_y, pos_z, rot_x, rot_y, rot_z, scale, custom_roll, custom_pitch, custom_yaw, custom_z_offset, expires_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, DATE_ADD(NOW(), INTERVAL ? HOUR))
    ]], {
        identifier, sprayType, content, color, pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, scale, customRoll, customPitch, customYaw, customZOffset, lifetimeHours
    }, function(insertId)
        if insertId then
            TriggerClientEvent('bw_spray:syncNewSpray', -1, {
                id = insertId,
                spray_type = sprayType,
                content = content,
                color = color,
                pos_x = pos.x, pos_y = pos.y, pos_z = pos.z,
                rot_x = rot.x, rot_y = rot.y, rot_z = rot.z,
                scale = scale,
                custom_roll = customRoll,
                custom_pitch = customPitch,
                custom_yaw = customYaw,
                custom_z_offset = customZOffset,
                remaining_seconds = lifetimeHours * 3600
            })
            TriggerClientEvent('ox_lib:notify', src, { type = 'success', description = 'Grafitti / Wandbild erfolgreich angebracht! (Hält '..lifetimeHours..' Stunden)' })
        end
    end)
end)

-- Remove Spray (by Cleaner / Police)
RegisterNetEvent('bw_spray:removeSpray', function(sprayId)
    local src = source
    MySQL.query('DELETE FROM bw_sprays WHERE id = ?', { sprayId }, function()
        TriggerClientEvent('bw_spray:syncRemoveSpray', -1, sprayId)
        TriggerClientEvent('ox_lib:notify', src, { type = 'inform', description = 'Grafitti erfolgreich gereinigt!' })
    end)
end)

-- Auto Decay Cleanup Loop (Deletes Expired Sprays every X minutes)
CreateThread(function()
    while true do
        Wait(Config.CleanupIntervalMinutes * 60 * 1000)
        local result = MySQL.query.await('DELETE FROM bw_sprays WHERE expires_at <= NOW()')
        local affectedRows = (type(result) == 'table' and result.affectedRows) or (type(result) == 'number' and result) or 0
        if affectedRows > 0 then
            print(('[BW_SPRAY] Auto-Decay: %d abgelaufene Sprays wurden automatisch aus der Welt entfernt.'):format(affectedRows))
            TriggerClientEvent('bw_spray:reloadAllSprays', -1)
        end
    end
end)

-- Register Usable Items (ox_inventory)
exports('useSprayCan', function(event, item, inventory, slot, data)
    if event == 'usingItem' then
        TriggerClientEvent('bw_spray:startPlacement', inventory.id, 'text')
        return
    end
end)

exports('usePoster', function(event, item, inventory, slot, data)
    if event == 'usingItem' then
        TriggerClientEvent('bw_spray:startPlacement', inventory.id, 'image')
        return
    end
end)

exports('useRemover', function(event, item, inventory, slot, data)
    if event == 'usingItem' then
        TriggerClientEvent('bw_spray:startCleaning', inventory.id)
        return
    end
end)
