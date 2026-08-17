-- Your discord webhook urls

Config.ShowWebhookIP = false

_G.webhook = {
    -- Global fallback — used when an app-specific URL is empty
    global = '',

    pictagram = '',   -- posts, comments, likes, follows, stories, live
    tweedle = '',     -- tweets, replies, likes, reposts, follows, profile
    beatzy = '',      -- videos, comments, likes, follows, profile, account delete
    yellowpages = '', -- listing create / delete
    weazel = '',      -- article create / update / delete
}

_G.fivemanage = {
    -- If you want to use camera, voice recorder, and video recorder, you need to set a fivemanage token here.
    -- If you have custom server. You can edit the qs-smartphone/web/build/custom-upload.js file to use your own upload function.
    token = ''
}
