return {
    ['testburger'] = {
        label = 'Test-Burger',
        weight = 220,
        degrade = 60,
        client = {
            image = 'burger_chicken.png',
            status = { hunger = 200000 },
            anim = 'eating',
            prop = 'burger',
            usetime = 2500,
            export = 'ox_inventory_examples.testburger'
        },
        server = {
            export = 'ox_inventory_examples.testburger',
            test = 'Was für ein unglaublich leckerer Burger, oder?'
        },
        buttons = {
            {
                label = 'Ablecken',
                action = function(slot)
                    print('Du hast den Burger abgeleckt')
                end
            },
            {
                label = 'Zerquetschen',
                action = function(slot)
                    print('Du hast den Burger zerquetscht :(')
                end
            },
            {
                label = 'Wie nennt man einen veganen Burger?',
                group = 'Hamburger-Witze',
                action = function(slot)
                    print('Ein Miss-Steak.')
                end
            },
            {
                label = 'Was essen Frösche gerne zu ihren Hamburgern?',
                group = 'Hamburger-Witze',
                action = function(slot)
                    print('Fliegen Fritten.')
                end
            },
            {
                label = 'Warum sind der Burger und die Pommes gerannt?',
                group = 'Hamburger-Witze',
                action = function(slot)
                    print('Weil sie Fast-Food sind.')
                end
            }
        },
        consume = 0.3
    },

    ['bandage'] = {
        label = 'Verband',
        weight = 115,
    },

    ['obd_scanner'] = {
        label = 'OBD-Scanner',
        weight = 300,
        stack = false,
        close = true,
        description = 'Fahrzeug-Diagnosegerät für Mechaniker',
    },

    ['car_brakes'] = {
        label = 'Bremsbeläge',
        weight = 2500,
        stack = true,
        close = true,
        description = 'Ersatz-Bremsbeläge für Fahrzeuge',
    },

    ['car_radiator'] = {
        label = 'Fahrzeugkühler',
        weight = 4000,
        stack = true,
        close = true,
        description = 'Kühlsystem für den Motor',
    },

    ['car_axle'] = {
        label = 'Antriebsachse',
        weight = 6500,
        stack = true,
        close = true,
        description = 'Eine stabile Antriebsachse',
    },

    ['car_clutch'] = {
        label = 'Kupplungssatz',
        weight = 3500,
        stack = true,
        close = true,
        description = 'Vollständiger Kupplungssatz',
    },

    ['motor_oil'] = {
        label = 'Motoröl',
        weight = 1000,
        stack = true,
        close = true,
        description = 'Hochwertiges 5W-30 Motoröl',
    },

    ['oil_filter'] = {
        label = 'Ölfilter',
        weight = 300,
        stack = true,
        close = true,
        description = 'Filtert Verschmutzungen aus dem Motoröl',
    },

    ['car_engineblock'] = {
        label = 'Motorblock',
        weight = 15000,
        stack = false,
        close = true,
        description = 'Ein massiver Ersatz-Motorblock',
    },

    ['scissors'] = {
        label = 'Schere',
        weight = 100,
        stack = true,
        close = true,
        description = 'Eine scharfe Schere, perfekt zum Ernten von Pflanzen',
    },

    ['weed_lab_key'] = {
        label = 'Grow-House Schlüssel',
        weight = 150,
        stack = false,
        close = true,
        description = 'Ein elektronischer Schlüssel für dein privates Grow-House',
    },

    ['vehiclekeys'] = {
        label = 'Fahrzeugschlüssel',
        weight = 0,
        stack = false,
        close = true,
        description = 'Schlüssel für ein Fahrzeug',
    },

    ['adminvehiclekey'] = {
        label = 'Admin-Fahrzeugschlüssel',
        weight = 0,
        stack = false,
        close = true,
        description = 'Generalschlüssel, der jedes Fahrzeug öffnet',
    },

    ['carlockpick'] = {
        label = 'Autodietrich',
        weight = 500,
        stack = true,
        close = true,
        description = 'Wird verwendet, um in Fahrzeuge einzubrechen',
    },

    ['caradvancedlockpick'] = {
        label = 'Fortgeschrittener Autodietrich',
        weight = 500,
        stack = true,
        close = true,
        description = 'Ein stabilerer Autodietrich für schwierigere Autotüren',
    },

    ['plate'] = {
        label = 'Kennzeichen',
        weight = 500,
        stack = true,
        close = true,
        description = 'Ein Fahrzeugkennzeichen',
    },

    ['screwdriver'] = {
        label = 'Schraubendreher',
        weight = 500,
        stack = true,
        close = true,
        description = 'Praktisch zum Wechseln von Kennzeichen',
    },

    ['vehiclegps'] = {
        label = 'Fahrzeug-GPS',
        weight = 500,
        stack = true,
        close = true,
        description = 'Installiert einen GPS-Tracker an einem Fahrzeug',
    },

    ['vehicletracker'] = {
        label = 'Fahrzeug-Tracker',
        weight = 500,
        stack = true,
        close = true,
        description = 'Ortet ein verfolgtes Fahrzeug',
    },

    ['burger'] = {
        label = 'Burger',
        weight = 220,
        client = {
            status = { hunger = 200000 },
            anim = 'eating',
            prop = 'burger',
            usetime = 2500,
            notification = 'Du hast einen leckeren Burger gegessen'
        },
    },

    ['sprunk'] = {
        label = 'Sprunk',
        weight = 350,
        client = {
            status = { thirst = 200000 },
            anim = { dict = 'mp_player_intdrink', clip = 'loop_bottle' },
            prop = { model = `prop_ld_can_01`, pos = vec3(0.01, 0.01, 0.06), rot = vec3(5.0, 5.0, -180.5) },
            usetime = 2500,
            notification = 'Du hast deinen Durst mit einem Sprunk gelöscht'
        }
    },

    ['parachute'] = {
        label = 'Fallschirm',
        weight = 8000,
        stack = false,
        client = {
            anim = { dict = 'clothingshirt', clip = 'try_shirt_positive_d' },
            usetime = 1500
        }
    },

    ['garbage'] = {
        label = 'Müll',
    },

    ['paperbag'] = {
        label = 'Papiertüte',
        weight = 1,
        stack = false,
        close = false,
        consume = 0
    },

    ['panties'] = {
        label = 'Unterhose',
        weight = 10,
        consume = 0,
        client = {
            status = { thirst = -100000, stress = -25000 },
            anim = { dict = 'mp_player_intdrink', clip = 'loop_bottle' },
            prop = { model = `prop_cs_panties_02`, pos = vec3(0.03, 0.0, 0.02), rot = vec3(0.0, -13.5, -1.5) },
            usetime = 2500,
        }
    },

    ['lockpick'] = {
        label = 'Dietrich',
        weight = 160,
    },

    ['phone'] = {
        label = 'Telefon',
        weight = 190,
        stack = false,
        consume = 0,
    },

    ['wireless_earbuds'] = {
        label = 'Kabellose Kopfhörer',
        weight = 120,
        stack = true,
        close = true,
        description = 'Kabellose Kopfhörer für dein Smartphone',
        server = {
            export = 'qs-smartphone.useWirelessEarbuds'
        }
    },

    ['old_car_tire'] = {
        label = 'Altreifen',
        weight = 5000,
        stack = true,
        close = true,
        description = 'Ein abmontierter, gebrauchter Reifen',
        image = 'old_car_tire.png'
    },

    ['powerbank'] = {
        label = 'Powerbank',
        weight = 300,
        stack = true,
        close = true,
        description = 'Zum Aufladen deines Smartphones unterwegs',
        server = {
            export = 'qs-smartphone.usePowerbank'
        }
    },

    ['phone_sim'] = {
        label = 'SIM-Karte',
        weight = 45,
        stack = false,
        consume = 0,
        close = true,
        description = 'Eine SIM-Karte für mobile Dienste',
        server = {
            export = 'qs-smartphone.useSimCard'
        }
    },

    ['mustard'] = {
        label = 'Senf',
        weight = 500,
        client = {
            status = { hunger = 25000, thirst = 25000 },
            anim = { dict = 'mp_player_intdrink', clip = 'loop_bottle' },
            prop = { model = `prop_food_mustard`, pos = vec3(0.01, 0.0, -0.07), rot = vec3(1.0, 1.0, -1.5) },
            usetime = 2500,
            notification = 'Du hast... Senf getrunken'
        }
    },

    ['tuev_bericht'] = {
        label = 'TÜV Gutachten',
        weight = 10,
        stack = false,
        close = true,
        consume = 0,
        description = 'Ein offizielles Prüfgutachten der Hauptuntersuchung.',
        server = {
            export = 'bw_mechanicjob.tuev_bericht'
        }
    },

    ['water'] = {
        label = 'Wasser',
        weight = 500,
        client = {
            status = { thirst = 200000 },
            anim = { dict = 'mp_player_intdrink', clip = 'loop_bottle' },
            prop = { model = `prop_ld_flow_bottle`, pos = vec3(0.03, 0.03, 0.02), rot = vec3(0.0, 0.0, -1.5) },
            usetime = 2500,
            cancel = true,
            notification = 'Du hast erfrischendes Wasser getrunken'
        }
    },

    ['armour'] = {
        label = 'Schutzweste',
        weight = 3000,
        stack = false,
        client = {
            anim = { dict = 'clothingshirt', clip = 'try_shirt_positive_d' },
            usetime = 3500
        }
    },

    ['clothing'] = {
        label = 'Kleidung',
        consume = 0,
    },

    ['money'] = {
        label = 'Bargeld',
    },

    ['black_money'] = {
        label = 'Schwarzgeld',
    },

    ['id_card'] = {
        label = 'Personalausweis',
    },

    ['fake_id'] = {
        label = 'Personalausweis',
        client = {
            image = 'id_card.png'
        }
    },

    ['driver_license'] = {
        label = 'Führerschein',
    },

    ['spraycan'] = {
        label = 'Spraydoses',
        weight = 300,
        stack = true,
        close = true,
        description = 'Eine Dose Grafitti-Farbe zum Beschmieren von Wänden.',
        client = {
            event = 'bw_spray:useSprayCan'
        }
    },

    ['poster'] = {
        label = 'Wand-Poster / Banner',
        weight = 200,
        stack = true,
        close = true,
        description = 'Ein Poster / Bild-Banner zum Anbringen an Wänden.',
        client = {
            event = 'bw_spray:usePoster'
        }
    },

    ['spray_remover'] = {
        label = 'Grafitti-Reiniger / Schwamm',
        weight = 500,
        stack = true,
        close = true,
        description = 'Ein Spezialreiniger zum Entfernen von Grafittis und Wandbildern.',
        client = {
            event = 'bw_spray:useRemover'
        }
    },
    
    ['carjack'] = {
        label = 'Wagenheber',
        weight = 2500,
        stack = false,
        close = true,
        description = 'Ein hydraulischer Wagenheber. Wird benötigt, um Reifen zu wechseln.',
    },

    ['weaponlicense'] = {
        label = 'Waffenschein',
    },

    ['lawyerpass'] = {
        label = 'Anwaltsausweis',
    },

    ['radio'] = {
        label = 'Funkgerät',
        weight = 1000,
        allowArmed = true,
        consume = 0,
        client = {
            event = 'mm_radio:client:use'
        }
    },

    ['jammer'] = {
        label = 'Störsender',
        weight = 10000,
        allowArmed = true,
        client = {
            event = 'mm_radio:client:usejammer'
        }
    },

    ['radiocell'] = {
        label = 'AAA-Batterien',
        weight = 1000,
        stack = true,
        allowArmed = true,
        client = {
            event = 'mm_radio:client:recharge'
        }
    },

    ['advancedlockpick'] = {
        label = 'Erweiterter Dietrich',
        weight = 500,
    },

    ['screwdriverset'] = {
        label = 'Schraubendreher-Set',
        weight = 500,
    },

    ['electronickit'] = {
        label = 'Elektronik-Bausatz',
        weight = 500,
    },

    ['cleaningkit'] = {
        label = 'Reinigungskit',
        weight = 500,
    },

    ['repairkit'] = {
        label = 'Reparaturkit',
        weight = 2500,
        consume = 1,
        server = {
            export = 'bw_repairkits.repairkit'
        }
    },

    ['advancedrepairkit'] = {
        label = 'Erweitertes Reparaturkit',
        weight = 4000,
        consume = 1,
        server = {
            export = 'bw_repairkits.advancedrepairkit'
        },
    },
    ['tirekit'] = {
        label = 'Ersatzreifen',
        weight = 10000,
        description = 'Ein Notrad, um einen platten Reifen zu ersetzen. Nur bis 80 km/h zugelassen.',
        server = {
            export = 'bw_repairkits.tirekit'
        },
    },

    ['diamond_ring'] = {
        label = 'Diamantring',
        weight = 1500,
    },

    ['rolex'] = {
        label = 'Goldene Uhr',
        weight = 1500,
    },

    ['goldbar'] = {
        label = 'Goldbarren',
        weight = 1500,
    },

    ['goldchain'] = {
        label = 'Goldkette',
        weight = 1500,
    },



    ['firstaid'] = {
        label = 'Erste Hilfe',
        weight = 2500,
    },

    ['ifaks'] = {
        label = 'Individuelles Erste-Hilfe-Kit',
        weight = 2500,
    },

    ['painkillers'] = {
        label = 'Schmerzmittel',
        weight = 400,
    },

    ['firework1'] = {
        label = '2Brothers',
        weight = 1000,
    },

    ['firework2'] = {
        label = 'Poppelers',
        weight = 1000,
    },

    ['firework3'] = {
        label = 'WipeOut',
        weight = 1000,
    },

    ['firework4'] = {
        label = 'Trauerweide',
        weight = 1000,
    },

    ['steel'] = {
        label = 'Stahl',
        weight = 100,
        description = 'Ein schönes Stück Metall, das man wahrscheinlich für irgendetwas gebrauchen kann',
    },

    ['rubber'] = {
        label = 'Gummi',
        weight = 100,
        description = 'Gummi. Ich glaube, man kann damit seine eigene Quietscheente herstellen :D',
    },

    ['metalscrap'] = {
        label = 'Metallschrott',
        weight = 100,
        description = 'Daraus lässt sich bestimmt etwas Schönes machen',
    },

    ['iron'] = {
        label = 'Eisen',
        weight = 100,
        description = 'Ein praktisches Stück Metall, das man wahrscheinlich für irgendetwas gebrauchen kann',
    },

    ['copper'] = {
        label = 'Kupfer',
        weight = 100,
        description = 'Ein schönes Stück Metall, das man wahrscheinlich für irgendetwas gebrauchen kann',
    },

    ['aluminum'] = {
        label = 'Aluminium',
        weight = 100,
        description = 'Ein schönes Stück Metall, das man wahrscheinlich für irgendetwas gebrauchen kann',
    },

    ['plastic'] = {
        label = 'Plastik',
        weight = 100,
        description = 'RECYCLE! - Greta Thunberg 2019',
    },

    ['glass'] = {
        label = 'Glas',
        weight = 100,
        description = 'Es ist sehr zerbrechlich, pass auf',
    },

    ['recyclablematerial'] = {
        label = 'Recycling-Box',
        weight = 100,
        description = 'Eine Kiste mit recycelbaren Materialien',
    },

    ['bottle'] = {
        label = 'Leere Flasche',
        weight = 10,
        description = 'Eine Glasflasche',
    },

    ['can'] = {
        label = 'Leere Dose',
        weight = 10,
        description = 'Eine leere Dose, gut zum Recyceln',
    },

    ['gatecrack'] = {
        label = 'Gatecrack',
        weight = 1000,
    },

    ['cryptostick'] = {
        label = 'Krypto-Stick',
        weight = 100,
    },

    ['trojan_usb'] = {
        label = 'Trojaner-USB',
        weight = 100,
    },

    ['toaster'] = {
        label = 'Toaster',
        weight = 5000,
    },

    ['small_tv'] = {
        label = 'Kleiner Fernseher',
        weight = 100,
    },

    ['security_card_01'] = {
        label = 'Sicherheitskarte A',
        weight = 100,
    },

    ['security_card_02'] = {
        label = 'Sicherheitskarte B',
        weight = 100,
    },

    ['drill'] = {
        label = 'Bohrmaschine',
        weight = 5000,
    },

    ['thermite'] = {
        label = 'Thermit',
        weight = 1000,
    },

    ['diving_gear'] = {
        label = 'Taucherausrüstung',
        weight = 30000,
    },

    ['diving_fill'] = {
        label = 'Sauerstoffflasche',
        weight = 3000,
    },

    ['antipatharia_coral'] = {
        label = 'Antipatharia (Schwarze Koralle)',
        weight = 1000,
    },

    ['dendrogyra_coral'] = {
        label = 'Dendrogyra (Pfeilerkoralle)',
        weight = 1000,
    },

    ['jerry_can'] = {
        label = 'Benzinkanister',
        weight = 3000,
    },

    ['nitrous'] = {
        label = 'Lachgas',
        weight = 1000,
    },

    ['wine'] = {
        label = 'Wein',
        weight = 500,
    },

    ['premium_wine'] = {
        label = 'Edelwein',
        weight = 500,
        description = 'Ein edler Spitzenwein aus erlesenen Trauben.',
    },

    ['grape'] = {
        label = 'Weintraube',
        weight = 10,
    },

    ['goldtraube'] = {
        label = 'Goldene Weintraube',
        weight = 10,
        description = 'Eine extrem seltene goldene Traube, die perfekt glänzt.',
    },

    ['grapejuice'] = {
        label = 'Traubensaft',
        weight = 200,
    },

    ['grape_mash'] = {
        label = 'Traubenmaische',
        weight = 150,
        description = 'Zerstampfte Weintrauben, bereit zum Pressen.',
    },

    ['coffee'] = {
        label = 'Kaffee',
        weight = 200,
    },

    ['vodka'] = {
        label = 'Wodka',
        weight = 500,
    },

    ['whiskey'] = {
        label = 'Whiskey',
        weight = 200,
    },

    ['beer'] = {
        label = 'Bier',
        weight = 200,
    },

    ['sandwich'] = {
        label = 'Sandwich',
        weight = 200,
    },

    ['walking_stick'] = {
        label = 'Gehstock',
        weight = 1000,
    },

    ['lighter'] = {
        label = 'Feuerzeug',
        weight = 200,
    },

    ['binoculars'] = {
        label = 'Fernglas',
        weight = 800,
    },

    ['stickynote'] = {
        label = 'Haftnotiz',
        weight = 0,
    },

    ['empty_evidence_bag'] = {
        label = 'Leerer Beweismittelbeutel',
        weight = 200,
    },

    ['filled_evidence_bag'] = {
        label = 'Gefüllter Beweismittelbeutel',
        weight = 200,
    },

    ['harness'] = {
        label = 'Harness',
        weight = 200,
    },

    ['handcuffs'] = {
        label = 'Handschellen',
        weight = 200,
    },

    ['acetone'] = {
        label = 'Aceton',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "acetone.png" 
         },
    },

    ['adderal'] = {
        label = 'Madderal',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'adderal.png' 
         },
    },

    ['adderal_prescription'] = {
        label = 'Madderal-Rezept',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "adderalprescription.png" 
         },
    },

    ['adderalbottle'] = {
        label = 'Madderal-Flasche',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'pillbottle.png' 
         },
    },

    ['baggedcracked'] = {
        label = 'Beutel Crack',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "crackbag1.png" 
         },
    },

    ['baggedcrackedstagethree'] = {
        label = 'Bester Crackbeutel',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "crackbag3.png" 
         },
    },

    ['baggedcrackedstagetwo'] = {
        label = 'Besserer Crackbeutel',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "crackbag2.png" 
         },
    },

    ['bakingsoda'] = {
        label = 'Natron',
        weight = 300,
        stack = true,
        close = false,
        client = { 
           image = "bakingsoda.png" 
         },
    },

    ['bart_tabs'] = {
        label = 'Cluckin-Pappen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'bart_tabs.png' 
         },
    },

    ['bartsheet'] = {
        label = 'Cluckin-Bogen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'bartsheet.png' 
         },
    },

    ['blue_aliens'] = {
        label = 'Blaue Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_blue.png" 
         },
    },

    ['blue_aliens2'] = {
        label = 'Blaue Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_blue2.png" 
         },
    },

    ['blue_aliens3'] = {
        label = 'Blaue Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_blue3.png" 
         },
    },

    ['blue_aliens4'] = {
        label = 'Blaue Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_blue4.png" 
         },
    },

    ['blue_cats'] = {
        label = 'Blaue Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_blue.png" 
         },
    },

    ['blue_cats2'] = {
        label = 'Blaue Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_blue2.png" 
         },
    },

    ['blue_cats3'] = {
        label = 'Blaue Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_blue3.png" 
         },
    },

    ['blue_cats4'] = {
        label = 'Blaue Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_blue4.png" 
         },
    },

    ['blue_pl'] = {
        label = 'Blaues PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_blue.png" 
         },
    },

    ['blue_pl2'] = {
        label = 'Blaues PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_blue2.png" 
         },
    },

    ['blue_pl3'] = {
        label = 'Blaues PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_blue3.png" 
         },
    },

    ['blue_pl4'] = {
        label = 'Blaues PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_blue4.png" 
         },
    },

    ['blue_playboys'] = {
        label = 'Blaue Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_blue.png" 
         },
    },

    ['blue_playboys2'] = {
        label = 'Blaue Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_blue2.png" 
         },
    },

    ['blue_playboys3'] = {
        label = 'Blaue Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_blue3.png" 
         },
    },

    ['blue_playboys4'] = {
        label = 'Blaue Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_blue4.png" 
         },
    },

    ['blue_trolls'] = {
        label = 'Blaue Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_blue.png" 
         },
    },

    ['blue_trolls2'] = {
        label = 'Blaue Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_blue2.png" 
         },
    },

    ['blue_trolls3'] = {
        label = 'Blaue Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_blue3.png" 
         },
    },

    ['blue_trolls4'] = {
        label = 'Blaue Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_blue4.png" 
         },
    },

    ["blue_uninflated_balloon"] = { 
    label = 'Blauer unaufgeblasener Ballon', 
    description = "", 
    weight = 100, 
    stack = true, 
    close = true, 
    client = { image = 'blue_uninflated_balloon.png' } 
},

    ['blue_xtc'] = {
        label = 'Blaues XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_blue.png" 
         },
    },

    ['blue_xtc2'] = {
        label = 'Blaues XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_blue2.png" 
         },
    },

    ['blue_xtc3'] = {
        label = 'Blaues XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_blue3.png" 
         },
    },

    ['blue_xtc4'] = {
        label = 'Blaues XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_blue4.png" 
         },
    },

    ['blunt'] = {
        label = 'Blunts',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "blunt.png" 
         },
    },

    ['bluntwrap'] = {
        label = 'Blunt-Wrap',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "bluntwrap.png" 
         },
    },

    ['butane'] = {
        label = 'Butan',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "butane.png" 
         },
    },

    ['butanetorch'] = {
        label = 'Butanbrenner',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "butanetorch.png" 
         },
    },

    ['cactusbulb'] = {
        label = 'Kaktusknolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "cactusbulb.png" 
         },
    },

    ['cannabutter'] = {
        label = 'Cannabutter',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "cannabutter.png" 
         },
    },

    ['chewyblunt'] = {
        label = 'Chewy',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "blunt.png" 
         },
    },

    ['chocolate'] = {
        label = 'Schokolade',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "chocolate.png" 
         },
    },

    ['ciggie'] = {
        label = 'Zigarette',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "ciggie.png" 
         },
    },

    ['coca_leaf'] = {
        label = 'Kokablätter',
        weight = 1500,
        stack = true,
        close = false,
        client = { 
           image = "coca_leaf.png" 
         },
    },

   ['coke'] = {
        label = 'Rohkokain',
        weight = 1000,
        stack = true,
        close = false,
        client = { 
           image = "coke.png" 
         },
    },

    ['cokebaggy'] = {
        label = 'Beutel Kokain',
        weight = 0,
        stack = true,
        close = true,
        client = { 
           image = 'cocaine_baggy.png' 
         },
    },

    ['cokebaggystagethree'] = {
        label = 'Beutel Kokain',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'cocaine_baggystagethree.png' 
         },
    },

    ['cokebaggystagetwo'] = {
        label = 'Beutel Kokain',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'cocaine_baggystagetwo.png' 
         },
    },

    ['cokeburner'] = {
        label = 'Kokain-Wegwerfhandy',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "gta5phone.png" 
         },
    },

    ['cokestagethree'] = {
        label = 'Rohkokain',
        weight = 100,
        stack = true,
        close = false,
        client = { 
           image = "cokestagethree.png" 
         },
    },

    ['cokestagetwo'] = {
        label = 'Rohkokain',
        weight = 100,
        stack = true,
        close = false,
        client = { 
           image = "cokestagetwo.png" 
         },
    },

    ['crackburner'] = {
        label = 'Crack-Wegwerfhandy',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "gta5phone.png" 
         },
    },

