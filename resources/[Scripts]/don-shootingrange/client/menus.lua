-- Copyright © 2022, Hulieo Anderson

do
  local duff, Citizen = duff, Citizen
  local bridge, locale, require = duff.bridge, duff.locale, duff.package.require
  local RES_NAME <const> = GetCurrentResourceName()
  local config = require 'shared.config' --[[@module 'shootingrange.shared.config']]
  local ICONS <const> = config.Icons
  local IMAGES <const> = config.Images
  local TESTS <const> = config.Tests
  local WEAPONS <const> = config.Weapons
  local fees_enabled <const> = _FEES.enabled
  local Current = {} --[[@type {menu: string, args: table}[]=]]
  local await = Citizen.Await
  local t = locale.t

  local Menus = {
    Main = {},
    Practice = {},
    License = {},
    Waiver = {},
    Scoreboard = {
      Main = {},
      Range = {
        Main = {},
        Customs = {}
      },
      Timed = {},
      HOF = {}
    },
    Customs = {
      First = {},
      Time = {},
      Target = {},
      Final = {}
    },
    Questionaires = {
      Waiver = {
        Questions = {},
        Answers = {}
      },
      License = {
        Questions = {},
        Answers = {}
      },
    }
  }

  ---@param name string The name of the image to get.
  ---@return string nui_link NUI link to the image.
  local function get_nui_link(name)
    return 'https://cfx-nui-'..RES_NAME..'/images/'..name..'.png'
  end

  ---@return table[] menu The main menu.
  local function build_main()
    local menu = {
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.practice.header')}),
        description = t('menu.styling.text.main', {text = t('menu.main.practice.text')}),
        icon = ICONS.Main.practice,
        event_type = 'client',
        event = 'shootingrange:client:OpenPracticeMenu',
        hasSubMenu = true
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.scoreboard.header')}),
        description = t('menu.styling.text.main', {text = t('menu.main.scoreboard.text')}),
        icon = ICONS.Main.scoreboard,
        event_type = 'client',
        event = 'shootingrange:client:OpenScoreboardMenu',
        hasSubMenu = true
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.custom.header')}),
        description = t('menu.styling.text.main', {text = t('menu.main.custom.text')}),
        icon = ICONS.Main.customs,
        event_type = 'client',
        event = 'shootingrange:client:OpenCustomsMenu',
        hasSubMenu = true
      }
    }
    if _LICENSE_TESTS then
      menu[#menu + 1] = {
        header = t('menu.styling.header.sub', {header = t('menu.main.licensing.header')}),
        description = t('menu.styling.text.main', {text = t('menu.main.licensing.text')}),
        icon = ICONS.Main.licensing,
        event_type = 'client',
        event = 'shootingrange:client:OpenLicenseMenu',
        hasSubMenu = true
      }
    end
    if _CHECK_WAIVER then
      menu[#menu + 1] = {
        header = t('menu.styling.header.sub', {header = t('menu.main.waiver.header')}),
        description = t('menu.styling.text.main', {text = t('menu.main.waiver.text')}),
        icon = ICONS.Main.waiver,
        event_type = 'client',
        event = 'shootingrange:client:OpenWaiverQuestions',
        disabled = HasCompletedWaiver(),
        hasSubMenu = true
      }
    end
    bridge.registermenu('shootingrange:MainMenu', t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@param name string The name of the weapon to get.
  ---@return {name: string, label: string, weight: number, usable: boolean, unique: boolean}? item_data The item data.
  local function get_item(name)
    Wait(0)
    local p = promise.new()
    bridge.triggercallback(nil, 'shootingrange:server:GetItemData', function(result) p:resolve(result) end, name)
    return await(p)
  end

  ---@param name string The header of the menu.
  ---@param weapon string The weapon to use in the test.
  ---@param cost integer? The cost of the test.
  ---@param time number The time limit for the test.
  ---@param limit number The target limit for the test.
  ---@param params table The parameters for the menu.
  ---@return table menu The test menu.
  local function build_test_sub(name, weapon, cost, time, limit, params)
    local des_table = not cost and {
      weapon = t('menu.tests.subs.weapon'),
      weapon_name = get_item(weapon:lower()) and get_item(weapon:lower()).label or 'Unknown',
      display = t('menu.tests.subs.display'),
      display_time = time,
      limit = t('menu.tests.subs.limit'),
      target_limit = limit
    } or {
      weapon = t('menu.tests.subs.weapon'),
      weapon_name = get_item(weapon:lower()) and get_item(weapon:lower()).label or 'Unknown',
      cost = t('menu.tests.subs.cost'),
      cost_amount = cost,
      display = t('menu.tests.subs.display'),
      display_time = time,
      limit = t('menu.tests.subs.limit'),
      target_limit = limit
    }
    return {
      header = t('menu.styling.header.sub', {header = name}),
      description = t(not cost and 'menu.styling.text.subs.test' or 'menu.styling.text.subs.test_cost', des_table),
      icon = ICONS.Tests.main,
      event_type = params.isServer and 'server' or 'client',
      event = params.event,
      args = params.args,
      disabled = params.args.license and HasLicense(params.args.license)
    }
  end

  ---@return {menu: string, args: table} last_menu The last menu in the current menu stack.
  local function get_last_menu()
    return Current[2] and Current[2] or {menu = 'shootingrange:client:OpenMainMenu', args = {}}
  end

  ---@param menu string The menu to update the current menu to.
  ---@param args table? The arguments to update the current menu with.
  local function update_current_menu(menu, args)
    if #Current >= 2 then table.remove(Current, 2) end
    table.insert(Current, 1, {menu = menu, args = args or {}})
  end

  local return_to_main = {
    header = t('menu.styling.header.sub', {header = t('menu.main.back')}),
    icon = ICONS.Main.back,
    description = '',
    event_type = 'client',
    event = 'shootingrange:client:OpenMainMenu'
  }

  ---@param menu_type string The type of menu to build.
  ---@return table[] menu The menu.
  local function build_test_menu(menu_type)
    local menu = {
      return_to_main
    }
    for i = 1, #TESTS do
      if menu_type == 'PracticeMenu' and not TESTS[i].license or menu_type == 'LicenseMenu' and TESTS[i].license then
        local test = TESTS[i]
        local name = t('menu.tests.subs.types.'..i)
        local cost = _FEES and fees_enabled and _FEES.Tests[i] or 0
        local weapon, time, limit = test.weapon, test.time, test.limit
        menu[#menu + 1] = build_test_sub(name, weapon, cost, time, limit, {
          event = 'shootingrange:client:SetTestConfig',
          args = {test = i, weapon = weapon, time = time, limit = limit, license = false}
        })
      end
    end
    bridge.registermenu('shootingrange:'..menu_type, t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@return table[] menu The main scoreboard menu.
  local function build_scoreboard()
    local menu = {
      return_to_main,
      {
        header = t('menu.styling.header.sub', {header = t('menu.scoreboard.main.range.header')}),
        description = t('menu.styling.text.main', {text = t('menu.scoreboard.main.range.text')}),
        icon = ICONS.Scoreboard.range,
        event_type = 'client',
        event = 'shootingrange:client:OpenRangeScores',
        hasSubMenu = true
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.scoreboard.main.scoreboard.header')}),
        description = t('menu.styling.text.main', {text = t('menu.scoreboard.main.scoreboard.text')}),
        icon = ICONS.Scoreboard.timed,
        event_type = 'client',
        event = 'shootingrange:client:OpenTimedScores',
        hasSubMenu = true
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.scoreboard.main.hall_of_fame.header')}),
        description = t('menu.styling.text.main', {text = t('menu.scoreboard.main.hall_of_fame.text')}),
        icon = ICONS.Scoreboard.hall_of_fame,
        event_type = 'client',
        event = 'shootingrange:client:OpenHOFScores',
        hasSubMenu = true
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.scoreboard.main.my_scores.header')}),
        description = t('menu.styling.text.main', {text = t('menu.scoreboard.main.my_scores.text')}),
        icon = ICONS.Scoreboard.my_scores,
        event_type = 'server',
        event = 'shootingrange:server:GetHighscores',
        args = {self = true},
        hasSubMenu = true
      }
    }
    bridge.registermenu('shootingrange:ScoreboardMenu', t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@param phrase string The phrase to capitalise.
  ---@return string captilised The capitalised phrase.
  local function captilise(phrase)
    local words = {}
    for word in phrase:gmatch('%w+%\'?%w+') do words[#words + 1] = word:sub(1, 1):upper()..word:sub(2):lower() end
    return table.concat(words, ' ')
  end

  ---@param data table The data to build the menu with.
  local function receive_scores(data)
    local last = get_last_menu()
    local menu = {
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.back')}),
        icon = ICONS.Main.back,
        description = '',
        event_type = 'client',
        event = last.menu,
        args = last.args
      }
    }
    local icon = ICONS.Scoreboard.range
    if not data[1] then
      for _, test in pairs(data) do
        local name, score, acc, test_type = test.name, test.score, test.acc, test.test
        menu[#menu + 1] = {
          header = t('menu.styling.header.sub', {header = name}),
          description = t('menu.styling.text.subs.score', {
            test = t('menu.scoreboard.subs.scoreboard.subs.test'),
            test_name = IsWeaponValid(joaat(test_type)) and get_item(test_type:lower()).label or captilise(test_type),
            score = t('menu.scoreboard.subs.scoreboard.subs.score'),
            score_count = score,
            hit = t('menu.scoreboard.subs.scoreboard.subs.hit'),
            hit_count = acc
          }),
          icon = icon,
          disabled = true,
        }
      end
    else
      for i = 1, #data do
        local test = data[i]
        local name, score, acc, test_type = test.name, test.score, test.acc, test.test
        menu[#menu + 1] = {
          header = t('menu.styling.header.sub', {header = name}),
          description = t('menu.styling.text.subs.score', {
            test = t('menu.scoreboard.subs.scoreboard.subs.test'),
            test_name = IsWeaponValid(joaat(test_type)) and get_item(test_type:lower()).label or captilise(test_type),
            score = t('menu.scoreboard.subs.scoreboard.subs.score'),
            score_count = score,
            hit = t('menu.scoreboard.subs.scoreboard.subs.hit'),
            hit_count = acc
          }),
          icon = icon,
          disabled = true,
        }
      end
    end
    bridge.registermenu('shootingrange:ReceiveScores', t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    bridge.openmenu('shootingrange:ReceiveScores')
    update_current_menu('shootingrange:client:ReceiveScores', data)
  end

  ---@return table[] menu The range scores menu.
  local function build_range_scores()
    local menu = {
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.back')}),
        icon = ICONS.Main.back,
        description = '',
        event_type = 'client',
        event = 'shootingrange:client:OpenScoreboardMenu'
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.scoreboard.subs.custom.header')}),
        description = t('menu.styling.text.main', {text = t('menu.scoreboard.subs.custom.text')}),
        icon = ICONS.Scoreboard.range,
        event_type = 'client',
        event = 'shootingrange:client:OpenRangeCustoms'
      }
    }
    for i = 1, #TESTS do
      local test = TESTS[i]
      local name = t('menu.tests.subs.types.'..i)
      local weapon, time, limit = test.weapon, test.time, test.limit
      menu[#menu + 1] = build_test_sub(name, weapon, nil, time, limit, {
        event = 'shootingrange:server:GetHighscores',
        args = {location = GetClosestShootingRange(), test = i},
        isServer = true
      })
    end
    bridge.registermenu('shootingrange:RangeScores', t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@enum (key) weapon_types
  local weapon_types = {
    [`GROUP_PISTOL`] = t('menu.tests.subs.weapon_types.1'),
    [`GROUP_SMG`] = t('menu.tests.subs.weapon_types.2'),
    [`GROUP_RIFLE`] = t('menu.tests.subs.weapon_types.3'),
    [`GROUP_SHOTGUN`] = t('menu.tests.subs.weapon_types.4'),
    [`GROUP_SNIPER`] = t('menu.tests.subs.weapon_types.5'),
    [`GROUP_HEAVY`] = t('menu.tests.subs.weapon_types.6'),
    [`GROUP_MG`] = t('menu.tests.subs.weapon_types.7'),
    [`PERSONAL`] = t('menu.tests.subs.weapon_types.8')
  }

  ---@param weapon string|number The weapon to get the type of.
  ---@return string weapon_type The type of the weapon.
  local function get_weapon_type(weapon)
    return weapon_types[GetWeapontypeGroup(weapon)]
  end

  ---@param menu table The menu to add the weapon types to.
  ---@param data table The data to build the menu with.
  ---@return table[] menu The menu with the weapon types added.
  local function add_weapon_types(menu, data)
    for k, v in pairs(weapon_types) do
      menu[#menu + 1] = {
        header = t('menu.styling.header.sub', {header = v}),
        description = '',
        icon = ICONS.Tests.Customs.weapon,
        event_type = 'client',
        event = 'shootingrange:client:OpenWeaponMenu',
        hasSubMenu = true,
        args = {event = data.event, is_server = data.is_server, arg_name = data.arg_name, type = k}
      }
    end
    return menu
  end

  local function get_player_weapons()
    Wait(0)
    local p = promise.new()
    bridge.triggercallback(nil, 'shootingrange:server:GetPlayerWeapons', function(result) p:resolve(result) end)
    return await(p)
  end

  ---@param data table The data to build the menu with.
  ---@return table[] menu The weapon menu.
  local function build_weapon_menu(data)
    local last = get_last_menu()
    local menu = {
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.back')}),
        icon = ICONS.Main.back,
        description = '',
        event_type = 'client',
        event = last.menu,
        args = last.args
      }
    }
    local event = data.event
    local is_server = data.is_server
    local wep_type = data.type
    local arg_name = data.arg_name
    local is_personal = wep_type == `PERSONAL`
    local weapons = not is_personal and WEAPONS or get_player_weapons()
    for i = 1, #weapons do
      local weapon = weapons[i]
      if is_personal or GetWeapontypeGroup(weapon) == wep_type then
        local name = get_item(weapon:lower()).label
        menu[#menu + 1] = {
          header = t('menu.styling.header.sub', {header = name}),
          description = '',
          icon = ICONS.Tests.Customs.weapon,
          event_type = is_server and 'server' or 'client',
          event = event,
          args = {location = GetClosestShootingRange(), [arg_name] = weapon, is_personal = is_personal}
        }
      end
    end
    bridge.registermenu('shootingrange:WeaponMenu:'..wep_type..':'..arg_name, t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@return table[] menu The range customs menu.
  local function build_range_customs()
    local last = get_last_menu()
    local menu = add_weapon_types({
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.back')}),
        icon = ICONS.Main.back,
        description = '',
        event_type = 'client',
        event = last.menu,
        args = last.args
      }
    }, {
      event = 'shootingrange:server:GetHighscores',
      is_server = true,
      arg_name = 'test',
    })
    bridge.registermenu('shootingrange:RangeCustoms', t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@return table[] menu The timed scores menu.
  local function build_timed_scores()
    local menu = {
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.back')}),
        icon = ICONS.Main.back,
        description = '',
        event_type = 'client',
        event = 'shootingrange:client:OpenScoreboardMenu'
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.scoreboard.subs.scoreboard.daily.header')}),
        description = t('menu.styling.text.main', {text = t('menu.scoreboard.subs.scoreboard.daily.text')}),
        icon = ICONS.Scoreboard.timed,
        event_type = 'server',
        event = 'shootingrange:server:GetHighscores',
        args = {dur = 'day'}
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.scoreboard.subs.scoreboard.weekly.header')}),
        description = t('menu.styling.text.main', {text = t('menu.scoreboard.subs.scoreboard.weekly.text')}),
        icon = ICONS.Scoreboard.timed,
        event_type = 'server',
        event = 'shootingrange:server:GetHighscores',
        args = {dur = 'week'}
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.scoreboard.subs.scoreboard.monthly.header')}),
        description = t('menu.styling.text.main', {text = t('menu.scoreboard.subs.scoreboard.monthly.text')}),
        icon = ICONS.Scoreboard.timed,
        event_type = 'server',
        event = 'shootingrange:server:GetHighscores',
        args = {dur = 'month'}
      }
    }
    bridge.registermenu('shootingrange:TimedScores', t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@return table[] menu The HOF scores menu.
  local function build_HOF_scores()
    local menu = {
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.back')}),
        icon = ICONS.Main.back,
        description = '',
        event_type = 'client',
        event = 'shootingrange:client:OpenScoreboardMenu'
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.scoreboard.subs.hall_of_fame.header')}),
        description = t('menu.styling.text.main', {text = t('menu.scoreboard.subs.hall_of_fame.text')}),
        icon = ICONS.Scoreboard.hall_of_fame,
        event_type = 'server',
        event = 'shootingrange:server:GetHighscores',
        args = {dur = 'all'}
      }
    }
    bridge.registermenu('shootingrange:HOFScores', t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@return table[] menu The customs first menu.
  local function build_customs_first()
    local last = get_last_menu()
    local menu = add_weapon_types(
    {
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.back')}),
        icon = ICONS.Main.back,
        description = '',
        event_type = 'client',
        event = last.menu,
        args = last.args
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.custom_match.costs.header')}),
        description = t('menu.styling.text.main', {text = t('menu.tests.subs.cost')..' '..t('menu.custom_match.costs.sub', {amount = fees_enabled and _FEES.Tests[-1] or 0})}),
        icon = ICONS.Main.customs,
        disabled = true,
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.custom_match.weapon.header')}),
        description = t('menu.styling.text.main', {text = t('menu.custom_match.weapon.text')}),
        icon = ICONS.Main.customs,
        disabled = true,
      }
    }, {
      event = 'shootingrange:client:OpenCustomsTime',
      is_server = false,
      arg_name = 'weapon',
    })
    bridge.registermenu('shootingrange:CustomsFirst', t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@param data {weapon: string, is_personal: boolean?} The data to build the menu with.
  ---@return table[] menu The customs next menu.
  local function build_customs_time(data)
    local last = get_last_menu()
    local menu = {
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.back')}),
        icon = ICONS.Main.back,
        description = '',
        event_type = 'client',
        event = last.menu,
        args = last.args
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.custom_match.time.header')}),
        description = t('menu.styling.text.main', {text = t('menu.custom_match.time.text')}),
        icon = ICONS.Main.customs,
        disabled = true,
      }
    }
    for i = 1, 10 do
      local time = i * 250
      menu[#menu + 1] = {
        header = t('menu.styling.header.sub', {header = time}),
        description = '',
        icon = ICONS.Tests.Customs.time,
        event_type = 'client',
        event = 'shootingrange:client:OpenCustomsTarget',
        args = {weapon = data.weapon, is_personal = data.is_personal, time = time}
      }
    end
    bridge.registermenu('shootingrange:CustomsTime', t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@param data {weapon: string, is_personal: boolean?, time: integer} The data to build the menu with.
  ---@return table[] menu The customs target menu.
  local function build_customs_target(data)
    local last = get_last_menu()
    local menu = {
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.back')}),
        icon = ICONS.Main.back,
        description = '',
        event_type = 'client',
        event = last.menu,
        args = last.args
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.custom_match.target.header')}),
        description = t('menu.styling.text.main', {text = t('menu.custom_match.target.text')}),
        icon = ICONS.Main.customs,
        disabled = true,
      }
    }
    for i = 1, #IMAGES.Targets do
      local target = IMAGES.Targets[i]
      menu[#menu + 1] = {
        header = t('menu.styling.header.main', {header = get_nui_link(target)}),
        description = '',
        icon = '',
        event_type = 'client',
        event = 'shootingrange:client:OpenCustomsFinal',
        args = {weapon = data.weapon, is_personal = data.is_personal, time = data.time, target = target}
      }
    end
    bridge.registermenu('shootingrange:CustomsTarget', t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@param data {weapon: string, is_personal: boolean?, time: integer, target: string} The data to build the menu with.
  ---@return table[] menu The customs final menu.
  local function build_customs_final(data)
    local last = get_last_menu()
    local menu = {
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.back')}),
        icon = ICONS.Main.back,
        description = '',
        event_type = 'client',
        event = last.menu,
        args = last.args
      },
      {
        header = t('menu.styling.header.sub', {header = t('menu.custom_match.limit.header')}),
        description = t('menu.styling.text.main', {text = t('menu.custom_match.limit.text')}),
        icon = ICONS.Main.customs,
        disabled = true,
      }
    }
    local weapon = data.weapon
    for i = 1, 10 do
      local limit = i * 5
      menu[#menu + 1] = {
        header = t('menu.styling.header.sub', {header = limit}),
        description = '',
        icon = ICONS.Tests.Customs.limit,
        event_type = 'client',
        event = 'shootingrange:client:SetTestConfig',
        args = {test = weapon:lower(), weapon = weapon, is_personal = data.is_personal, time = data.time, target = data.target, limit = limit, license = false}
      }
    end
    bridge.registermenu('shootingrange:CustomsFinal', t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@param question integer The question to check the player's answer for.
  ---@param type string The type of question to check the player's answer for.
  ---@return boolean has_answered Whether the player has answered the question.
  local function has_player_answered_question(question, type)
    local p = promise.new()
    bridge.triggercallback(nil, 'shootingrange:server:CheckQuestion', function(result) p:resolve(result) end, question, type)
    return await(p)
  end

  ---@return table[] menu The waiver questions menu.
  local function build_waiver_questions()
    local menu =  {
      return_to_main,
      {
        header = t('menu.styling.header.sub', {header = t('questionaires.waiver.title')}),
        description = t('menu.styling.text.main', {text = t('questionaires.waiver.description')}),
        icon = ICONS.Main.waiver,
        disabled = true
      }
    }
    for i = 1, 10 do
      local question = t('questionaires.waiver.questions.'..i..'.question')
      if not question then break end
      menu[#menu + 1] = {
        header = t('menu.styling.text.main', {text = question}),
        description = '',
        disabled = has_player_answered_question(i, 'waiver'),
        icon = ICONS.Main.waiver,
        event_type = 'client',
        event = 'shootingrange:client:OpenAnswerMenu',
        args = {question = i, type = 'waiver'}
      }
    end
    bridge.registermenu('shootingrange:WaiverQuestions', t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@param license_type string The type of license to build the questions for.
  ---@return table[] menu The license questions menu.
  local function build_license_questions(license_type)
    local menu =  {
      {
        header = t('menu.styling.header.sub', {header = t('questionaires.license.title')}),
        description = t('menu.styling.text.main', {text = t('questionaires.license.description')}),
        icon = ICONS.Main.licensing,
        disabled = true
      }
    }
    for i = 1, 10 do
      local question = t('questionaires.license.questions.'..i..'.question')
      if not question then break end
      menu[#menu + 1] = {
        header = t('menu.styling.text.main', {text = question}),
        description = '',
        disabled = has_player_answered_question(i, 'license'),
        icon = ICONS.Main.waiver,
        event_type = 'client',
        event = 'shootingrange:client:OpenAnswerMenu',
        args = {question = i, type = 'license', license = license_type}
      }
    end
    bridge.registermenu('shootingrange:LicenseQuestions:'..license_type, t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  ---@param data {question: integer, type: string, license: string?} The data to build the menu with.
  ---@return table[] menu The answer menu.
  local function build_answer_menu(data)
    local q_type = 'questionaires.'..data.type
    local key = data.question
    local last = get_last_menu()
    local menu =  {
      {
        header = t('menu.styling.header.sub', {header = t('menu.main.back')}),
        icon = ICONS.Main.back,
        description = '',
        event_type = 'client',
        event = last.menu,
        args = last.args
      },
      {
        header = t('menu.styling.header.sub', {header = t(q_type..'.title')}),
        description = t('menu.styling.text.main', {text = t(q_type..'.questions.'..key..'.question')}),
        icon = ICONS.Main[data.type],
        disabled = true
      }
    }
    for i = 1, 10 do
      local answer = t(q_type..'.questions.'..key..'.answers.'..i)
      if not answer then break end
      menu[#menu + 1] = {
        header = t('menu.styling.text.main', {text = answer}),
        description = '',
        icon = ICONS.Main[data.type],
        event_type = 'server',
        event = 'shootingrange:server:AnswerQuestion',
        args = {question = key, answer = i, type = data.type, license = data.license}
      }
    end
    bridge.registermenu('shootingrange:AnswerMenu:'..data.type..':'..key, t('menu.styling.header.main', {header = get_nui_link(IMAGES.main)}), menu)
    return menu
  end

  local function open_main() -- Handler for opening the main menu.
    -- SetPlayerControl(PlayerId(), false, (1 << 1) | (1 << 2) | (1 << 6) | (1 << 7) | (1 << 8) | (1 << 9) | (1 << 12))
    Menus.Main = next(Menus.Main) and Menus.Main or build_main()
    bridge.openmenu('shootingrange:MainMenu')
    update_current_menu 'shootingrange:client:OpenMainMenu'
  end

  local function open_practice() -- Handler for opening the practice menu.
    Menus.Practice = next(Menus.Practice) and Menus.Practice or build_test_menu('PracticeMenu')
    bridge.openmenu('shootingrange:PracticeMenu')
    update_current_menu 'shootingrange:client:OpenPracticeMenu'
  end

  local function open_license() -- Handler for opening the license menu.
    Menus.License = next(Menus.License) and Menus.License or build_test_menu('LicenseMenu')
    bridge.openmenu('shootingrange:LicenseMenu')
    update_current_menu 'shootingrange:client:OpenLicenseMenu'
  end

  local function open_scoreboard() -- Handler for opening the scoreboard menu.
    Menus.Scoreboard.Main = next(Menus.Scoreboard.Main) and Menus.Scoreboard.Main or build_scoreboard()
    bridge.openmenu('shootingrange:ScoreboardMenu')
    update_current_menu 'shootingrange:client:OpenScoreboardMenu'
  end

  local function open_range_scores() -- Handler for opening the range scores menu.
    Menus.Scoreboard.Range.Main = next(Menus.Scoreboard.Range.Main) and Menus.Scoreboard.Range.Main or build_range_scores()
    bridge.openmenu('shootingrange:RangeScores')
    update_current_menu 'shootingrange:client:OpenRangeScores'
  end

  ---@param data {event: string, is_server: boolean?, arg_name: string, type: string} The data to build the menu with.
  local function open_weapons_menu(data) -- Handler for opening the weapons sub-menus.
    local wep_type = data.type
    local arg = data.arg_name
    if not Menus[wep_type] then Menus[wep_type] = {Weapons = {}} end
    if not Menus[wep_type].Weapons[arg] then Menus[wep_type].Weapons[arg] = {} end
    Menus[wep_type].Weapons[arg] = next(Menus[wep_type].Weapons[arg]) and Menus[wep_type].Weapons[arg] or build_weapon_menu(data)
    bridge.openmenu('shootingrange:WeaponMenu:'..wep_type..':'..arg)
    update_current_menu('shootingrange:client:OpenWeaponMenu', data)
  end

  local function open_range_customs() -- Handler for opening the range customs menu.
    Menus.Scoreboard.Range.Customs = next(Menus.Scoreboard.Range.Customs) and Menus.Scoreboard.Range.Customs or build_range_customs()
    bridge.openmenu('shootingrange:RangeCustoms')
    update_current_menu 'shootingrange:client:OpenRangeCustoms'
  end

  local function open_timed_scores() -- Handler for opening the timed scores menu.
    Menus.Scoreboard.Timed = next(Menus.Scoreboard.Timed) and Menus.Scoreboard.Timed or build_timed_scores()
    bridge.openmenu('shootingrange:TimedScores')
    update_current_menu 'shootingrange:client:OpenTimedScores'
  end

  local function open_HOF_scores() -- Handler for opening the HOF scores menu.
    Menus.Scoreboard.HOF = next(Menus.Scoreboard.HOF) and Menus.Scoreboard.HOF or build_HOF_scores()
    bridge.openmenu('shootingrange:HOFScores')
    update_current_menu 'shootingrange:client:OpenHOFScores'
  end

  local function open_customs_first() -- Handler for opening the customs first menu.
    Menus.Customs.First = next(Menus.Customs.First) and Menus.Customs.First or build_customs_first()
    bridge.openmenu('shootingrange:CustomsFirst')
    update_current_menu 'shootingrange:client:OpenCustomsMenu'
  end

  ---@param data {weapon: string, is_personal: boolean?} The data to build the menu with.
  local function open_customs_time(data) -- Handler for opening the customs time menu.
    Menus.Customs.Time = build_customs_time(data)
    bridge.openmenu('shootingrange:CustomsTime')
    update_current_menu('shootingrange:client:OpenCustomsTime', data)
  end

  ---@param data {weapon: string, is_personal: boolean?, time: number} The data to build the menu with.
  local function open_customs_target(data) -- Handler for opening the customs target menu.
    Menus.Customs.Target = build_customs_target(data)
    bridge.openmenu('shootingrange:CustomsTarget')
    update_current_menu('shootingrange:client:OpenCustomsTarget', data)
  end

  ---@param data {weapon: string, is_personal: boolean?, time: number, target: string, [any]: any} The data to build the menu with.
  local function open_customs_final(data)
    Menus.Customs.Final = build_customs_final(data)
    bridge.openmenu('shootingrange:CustomsFinal')
    update_current_menu('shootingrange:client:OpenCustomsFinal', data)
  end

  ---@param rebuild boolean Whether to rebuild the menu.
  local function open_waiver_questions(rebuild)
    Menus.Questionaires.Waiver.Questions = not rebuild and next(Menus.Questionaires.Waiver.Questions) and Menus.Questionaires.Waiver.Questions or build_waiver_questions()
    bridge.openmenu('shootingrange:WaiverQuestions')
    update_current_menu 'shootingrange:client:OpenWaiverQuestions'
  end

  ---@param rebuild boolean Whether to rebuild the menu.
  ---@param license_type string The type of license to build the menu with.
  local function open_license_questions(rebuild, license_type)
    Menus.Questionaires.License.Questions = not rebuild and next(Menus.Questionaires.License.Questions) and Menus.Questionaires.License.Questions or build_license_questions(license_type)
    bridge.openmenu('shootingrange:LicenseQuestions:'..license_type)
    update_current_menu 'shootingrange:client:OpenLicenseQuestions'
  end

  ---@param data {question: integer, type: string, license: string?} The data to build the menu with.
  local function open_answer_menu(data)
    local menu_type = captilise(data.type)
    local key = data.question
    Menus.Questionaires[menu_type].Answers[key] = Menus.Questionaires[menu_type].Answers[key] or {}
    Menus.Questionaires[menu_type].Answers[key] = next(Menus.Questionaires[menu_type].Answers[key]) and Menus.Questionaires[menu_type].Answers[key] or build_answer_menu(data)
    bridge.openmenu('shootingrange:AnswerMenu:'..data.type..':'..key)
    update_current_menu('shootingrange:client:OpenAnswerMenu', data)
  end

  -------------------------------- EVENTS --------------------------------
  AddEventHandler('shootingrange:client:OpenMainMenu', open_main)
  AddEventHandler('shootingrange:client:OpenPracticeMenu', open_practice)
  AddEventHandler('shootingrange:client:OpenLicenseMenu', open_license)
  AddEventHandler('shootingrange:client:OpenScoreboardMenu', open_scoreboard)
  AddEventHandler('shootingrange:client:OpenRangeScores', open_range_scores)
  AddEventHandler('shootingrange:client:OpenWeaponMenu', open_weapons_menu)
  AddEventHandler('shootingrange:client:OpenRangeCustoms', open_range_customs)
  AddEventHandler('shootingrange:client:OpenTimedScores', open_timed_scores)
  AddEventHandler('shootingrange:client:OpenHOFScores', open_HOF_scores)
  AddEventHandler('shootingrange:client:OpenCustomsMenu', open_customs_first)
  AddEventHandler('shootingrange:client:OpenCustomsTime', open_customs_time)
  AddEventHandler('shootingrange:client:OpenCustomsTarget', open_customs_target)
  AddEventHandler('shootingrange:client:OpenCustomsFinal', open_customs_final)
  AddEventHandler('shootingrange:client:OpenAnswerMenu', open_answer_menu)

  RegisterNetEvent('shootingrange:client:ReceiveScores', receive_scores)
  RegisterNetEvent('shootingrange:client:OpenWaiverQuestions', open_waiver_questions)
  RegisterNetEvent('shootingrange:client:OpenLicenseQuestions', open_license_questions)
  ------------------------------------------------------------------------

  return Menus
end