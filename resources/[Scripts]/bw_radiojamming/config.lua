Config = {}

Config.Interaction = {
    Models = {
        "prop_elecbox_12", 
        "prop_elecbox_01a",
        "prop_elecbox_02a",
        "prop_elecbox_03a",
        "prop_elecbox_04a",
        "prop_elecbox_05a",
        "prop_elecbox_07a",
        "prop_elecbox_08",
        "prop_elecbox_09",
        "prop_elecbox_10",
        "prop_elecbox_11",
        "prop_pylon_01",         -- Großer Strommast (Überlandleitung Sandy Shores)
    }, 
    HackItem = "trojan_usb",     -- Existierender USB-Stick 
    ScannerItem = "radio",       -- Testweise ein existierendes Item als Scanner verwenden
    ScanRadius = 50.0,           -- Wie weit der Scanner Frequenzen detektiert
    RepairItem = "repairkit",    -- Reparatur-Item
    HackTime = 15000,           
    DestroyItemOnFail = true,   
}

Config.Jamming = {
    Duration = 3600,            -- Wie lange bleibt das Netz tot? (Sekunden)
    SparksEffect = true,        -- Sprüht Funken am gehackten Stromkasten/Mast
}

Config.ProtectedFrequencies = {
    "1", "2", "3", "4", "5", "911", "112" -- Cops/EMS bleiben standardmäßig online (es sei denn gezielt gejammt)
}

Config.PoliceAlert = {
    Enabled = true,
    Chance = 50,                -- % Chance dass die Polizei einen Notruf bekommt (0-100)
}