["cracker"] = { 
    label = 'Kapselöffner', 
    description = "", 
    weight = 100, 
    stack = true, 
    close = true, 
    client = { image = 'cracker.png' } 
},

    ['crackrock'] = {
        label = 'Crackstein',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "crackrock1.png" 
         },
    },

    ['crackrockstagethree'] = {
        label = 'Bester Crackstein',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "crackrock3.png" 
         },
    },

    ['crackrockstagetwo'] = {
        label = 'Besserer Crackstein',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "crackrock2.png" 
         },
    },

    ['cupofdextro'] = {
        label = 'Dextro-Becher',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "cupofdextro.png" 
         },
    },

    ['cupoflean'] = {
        label = 'Lean-Becher',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "cupoflean.png" 
         },
    },

    ['dabrig'] = {
        label = 'Dab-Rig',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "dabrig2.png" 
         },
    },

    ['dextroblunts'] = {
        label = 'Dextro-Blunts',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "dextroblunts.png" 
         },
    },

    ['dextrobluntwrap'] = {
        label = 'Dextro-Blunt-Wrap',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "dextrobluntwrap.png" 
         },
    },

    ['diethylamide'] = {
        label = 'Diethylamid',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'diethylamide.png' 
         },
    },

    ['driedmescaline'] = {
        label = 'Meskalin',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "driedmescaline.png" 
         },
    },

    ['drycannabis'] = {
        label = 'Trockenes Cannabis',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "driedcannabis.png" 
         },
    },

    ['dualpress'] = {
        label = 'Zweifache Tablettenpresse',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "pillpress.png" 
         },
    },

    ['empty_weed_bag'] = {
        label = 'Leerer Weedbeutel',
        weight = 0,
        stack = true,
        close = true,
        client = { 
           image = 'weed_baggy_empty.png' 
         },
    },

    ['emptyvial'] = {
        label = 'Leere Ampulle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "emptyvial.png" 
         },
    },

    ['ephedrine'] = {
        label = 'Ephedrin',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "ephedrine.png" 
         },
    },

    ['flour'] = {
        label = 'Mehl',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "flour.png" 
         },
    },

    ['gratefuldead_tabs'] = {
        label = 'Maze-Pappen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'gratefuldead_tabs.png' 
         },
    },

    ['gratefuldeadsheet'] = {
        label = 'Maze-Bogen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'gratefuldeadsheet.png' 
         },
    },

