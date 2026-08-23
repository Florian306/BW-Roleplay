return {
  ---@type {Waiver: integer[], License: integer[]}
  ['Answers'] = {
    ['Waiver'] = {1, 3, 4, 2},
    ['License'] = {1, 2, 4, 3, 1}
  },
  ---@type {enabled: boolean, image: string, colour: number, webhook: string}
  ['DiscordLogs'] = {
    enabled = true, -- Whether to log to discord
    image = '', -- Set to the image you want to use for the logs
    colour = 65309, -- The colour of the embed | https://www.spycolor.com/
    webhook = '' -- The webhook to send the logs to.
  },
  ---@type {enabled: boolean, cash: boolean, Tests: integer[]}
  ['Fee'] = {
    enabled = true,
    cash = false,
    ['Tests'] = {
      [-1] = 1000,
      2000,
      3000,
      4000,
      5000
    }
  },
  ---@type {message: string, distance: number}
  ['Kick'] = {
    message = 'You have been kicked for leaving the range with a weapon.',
    distance = 2.5
  },
  ---@type {max_per_hit: integer, headshot_multiplier: integer, bodyshot_multiplier: {max: number, min: number}, license_accuracy: number}
  ['Score'] = {
    max_per_hit = 2,
    headshot_multiplier = 2,
    bodyshot_multiplier = {max = 1.25, min = 0.5},
    license_accuracy = 0.85
  },
  ---@type boolean
  ['Licensing'] = true,
  ---@type boolean
  ['Waiver'] = true
}