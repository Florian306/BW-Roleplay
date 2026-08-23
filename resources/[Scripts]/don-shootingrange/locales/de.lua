return {
	error = {
		not_signed_waiver = 'Du musst die Verzichtserklärung unterschreiben, bevor du den Schießstand betrittst..',
		has_waiver = 'Du hast die Verzichtserklärung bereits unterschrieben..',
		has_record = 'Du hast Vorstrafen..',
		has_license = 'Du hast diese Lizenz bereits..',
		no_funds = 'Du hast nicht genug Geld..',
		failed_waiver = 'Du bist bei der Verzichtserklärung durchgefallen..',
		failed_license = 'Du bist bei der Lizenzprüfung durchgefallen..',
		not_weapon = 'Du brauchst eine Waffe, um auf Ziele zu schießen..',
		not_highscore = 'Du hast es nicht geschafft, deinen alten Rekord von %{old_score} mit %{score} Punkten zu schlagen!',
		no_ammo = 'Lade deine Waffe nach..'
	},
	success = {
		enter_range = 'Gehe zum Schießstand..',
		passed_waiver = 'Du hast die Verzichtserklärung bestanden!',
		passed_license = 'Herzlichen Glückwunsch, du hast deinen %{license} Kurs abgeschlossen.',
		head_to_hall = 'Gehe zum Rathaus, um deine %{license} Lizenz zu kaufen.',
		new_score = 'Du hast einen neuen Rekord von %{score} aufgestellt!',
		highscore = 'Du hast deinen alten Rekord von %{old_score} mit %{score} Punkten geschlagen!',
		license_score = 'Du hast einen %{license} Test mit einem neuen Rekord von %{score} abgeschlossen!'
	},
	info = {
		canceled = 'Du hast den Test abgebrochen..',
		score = 'Punkte : %{score} Punkt(e)'
	},
	blip = {
		label = '%{name} Schießstand',
		title = 'Los Santos Gun Club',
		icon = {title = 'Aktuelle Nutzer', text = '%{count} von %{max}'}
	},
	text = {
		signup = '[~g~E~w~] - Am Schießstand anmelden',
		quit = '[~r~E~w~] - Sitzung beenden',
		in_use = '~r~Schießstand in Benutzung~w~',
		start = '[~g~E~w~] - Schießübung starten'
	},
	target = {
		signup = 'Am Schießstand anmelden',
		quit = 'Sitzung beenden',
		start = 'Sitzung starten'
	},
	logs = {
		title = 'Don Shootingrange',
		completed_test = '**%{playername}** (Identifier: %{identifier} | ID: %{playerid}) hat die %{license} Lizenz erhalten.',
		exploit_kick = '**%{playername}** (Identifier: %{identifier} | ID: %{playerid}) wurde gekickt, weil er versucht hat, den Schießstand mit einer Waffe zu verlassen.'
	},
	menu = {
		styling = {
			header = {
				main = '<center><img src= %{header} width="100%" height="100%"></center>',
				sub = '<center><h1>%{header}</h1></center>'
			},
			text = {
				main = '<center><p>%{text}</p></center>',
				subs = {
					test = '<center><strong>%{weapon}</strong> %{weapon_name}<br><strong>%{display}</strong> %{display_time}<br><strong>%{limit}</strong> %{target_limit}</center>',
					test_cost = '<center><strong>%{weapon}</strong> %{weapon_name}<br><strong>%{cost}</strong> $%{cost_amount}<br><strong>%{display}</strong> %{display_time}<br><strong>%{limit}</strong> %{target_limit}</center>',
					score = '<center><strong>%{test}</strong> %{test_name}<br><strong>%{score}</strong> %{score_count}<br><strong>%{hit}</strong> %{hit_count}</center>'
				}
			}
		},
		main = {
			back = 'Zurück',
			practice = {
				header = 'Übungssitzungen',
				text = 'Wähle eine Übungssitzung zum Starten'
			},
			licensing = {
				header = 'Lizenzierung',
				text = 'Schließe dein Waffenschein-Training ab'
			},
			waiver = {
				header = 'Verzichtserklärung',
				text = 'Unterschreibe die Verzichtserklärung für den Schießstand'
			},
			scoreboard = {
				header = 'Bestenliste',
				text = 'Sieh dir die Bestenlisten an'
			},
			custom = {
				header = 'Benutzerdefiniertes Spiel',
				text = 'Erstelle ein benutzerdefiniertes Spiel für dich'
			}
		},
		tests = {
			subs = {
				types = {'Leicht', 'Mittel', 'Schwer', 'Waffenschein'},
				weapon_types = {'Pistole', 'MP', 'Gewehr', 'Schrotflinte', 'Scharfschütze', 'Schwer', 'Maschinengewehr', 'Persönlich'},
				cost = 'Kosten:',
				weapon = 'Waffe:',
				display = 'Anzeigezeit:',
				limit = 'Ziellimit:'
			},
		},
		scoreboard = {
			main = {
				range = {
					header = 'Schießstand',
					text = 'Sieh dir die Bestenlisten an'
				},
				scoreboard = {
					header = 'Bestenlisten',
					text = 'Sieh dir die auf Zeit basierenden Bestenlisten an'
				},
				hall_of_fame = {
					header = 'Hall of Fame',
					text = 'Sieh dir die Ruhmeshalle an'
				},
				my_scores = {
					header = 'Meine Punkte',
					text = 'Sieh dir deine Punkte an'
				}
			},
			subs = {
				custom = {
					header = 'Benutzerdefiniert',
					text = 'Sieh dir die benutzerdefinierten Bestenlisten an'
				},
				scoreboard = {
					daily = {
						header = 'Täglich',
						text = 'Sieh dir die täglichen Bestenlisten an',
						icon = 'fas fa-stopwatch',
					},
					weekly = {
						header = 'Wöchentlich',
						text = 'Sieh dir die wöchentlichen Bestenlisten an'
					},
					monthly = {
						header = 'Monatlich',
						text = 'Sieh dir die monatlichen Bestenlisten an'
					},
					subs = {
						test = 'Test: ',
						score = 'Punkte:',
						hit = 'Treffer:'
					}
				},
				hall_of_fame = {
					header = 'All Time Top 10',
					text = 'Sieh dir die Top 10 der Ruhmeshalle an'
				},
			}
		},
		custom_match = {
			costs = {
				header = 'Gebühren',
				sub = '$%{amount}'
			},
			weapon = {
				header = 'Benutzerdefiniertes Spiel',
				text = 'Wähle eine Waffe:'
			},
			time = {
				header = 'Benutzerdefiniertes Spiel',
				text = 'Wähle eine Anzeigezeit:',
				sub = '%{time} mS'
			},
			target = {
				header = 'Benutzerdefiniertes Spiel',
				text = 'Wähle einen Zieltyp:'
			},
			limit = {
				header = 'Benutzerdefiniertes Spiel',
				text = 'Wähle eine Zielanzahl:',
				sub = '%{count} Ziele'
			}
		},
	},
	questionaires = {
		waiver = {
			title = 'Verzichtserklärung Schießstand',
			description = 'Schließe diese Verzichtserklärung ab, um den Schießstand betreten zu können.',
			questions = {
				{
					question = 'Bist du eine volljährige Person im Staat San Andreas?',
					answers = {
						'Ja',
						'Ich mag Süßigkeiten',
						'Nein',
						'Keine Antwort'
					}
				},
				{
					question = 'Verzichtest du auf dein Recht, den Besitzer dieses Schießstandes zu verklagen?',
					answers = {
						'Nein',
						'Keine Antwort',
						'Ja',
						'Was sind Rechte?'
					}
				},
				{
					question = 'Stimmst du zu, diesen Schießstand nicht für illegale Aktivitäten zu nutzen?',
					answers = {
						'Keine Antwort',
						'Nein',
						'Ich bin kriminell',
						'Ja'
					}
				},
				{
					question = 'Stimmst du den Bedingungen der Verzichtserklärung zu?',
					answers = {
						'Nein',
						'Ja',
						'Keine Antwort',
						'Was sind Bedingungen?'
					}
				}
			}
		},
		license = {
			title = 'Waffenschein-Test',
			description = 'Für deinen Waffenschein abschließen.',
			questions = {
				{
					question = 'Darf ich im Staat San Andreas verdeckt eine Waffe tragen?',
					answers = {
						'Ja, solange ich einen Waffenschein habe.',
						'Ja, je nachdem, welche Waffe ich habe.',
						'21, kannst du was für mich tun?',
						'Nein, unter keinen Umständen.'
					}
				},
				{
					question = 'Wie sollte eine Schusswaffe gelagert werden, wenn sie nicht in Gebrauch ist?',
					answers = {
						'Hehe, Waffe macht Bumm!',
						'In einem verschlossenen Tresor',
						'Bei mir, ich meine, wer kontrolliert das schon?',
						'Im Handschuhfach meines Autos'
					}
				},
				{
					question = 'Wann sollte eine Schusswaffe entladen werden?',
					answers = {
						'Ist mir egal, ich bin kriminell',
						'Wenn ich an einem öffentlichen Ort bin',
						'Wenn ich sie jemandem zeige',
						'Nur in einer lebensbedrohlichen Situation'
					}
				},
				{
					question = 'Wie sollte man mit einer Schusswaffe umgehen?',
					answers = {
						'Mit Vorsicht?',
						'Auf Leute zielen',
						'Beim Laden auf den Boden zielen und beim Schießen von sich weg',
						'Eine Waffe sollte regelmäßig gereinigt und geölt werden'
					}
				},
				{
					question = 'Ich habe alle Fragen wahrheitsgemäß und nach bestem Wissen beantwortet.',
					answers = {
						'Ja.',
						'Ich kann nicht die Wahrheit sagen',
						'Keine Antwort',
						'Was ist nochmal eine Waffe?'
					}
				}
			}
		}
	}
}