["green_uninflated_balloon"] = { 
    label = 'Grüner unaufgeblasener Ballon', 
    description = "", 
    weight = 100, 
    stack = true, 
    close = true, 
    client = { image = 'green_uninflated_balloon.png' } 
},

    ['grindedweed'] = {
        label = 'Kief',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "keef.png" 
         },
    },

    ['heroin'] = {
        label = 'Heroinpulver',
        weight = 500,
        stack = true,
        close = false,
        client = { 
           image = "heroinpowder.png" 
         },
    },

    ['heroin_ready'] = {
        label = 'Heroinspritze',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "heroin_ready.png" 
         },
    },

    ['heroin_readystagethree'] = {
        label = 'Heroinspritze',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "heroin_readystagethree.png" 
         },
    },

    ['heroin_readystagetwo'] = {
        label = 'Heroinspritze',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "heroin_readystagetwo.png" 
         },
    },

    ['heroinburner'] = {
        label = 'Heroin-Wegwerfhandy',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "gta5phone.png" 
         },
    },

    ['heroincut'] = {
        label = 'Gestrecktes Heroin',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "heroincut.png" 
         },
    },

    ['heroincutstagethree'] = {
        label = 'Gestrecktes Heroin',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "heroincut3.png" 
         },
    },

    ['heroincutstagetwo'] = {
        label = 'Gestrecktes Heroin',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "heroincut2.png" 
         },
    },

    ['heroinlabkit'] = {
        label = 'Heroin-Laborkit',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "labkit.png" 
         },
    },

    ['heroinstagethree'] = {
        label = 'Heroinpulver',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "heroinpowderstagethree.png" 
         },
    },

    ['heroinstagetwo'] = {
        label = 'Heroinpulver',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "heroinpowderstagetwo.png" 
         },
    },

    ['heroinvial'] = {
        label = 'Heroinampulle',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "heroin.png" 
         },
    },

    ['heroinvialstagethree'] = {
        label = 'Heroinampulle',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "heroinstagethree.png" 
         },
    },

    ['heroinvialstagetwo'] = {
        label = 'Heroinampulle',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "heroinstagetwo.png" 
         },
    },

    ['isosafrole'] = {
        label = 'Isosafrol',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'isosafrole.png' 
         },
    },

    ['leanblunts'] = {
        label = 'Lean-Blunts',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "leanblunts.png" 
         },
    },

    ['leanbluntwrap'] = {
        label = 'Lean-Blunt-Wrap',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "leanbluntwrap.png" 
         },
    },

    ['leancup'] = {
        label = 'Leerer Becher',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "leancup.png" 
         },
    },

    ['loosecoke'] = {
        label = 'Loses Kokain',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'loosecoke.png' 
         },
    },

    ['loosecokestagethree'] = {
        label = 'Loses Kokain',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'loosecokestagethree.png' 
         },
    },

    ['loosecokestagetwo'] = {
        label = 'Loses Kokain',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'loosecokestagetwo.png' 
         },
    },

    ['lsd_one_vial'] = {
        label = 'LSD-Ampulle Stufe 1',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'lsd_one_vial.png' 
         },
    },

    ['lsd_vial_five'] = {
        label = 'LSD-Ampulle Stufe 5',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'lsd_vial_five.png' 
         },
    },

    ['lsd_vial_four'] = {
        label = 'LSD-Ampulle Stufe 4',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'lsd_vial_four.png' 
         },
    },

    ['lsd_vial_six'] = {
        label = 'LSD-Ampulle Stufe 6',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'lsd_vial_six.png' 
         },
    },

    ['lsd_vial_three'] = {
        label = 'LSD-Ampulle Stufe 3',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'lsd_vial_three.png' 
         },
    },

    ['lsd_vial_two'] = {
        label = 'LSD-Ampulle Stufe 2',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'lsd_vial_two.png' 
         },
    },

    ['lsdburner'] = {
        label = 'LSD-Wegwerfhandy',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "gta5phone.png" 
         },
    },

    ['lsdlabkit'] = {
        label = 'LSD-Mischtisch',
        weight = 1000,
        stack = true,
        close = true,
        client = { 
           image = 'labkit.png' 
         },
    },

    ['lysergic_acid'] = {
        label = 'Lysergsäure',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'lysergic_acid.png' 
         },
    },

    ['mdbutter'] = {
        label = 'Butter',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "butter.png" 
         },
    },

    ['mdlean'] = {
        label = 'Sizzurup',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "Sizzurup.png" 
         },
    },

    ['mdp2p'] = {
        label = 'MDP2P',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'mdp2p.png' 
         },
    },

    ['mdreddextro'] = {
        label = 'Rotes Dextro',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "reddextro.png" 
         },
    },

    ['mdwoods'] = {
        label = 'MDWOODS',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "mdwoods.png" 
         },
    },

    ['methbags'] = {
        label = 'Meth',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "methbags.png" 
         },
    },

    ['morphine'] = {
        label = 'Morphin',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'morphine.png' 
         },
    },

    ['morphine_prescription'] = {
        label = 'Morphin-Rezept',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "adderalprescription.png" 
         },
    },

    ['morphinebottle'] = {
        label = 'Morphin-Flasche',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'pillbottle.png' 
         },
    },

    ['needle'] = {
        label = 'Spritze',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "syringe.png" 
         },
    },

    ['orange_aliens'] = {
        label = 'Orange Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_orange.png" 
         },
    },

    ['orange_aliens2'] = {
        label = 'Orange Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_orange2.png" 
         },
    },

    ['orange_aliens3'] = {
        label = 'Orange Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_orange3.png" 
         },
    },

    ['orange_aliens4'] = {
        label = 'Orange Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_orange4.png" 
         },
    },

    ['orange_cats'] = {
        label = 'Orange Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_orange.png" 
         },
    },

    ['orange_cats2'] = {
        label = 'Orange Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_orange2.png" 
         },
    },

    ['orange_cats3'] = {
        label = 'Orange Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_orange3.png" 
         },
    },

    ['orange_cats4'] = {
        label = 'Orange Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_orange4.png" 
         },
    },

    ['orange_pl'] = {
        label = 'Oranges PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_orange.png" 
         },
    },

    ['orange_pl2'] = {
        label = 'Oranges PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_orange2.png" 
         },
    },

    ['orange_pl3'] = {
        label = 'Oranges PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_orange3.png" 
         },
    },

    ['orange_pl4'] = {
        label = 'Oranges PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_orange4.png" 
         },
    },

    ['orange_playboys'] = {
        label = 'Orange Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_orange.png" 
         },
    },

    ['orange_playboys2'] = {
        label = 'Orange Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_orange2.png" 
         },
    },

    ['orange_playboys3'] = {
        label = 'Orange Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_orange3.png" 
         },
    },

    ['orange_playboys4'] = {
        label = 'Orange Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_orange4.png" 
         },
    },

    ['orange_trolls'] = {
        label = 'Orange Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_orange.png" 
         },
    },

    ['orange_trolls2'] = {
        label = 'Orange Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_orange2.png" 
         },
    },

    ['orange_trolls3'] = {
        label = 'Orange Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_orange3.png" 
         },
    },

    ['orange_trolls4'] = {
        label = 'Orange Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_orange4.png" 
         },
    },

