Config = {}

-- Lifetime of sprays in hours before they expire and get deleted automatically
Config.DefaultLifetimeHours = 24

-- How often (in minutes) the server cleans up expired sprays from the database
Config.CleanupIntervalMinutes = 15

-- Max raycast placement distance from player to wall
Config.MaxRaycastDistance = 4.0

-- Max render distance (sprays outside this distance won't render to save FPS)
Config.RenderDistance = 30.0

-- Spraycan Colors
Config.Colors = {
    { label = "Schwarz", value = "#000000" },
    { label = "Weiß", value = "#ffffff" },
    { label = "Rot", value = "#ef4444" },
    { label = "Blau", value = "#3b82f6" },
    { label = "Grün", value = "#10b981" },
    { label = "Gelb", value = "#f59e0b" },
    { label = "Lila", value = "#8b5cf6" },
    { label = "Neon Pink", value = "#ec4899" }
}

-- Items used
Config.SprayCanItem = "spraycan"
Config.PosterItem = "poster"
Config.RemoverItem = "spray_remover"
