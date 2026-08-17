Config = {}

Config.SteuerIntervall = 20 -- Intervall in Minuten für Steuern und Versicherungen

Config.Ped = {
    model = `a_m_y_business_01`,
    coords = vector4(-545.2, -204.1, 37.2, 30.0), -- Koordinaten für das Versicherungs-Ped
    blip = {
        sprite = 475, -- Schild-Symbol
        color = 3, -- Blau
        scale = 0.8,
        label = "Versicherungsbüro"
    }
}

Config.Steuern = {
    bargeld = {
        limit = 10000, -- Ab €10.000 wird Bargeldsteuer fällig
        satz = 0.05,   -- 5% Steuer auf den überschüssigen Betrag
    },
    bank = {
        limit = 100000, -- Ab €100.000 wird Vermögenssteuer fällig
        satz = 0.005,   -- 0,5% Steuer auf den überschüssigen Betrag
    },
    fahrzeug = {
        steuerProFahrzeug = 100, -- Feste Besitzsteuer pro eigenem Fahrzeug
    }
}

Config.Versicherung = {
    kranken = {
        kosten = 150, -- Laufende Kosten bei aktiver Krankenversicherung
    },
    fahrzeug = {
        kostenProFahrzeug = 50, -- Haftpflichtgebühr pro versichertem Auto
    }
}