["orange_uninflated_balloon"] = { 
    label = 'Oranger unaufgeblasener Ballon', 
    description = "", 
    weight = 100, 
    stack = true, 
    close = true, 
    client = { image = 'orange_uninflated_balloon.png' } 
},

    ['orange_xtc'] = {
        label = 'Oranges XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_orange.png" 
         },
    },

    ['orange_xtc2'] = {
        label = 'Oranges XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_orange2.png" 
         },
    },

    ['orange_xtc3'] = {
        label = 'Oranges XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_orange3.png" 
         },
    },

    ['orange_xtc4'] = {
        label = 'Oranges XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_orange4.png" 
         },
    },

    ['pineapple_tabs'] = {
        label = 'Ananas-Pappen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'pineapple_tabs.png' 
         },
    },

    ['pineapplesheet'] = {
        label = 'Ananas-Bogen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'pineapplesheet.png' 
         },
    },

    ['poppyresin'] = {
        label = 'Mohnharz',
        weight = 2000,
        stack = true,
        close = false,
        client = { 
           image = "poppyresin.png" 
         },
    },

    ['prescription_pad'] = {
        label = 'Rezeptblock',
        weight = 10,
        stack = true,
        close = false,
        client = { 
           image = 'prescriptionpad.png' 
         },
    },

