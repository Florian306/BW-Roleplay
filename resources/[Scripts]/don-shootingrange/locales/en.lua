return {
	error = {
		not_signed_waiver = 'You need to do the waiver before accessing the range..',
		has_waiver = 'You already signed the waiver..',
		has_record = 'You have a criminal record..',
		has_license = 'You already have this license..',
		no_funds = 'You don\'t have enough funds..',
		failed_waiver = 'You failed the waiver..',
		failed_license = 'You failed the license test..',
		not_weapon = 'You need a weapon to shoot targets..',
		not_highscore = 'You failed to beat your old score of %{old_score} with a score of %{score}!',
		no_ammo = 'Reload your weapon..'
	},
	success = {
		enter_range = 'Head to the range..',
		passed_waiver = 'You passed the waiver!',
		passed_license = 'Congratulations, you completed your %{license} course.',
		head_to_hall = 'Go to City Hall to purchase your %{license} license.',
		new_score = 'You set a new score of %{score}!',
		highscore = 'You beat your old score of %{old_score} with a score of %{score}!',
		license_score = 'You completed a %{license} test with a new score of %{score}!'
	},
	info = {
		canceled = 'You canceled the test..',
		score = 'Score : %{score} point(s)'
	},
	blip = {
		label = '%{name} Gun Range',
		title = 'Los Santos Gun Club',
		icon = {title = 'Current Users', text = '%{count} out of %{max}'}
	},
	text = {
		signup = '[~g~E~w~] - Gun Range Sign Up',
		quit = '[~r~E~w~] - Quit Session',
		in_use = '~r~Shooting Range In Use~w~',
		start = '[~g~E~w~] - Start Shooting Session'
	},
	target = {
		signup = 'Gun Range Sign Up',
		quit = 'Quit Session',
		start = 'Start Session'
	},
	logs = {
		title = 'Don Shootingrange',
		completed_test = '**%{playername}** (Identifier: %{identifier} | ID: %{playerid}) has been granted the %{license} license.',
		exploit_kick = '**%{playername}** (Identifier: %{identifier} | ID: %{playerid}) has been kicked for attempting to leave range with a weapon.'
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
			back = 'Previous',
			practice = {
				header = 'Practice Sessions',
				text = 'Choose a practice session to start'
			},
			licensing = {
				header = 'Licensing',
				text = 'Complete your Weapons License training'
			},
			waiver = {
				header = 'Waiver',
				text = 'Complete the waiver to access the range'
			},
			scoreboard = {
				header = 'Scoreboard',
				text = 'View the leaderboards'
			},
			custom = {
				header = 'Custom Game',
				text = 'Create a custom game for yourself'
			}
		},
		tests = {
			subs = {
				types = {'Easy', 'Medium', 'Hard', 'Weapon\'s License'},
				weapon_types = {'Pistol', 'SMG', 'Rifle', 'Shotgun', 'Sniper', 'Heavy', 'Machine Gun', 'Personal'},
				cost = 'Cost:',
				weapon = 'Weapon:',
				display = 'Display Time:',
				limit = 'Target Limit:'
			},
		},
		scoreboard = {
			main = {
				range = {
					header = 'Shooting Range',
					text = 'View the leaderboards'
				},
				scoreboard = {
					header = 'Leaderboards',
					text = 'View the timed leaderboards'
				},
				hall_of_fame = {
					header = 'Hall of Fame',
					text = 'View the hall of fame'
				},
				my_scores = {
					header = 'My Scores',
					text = 'View your scores'
				}
			},
			subs = {
				custom = {
					header = 'Custom',
					text = 'View the custom leaderboards'
				},
				scoreboard = {
					daily = {
						header = 'Daily',
						text = 'View the daily leaderboards',
						icon = 'fas fa-stopwatch',
					},
					weekly = {
						header = 'Weekly',
						text = 'View the weekly leaderboards'
					},
					monthly = {
						header = 'Monthly',
						text = 'View the monthly leaderboards'
					},
					subs = {
						test = 'Test: ',
						score = 'Score:',
						hit = 'Hit:'
					}
				},
				hall_of_fame = {
					header = 'All Time Top 10',
					text = 'View the top 10 hall of fame'
				},
			}
		},
		custom_match = {
			costs = {
				header = 'Fees',
				sub = '$%{amount}'
			},
			weapon = {
				header = 'Custom Game',
				text = 'Pick a weapon type:'
			},
			time = {
				header = 'Custom Game',
				text = 'Pick a display time:',
				sub = '%{time} mS'
			},
			target = {
				header = 'Custom Game',
				text = 'Pick a target type:'
			},
			limit = {
				header = 'Custom Game',
				text = 'Pick a target count:',
				sub = '%{count} Targets'
			}
		},
	},
	questionaires = {
		waiver = {
			title = 'Shooting Range Waiver',
			description = 'Complete this waiver to access the range.',
			questions = {
				{
					question = 'Are you a legal adult in the state of San Andreas?',
					answers = {
						'Yes',
						'I like Candy',
						'No',
						'No Answer'
					}
				},
				{
					question = 'Do you forfeit your rights to sue the owner of this shooting range?',
					answers = {
						'No',
						'No Answer',
						'Yes',
						'What Are Rights?'
					}
				},
				{
					question = 'Do you agree to not use this shooting range for any illegal activities?',
					answers = {
						'No Answer',
						'No',
						'I am a Criminal',
						'Yes'
					}
				},
				{
					question = 'Do you agree to the terms of the waiver?',
					answers = {
						'No',
						'Yes',
						'No Answer',
						'What Are Terms?'
					}
				}
			}
		},
		license = {
			title = 'Shooting Range License Test',
			description = 'Complete for your Weapon\'s License.',
			questions = {
				{
					question = 'In the state of San Andreas, can I concealed carry?',
					answers = {
						'Yes, as long as I have a license.',
						'Yes, depending on what weapon I have.',
						'21, Can you do something for me?',
						'No, not in any circumstances.'
					}
				},
				{
					question = 'How should a firearm be stored when not in use?',
					answers = {
						'Hehe, gun go BWAP!',
						'In a locked safe',
						'On my person, I mean no ones checking right?',
						'In my cars glove box'
					}
				},
				{
					question = 'When should a firearm be unloaded?',
					answers = {
						'I don\'t care, I\'m a criminal',
						'If I\'m in a public place',
						'When I\'m showing it to someone',
						'Only if I\'m in a life threatening situation'
					}
				},
				{
					question = 'How should a firearm be handled?',
					answers = {
						'With care?',
						'Point it at people',
						'Point it at the ground when loading, and point away from self when shooting',
						'A firearm should be regularly cleaned and oiled'
					}
				},
				{
					question = 'I have answered all of the questions truthfully and to the best of my knowledge.',
					answers = {
						'Yes.',
						'I\'m incappable of truth',
						'No Answer',
						'What\'s a gun again?'
					}
				}
			}
		}
	}
}