["purple_uninflated_balloon"] = { 
    label = 'Violetter unaufgeblasener Ballon', 
    description = "", 
    weight = 100, 
    stack = true, 
    close = true, 
    client = { image = 'purple_uninflated_balloon.png' } 
},

    ['quadpress'] = {
        label = 'Vierfache Tablettenpresse',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "pillpress.png" 
         },
    },

    ['raw_xtc'] = {
        label = 'Rohes XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "raw_xtc.png" 
         },
    },

    ['red_aliens'] = {
        label = 'Rote Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_red.png" 
         },
    },

    ['red_aliens2'] = {
        label = 'Rote Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_red2.png" 
         },
    },

    ['red_aliens3'] = {
        label = 'Rote Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_red3.png" 
         },
    },

    ['red_aliens4'] = {
        label = 'Rote Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_red4.png" 
         },
    },

    ['red_cats'] = {
        label = 'Rote Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_red.png" 
         },
    },

    ['red_cats2'] = {
        label = 'Rote Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_red2.png" 
         },
    },

    ['red_cats3'] = {
        label = 'Rote Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_red3.png" 
         },
    },

    ['red_cats4'] = {
        label = 'Rote Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_red4.png" 
         },
    },

    ['red_pl'] = {
        label = 'Rotes PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_red.png" 
         },
    },

    ['red_pl2'] = {
        label = 'Rotes PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_red2.png" 
         },
    },

    ['red_pl3'] = {
        label = 'Rotes PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_red3.png" 
         },
    },

    ['red_pl4'] = {
        label = 'Rotes PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_red4.png" 
         },
    },

    ['red_playboys'] = {
        label = 'Rote Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_red.png" 
         },
    },

    ['red_playboys2'] = {
        label = 'Rote Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_red2.png" 
         },
    },

    ['red_playboys3'] = {
        label = 'Rote Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_red3.png" 
         },
    },

    ['red_playboys4'] = {
        label = 'Rote Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_red4.png" 
         },
    },

    ['red_trolls'] = {
        label = 'Rote Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_red.png" 
         },
    },

    ['red_trolls2'] = {
        label = 'Rote Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_red2.png" 
         },
    },

    ['red_trolls3'] = {
        label = 'Rote Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_red3.png" 
         },
    },

    ['red_trolls4'] = {
        label = 'Rote Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_red4.png" 
         },
    },

    ['red_xtc'] = {
        label = 'Rotes XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_red.png" 
         },
    },

    ['red_xtc2'] = {
        label = 'Rotes XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_red2.png" 
         },
    },

    ['red_xtc3'] = {
        label = 'Rotes XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_red3.png" 
         },
    },

    ['red_xtc4'] = {
        label = 'Rotes XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_red4.png" 
         },
    },

    ['shatter'] = {
        label = 'Shatter',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "shatter.png" 
         },
    },

    ['shrooms'] = {
        label = 'Zauberpilze',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "shrooms.png" 
         },
    },

    ['singlepress'] = {
        label = 'Einzelne Tablettenpresse',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "pillpress.png" 
         },
    },

    ['smiley_tabs'] = {
        label = 'Smiley-Pappen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'smiley_tabs.png' 
         },
    },

    ['smileyfacesheet'] = {
        label = 'Smiley-Bogen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'smileysheet.png' 
         },
    },

    ['specialbrownie'] = {
        label = 'Spezial-Brownie',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "specialbrownie.png" 
         },
    },

    ['specialchocolate'] = {
        label = 'Spezial-Schokolade',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "specialchocolate.png" 
         },
    },

    ['specialcookie'] = {
        label = 'Spezial-Cookie',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "specialcookie.png" 
         },
    },

    ['specialmuffin'] = {
        label = 'Spezial-Muffin',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "specialmuffin.png" 
         },
    },

    ['tab_paper'] = {
        label = 'Blotterpapier',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'tab_paper.png' 
         },
    },

    ['tobacco'] = {
        label = 'Tabak',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "tobacco.png" 
         },
    },

    ['triplepress'] = {
        label = 'Dreifache Tablettenpresse',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "pillpress.png" 
         },
    },

    ['vicodin'] = {
        label = 'Vicie',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'vicodin.png' 
         },
    },

    ['vicodin_prescription'] = {
        label = 'Vicie-Rezept',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "adderalprescription.png" 
         },
    },

    ['vicodinbottle'] = {
        label = 'Vicie-Flasche',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'pillbottle.png' 
         },
    },

    ['weed_ak47'] = {
      label = 'AK47 2g',
      weight = 200,
      stack = true,
      close = false,
      client = { 
         image = "weed_baggy.png" 
       },
    },

    ['weed_spray'] = {
        label = 'Pflanzenschutzmittel',
        weight = 500,
        stack = true,
        close = false,
    },

    ['weed_ak47_seed'] = {
        label = 'AK47 Samen',
        weight = 200,
        stack = true,
        close = false,
        client = { 
           image = "weed_seed.png",
           event = "qbx_weed:client:useSeed"
         },
    },

    ['weed_amnesia'] = {
      label = 'Amnesia 2g',
      weight = 200,
      stack = true,
      close = false,
      client = { 
         image = "weed_baggy.png" 
       },
    },

    ['weed_amnesia_seed'] = {
        label = 'Amnesia Samen',
        weight = 200,
        stack = true,
        close = false,
        client = { 
           image = "weed_seed.png",
           event = "qbx_weed:client:useSeed"
         },
    },

    ['weed_ogkush'] = {
      label = 'OG Kush 2g',
      weight = 200,
      stack = true,
      close = false,
      client = { 
         image = "weed_baggy.png" 
       },
    },

    ['weed_ogkush_seed'] = {
        label = 'OG Kush Samen',
        weight = 200,
        stack = true,
        close = false,
        client = { 
           image = "weed_seed.png",
           event = "qbx_weed:client:useSeed"
         },
    },

     ['weed_purplehaze'] = {
        label = 'Purple Haze 2g',
        weight = 200,
        stack = true,
        close = false,
        client = { 
           image = "weed_baggy.png" 
         },
    },

    ['weed_purplehaze_seed'] = {
        label = 'Purple Haze Samen',
        weight = 200,
        stack = true,
        close = false,
        client = { 
           image = "weed_seed.png",
           event = "qbx_weed:client:useSeed"
         },
    },

    ['weed_skunk'] = {
        label = 'Skunk 2g',
        weight = 200,
        stack = true,
        close = false,
        client = { 
           image = "weed_baggy.png" 
         },
    },

    ['weed_skunk_seed'] = {
        label = 'Skunk Samen',
        weight = 200,
        stack = true,
        close = false,
        client = { 
           image = "weed_seed.png",
           event = "qbx_weed:client:useSeed"
         },
    },

    ['weed_whitewidow'] = {
        label = 'White Widow 2g',
        weight = 200,
        stack = true,
        close = false,
        client = { 
           image = "weed_baggy.png" 
         },
    },

    ['weed_whitewidow_seed'] = {
        label = 'White Widow Samen',
        weight = 200,
        stack = true,
        close = false,
        client = { 
           image = "weed_seed.png",
           event = "qbx_weed:client:useSeed"
         },
    },

    ['weedgrinder'] = {
        label = 'Weed-Grinder',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "weedgrinder.png" 
         },
    },

    ['wetcannabis'] = {
        label = 'Feuchtes Cannabis',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "wetcannabis.png" 
         },
    },

    ['white_aliens'] = {
        label = 'Weiße Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_white.png" 
         },
    },

    ['white_aliens2'] = {
        label = 'Weiße Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_white2.png" 
         },
    },

    ['white_aliens3'] = {
        label = 'Weiße Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_white3.png" 
         },
    },

    ['white_aliens4'] = {
        label = 'Weiße Aliens',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "alien_white4.png" 
         },
    },

    ['white_cats'] = {
        label = 'Weiße Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_white.png" 
         },
    },

    ['white_cats2'] = {
        label = 'Weiße Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_white2.png" 
         },
    },

    ['white_cats3'] = {
        label = 'Weiße Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_white3.png" 
         },
    },

    ['white_cats4'] = {
        label = 'Weiße Katzen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "kitty_white4.png" 
         },
    },

    ['white_pl'] = {
        label = 'Weißes PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_white.png" 
         },
    },

    ['white_pl2'] = {
        label = 'Weißes PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_white2.png" 
         },
    },

    ['white_pl3'] = {
        label = 'Weißes PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_white3.png" 
         },
    },

    ['white_pl4'] = {
        label = 'Weißes PL',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "PL_white4.png" 
         },
    },

    ['white_playboys'] = {
        label = 'Weiße Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_white.png" 
         },
    },

    ['white_playboys2'] = {
        label = 'Weiße Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_white2.png" 
         },
    },

    ['white_playboys3'] = {
        label = 'Weiße Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_white3.png" 
         },
    },

    ['white_playboys4'] = {
        label = 'Weiße Frucht',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "playboy_white4.png" 
         },
    },

    ['white_trolls'] = {
        label = 'Weiße Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_white.png" 
         },
    },

    ['white_trolls2'] = {
        label = 'Weiße Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_white2.png" 
         },
    },

    ['white_trolls3'] = {
        label = 'Weiße Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_white3.png" 
         },
    },

    ['white_trolls4'] = {
        label = 'Weiße Trolle',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "troll_white4.png" 
         },
    },

    ['white_xtc'] = {
        label = 'Weißes XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_white.png" 
         },
    },

    ['white_xtc2'] = {
        label = 'Weißes XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_white2.png" 
         },
    },

    ['white_xtc3'] = {
        label = 'Weißes XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_white3.png" 
         },
    },

    ['white_xtc4'] = {
        label = 'Weißes XTC',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "unstamped_white4.png" 
         },
    },

    ['wildcherry_tabs'] = {
        label = 'Wildkirschen-Pappen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'wildcherry_tabs.png' 
         },
    },

    ['wildcherrysheet'] = {
        label = 'Wildkirschen-Bogen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'wildcherrysheet.png' 
         },
    },

    ['xanax'] = {
        label = 'Zany',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'xanax.png' 
         },
    },

    ['xanax_prescription'] = {
        label = 'Zany-Rezept',
        weight = 250,
        stack = true,
        close = false,
        client = { 
           image = "adderalprescription.png" 
         },
    },

    ['xanaxbottle'] = {
        label = 'Zany-Flasche',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'pillbottle.png' 
         },
    },

    ['xtcburner'] = {
        label = 'XTC-Wegwerfhandy',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = "gta5phone.png" 
         },
    },

    ['yinyang_tabs'] = {
        label = 'Yin-und-Yang-Pappen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'yinyang_tabs.png' 
         },
    },

    ['yinyangsheet'] = {
        label = 'Yin-und-Yang-Bogen',
        weight = 100,
        stack = true,
        close = true,
        client = { 
           image = 'yinyangsheet.png' 
         },
    },

    ['weed_nutrition'] = {
        label = 'Pflanzennahrung',
        weight = 500,
        stack = true,
        close = true,
        client = { 
           image = "weed_nutrition.png" 
         },
    },

    ['housekey'] = {
        label = 'Hausschlüssel',
        weight = 0.250,
        stack = false,
        close = true,
        description = 'Dein Hausschlüssel, verlier ihn nicht.',
        server = {
            export = 'qs-housing.useHouseKey'
        },
        consume = 0
    },

    ['weed_white-widow'] = {
        label = 'White Widow Weed',
        weight = 150,
        stack = false,
    },

    ['weed_purple-haze'] = {
        label = 'Purple Haze Weed',
        weight = 150,
        stack = false,
    },

    ['weed_og-kush'] = {
        label = 'OG Kush Weed',
        weight = 150,
        stack = false,
    },

    ['weed_white-widow_seed'] = {
        label = 'White Widow Samen',
        weight = 50,
        stack = false,
    },

    ['weed_purple-haze_seed'] = {
        label = 'Purple Haze Samen',
        weight = 50,
        stack = false,
    },

    ['weed_og-kush_seed'] = {
        label = 'OG Kush Samen',
        weight = 50,
        stack = false,
    },

    ['police_stormram'] = {
        label = 'Polizei Rammbock',
        weight = 800,
        stack = false,
    },

    ['bread'] = {
        label = 'Brot',
        weight = 200,
        stack = true,
    },

    ['cheese'] = {
        label = 'Käse',
        weight = 150,
        stack = true,
    },

    ['sausage'] = {
        label = 'Wurst',
        weight = 200,
        stack = true,
    },

    ['meat'] = {
        label = 'Rohes Fleisch',
        weight = 300,
        stack = true,
    },

    ['pasta'] = {
        label = 'Nudeln',
        weight = 200,
        stack = true,
    },

    ['tomato'] = {
        label = 'Tomate',
        weight = 100,
        stack = true,
    },

    ['dough'] = {
        label = 'Teig',
        weight = 250,
        stack = true,
    },

    ['chicken'] = {
        label = 'Hühnchen',
        weight = 300,
        stack = true,
    },

    ['spices'] = {
        label = 'Gewürze',
        weight = 50,
        stack = true,
    },

    ['lettuce'] = {
        label = 'Salatblatt',
        weight = 100,
        stack = true,
    },

    ['egg'] = {
        label = 'Ei',
        weight = 60,
        stack = true,
    },

    ['fish'] = {
        label = 'Fisch',
        weight = 300,
        stack = true,
    },

    ['potato'] = {
        label = 'Kartoffel',
        weight = 150,
        stack = true,
    },

    ['toast'] = {
        label = 'Toast',
        weight = 200,
        stack = true,
    },

    ['hotdog'] = {
        label = 'Hot Dog',
        weight = 350,
        stack = true,
    },

    ['pasta_plate'] = {
        label = 'Nudelteller',
        weight = 400,
        stack = true,
    },

    ['pizza'] = {
        label = 'Pizza',
        weight = 500,
        stack = true,
    },

    ['steak'] = {
        label = 'Gegrilltes Steak',
        weight = 450,
        stack = true,
    },

    ['chicken_meal'] = {
        label = 'Hähnchen-Mahlzeit',
        weight = 450,
        stack = true,
    },

    ['luxury_dinner'] = {
        label = 'Luxus-Dinner',
        weight = 600,
        stack = false,
    },

    ['salad'] = {
        label = 'Salat',
        weight = 250,
        stack = true,
    },

    ['omelette'] = {
        label = 'Omelett',
        weight = 300,
        stack = true,
    },

    ['fish_chips'] = {
        label = 'Fish & Chips',
        weight = 450,
        stack = true,
    },

    ['gasmask'] = {
        label = 'Gasmaske',
        weight = 1000,
        stack = false,
        close = true,
        description = 'Eine Schutzmaske vor giftigen Dämpfen und Chemikalien.',
        client = {
            image = 'WEAPON_BZGAS.png',
        }
    },

    ['toothbrush'] = {
        label = 'Zahnbürste',
        weight = 50,
        stack = true,
        close = true,
        description = 'Damit deine Zähne gesund bleiben und nicht ausfallen.'
    },

    ['soap'] = {
        label = 'Seife',
        weight = 150,
        stack = true,
        close = true,
        description = 'Körperpflege ist wichtig, falls keine Dusche in der Nähe ist.'
    },

    ['deodorant'] = {
        label = 'Deo',
        weight = 200,
        stack = true,
        close = true,
        description = 'Überdeckt den schlimmsten Gestank für eine kurze Zeit.'
    },
    ['car_body'] = {
        label = 'Karosserieteil',
        weight = 5000,
        stack = true,
        close = true,
        description = 'Ersatzteil für die Karosserie'
    },

    ['car_fueltank'] = {
        label = 'Fahrzeugtank',
        weight = 3000,
        stack = true,
        close = true,
        description = 'Ersatztank für ein Fahrzeug'
    },

    ['car_engineblock'] = {
        label = 'Motorblock',
        weight = 50000,
        description = 'Ein schwerer Motorblock für ein Fahrzeug.',
        client = {
            image = 'car_engineblock.png',
        }
    },
    ['car_radiator'] = {
        label = 'Kühler',
        weight = 5000,
        description = 'Ein Fahrzeugkühler.',
        client = {
            image = 'car_radiator.png',
        }
    },
    ['car_axle'] = {
        label = 'Fahrzeugachse',
        weight = 15000,
        description = 'Eine Achse für ein Fahrzeug.',
        client = {
            image = 'car_axle.png',
        }
    },
    ['car_brakes'] = {
        label = 'Bremsanlage',
        weight = 8000,
        description = 'Bremsen für ein Fahrzeug.',
        client = {
            image = 'car_brakes.png',
        }
    },
    ['car_clutch'] = {
        label = 'Kupplung',
        weight = 6000,
        description = 'Eine Kupplung für ein Fahrzeug.',
        client = {
            image = 'car_clutch.png',
        }
    },
    ['car_body'] = {
        label = 'Karosserieteile',
        weight = 20000,
        description = 'Karosserieteile für ein Fahrzeug.',
        client = {
            image = 'car_body.png',
        }
    },
    ['car_fueltank'] = {
        label = 'Kraftstofftank',
        weight = 10000,
        description = 'Ein Tank für ein Fahrzeug.',
        client = {
            image = 'car_fueltank.png',
        }
    },
    ['motor_oil'] = {
        label = 'Motoröl',
        weight = 2000,
        description = 'Hochwertiges Motoröl.',
        client = {
            image = 'motor_oil.png',
        }
    },
    ['car_tire'] = {
        label = 'Autoreifen',
        weight = 8000,
        description = 'Ein hochwertiger Autoreifen mit Felge. (Mechanikerbedarf)',
        client = {
            image = 'car_tire.png',
        }
    },
    ['motor_oil_recycled'] = {
        label = 'Recyceltes Motoröl',
        weight = 800,
        description = 'Gefiltertes Altöl. Reicht zum Füllen, aber die Qualität ist bescheiden (max. 65%).',
        client = {
            image = 'motor_oil_recycled.png',
        }
    },
    ['oil_pan'] = {
        label = 'Ölauffangwanne',
        weight = 5000,
        description = 'Eine Wanne, um Altöl sicher aufzufangen.',
        client = {
            image = 'oil_pan.png',
        }
    },
    ['oil_absorbent'] = {
        label = 'Ölbindemittel',
        weight = 2000,
        description = 'Körniges Bindemittel, um ausgelaufene Ölflecken aufzusaugen.',
        client = {
            image = 'oil_absorbent.png',
        }
    },
    ['oil_waste'] = {
        label = 'Altöl',
        weight = 3000,
        description = 'Entsorgungspflichtiges Altöl oder ölverschmutzter Abfall.',
        client = {
            image = 'oil_waste.png',
        }
    },
    ['car_transmission'] = {
        label = 'Getriebe',
        weight = 30000,
        description = 'Ein Fahrzeuggetriebe.',
        client = {
            image = 'car_transmission.png',
        }
    },
    ['car_suspension'] = {
        label = 'Federung',
        weight = 12000,
        description = 'Fahrzeugfederung/Stoßdämpfer.',
        client = {
            image = 'car_suspension.png',
        }
    },
    ['car_battery'] = {
        label = 'Autobatterie',
        weight = 15000,
        description = 'Eine 12V Autobatterie.',
        client = {
            image = 'car_battery.png',
        }
    },
    ['car_alternator'] = {
        label = 'Lichtmaschine',
        weight = 7000,
        description = 'Lichtmaschine für ein Auto.',
        client = {
            image = 'car_alternator.png',
        }
    },
    ['car_sparkplugs'] = {
        label = 'Zündkerzen',
        weight = 500,
        description = 'Ein Set Zündkerzen.',
        client = {
            image = 'car_sparkplugs.png',
        }
    },
    ['car_exhaust'] = {
        label = 'Auspuff',
        weight = 8000,
        description = 'Eine Auspuffanlage.',
        client = {
            image = 'car_exhaust.png',
        }
    },
    ['car_steering'] = {
        label = 'Lenkgetriebe',
        weight = 10000,
        description = 'Ein Lenkgetriebe.',
        client = {
            image = 'car_steering.png',
        }
    },
    ['car_electronics'] = {
        label = 'Fahrzeugelektronik',
        weight = 2000,
        description = 'Steuergerät und Elektronik.',
        client = {
            image = 'car_electronics.png',
        }
    },
    ['car_fuelpump'] = {
        label = 'Kraftstoffpumpe',
        weight = 1500,
        description = 'Eine Kraftstoffpumpe.',
        client = {
            image = 'car_fuelpump.png',
        }
    },
    ['car_turbo'] = {
        label = 'Turbolader',
        weight = 6000,
        description = 'Ein Turbolader.',
        client = {
            image = 'car_turbo.png',
        }
    },
    ['car_drivebelt'] = {
        label = 'Keilriemen',
        weight = 800,
        description = 'Ein Keilriemen.',
        client = {
            image = 'car_drivebelt.png',
        }
    },
    ['car_airfilter'] = {
        label = 'Luftfilter',
        weight = 1000,
        description = 'Ein Luftfilter.',
        client = {
            image = 'car_airfilter.png',
        }
    },
    ['car_waterpump'] = {
        label = 'Wasserpumpe',
        weight = 3000,
        description = 'Eine Wasserpumpe.',
        client = {
            image = 'car_waterpump.png',
        }
    },

        ['ecola'] = {
        label = 'eCola',
        weight = 200,
        client = {
            image = 'ecola.png'
        }
    },
        ['orangotang'] = {
        label = 'Orang-O-Tang',
        weight = 200,
        client = {
            image = 'orangotang.png'
        }
    },
        ['tea'] = {
        label = 'Tee',
        weight = 200,
        client = {
            image = 'tea.png'
        }
    },
        ['eggsandwich'] = {
        label = 'Eiersandwich',
        weight = 250,
        client = {
            image = 'eggsandwich.png'
        }
    },
        ['tunasandwich'] = {
        label = 'Thunfischsandwich',
        weight = 250,
        client = {
            image = 'tunasandwich.png'
        }
    },
        ['beer_am'] = {
        label = 'AM Beer',
        weight = 300,
        client = {
            image = 'beer_am.png'
        }
    },
        ['beer_logger'] = {
        label = 'Logger Beer',
        weight = 300,
        client = {
            image = 'beer_logger.png'
        }
    },
        ['beer_patriot'] = {
        label = 'Patriot Beer',
        weight = 300,
        client = {
            image = 'beer_patriot.png'
        }
    },
        ['whiskey_macbeth'] = {
        label = 'Macbeth Whiskey',
        weight = 500,
        client = {
            image = 'whiskey_macbeth.png'
        }
    },
        ['vodka'] = {
        label = 'Wodka',
        weight = 500,
        client = {
            image = 'vodka.png'
        }
    },
        ['rum'] = {
        label = 'Rum',
        weight = 500,
        client = {
            image = 'rum.png'
        }
    },
        ['tequila'] = {
        label = 'Tequila',
        weight = 500,
        client = {
            image = 'tequila.png'
        }
    },
        ['wine_red'] = {
        label = 'Rotwein',
        weight = 500,
        client = {
            image = 'wine_red.png'
        }
    },
    ['wine_white'] = {
        label = 'Weißwein',
        weight = 500,
        client = {
            image = 'wine_white.png'
        }
    }
}