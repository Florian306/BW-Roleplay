local hookId = exports.ox_inventory:registerHook('createItem', function(payload)
    if payload.item.name:match('_seed$') and not payload.metadata.genetics then
        local genData = {
            yield = math.random(40, 90) / 100.0,
            speed = math.random(40, 90) / 100.0,
            immunity = math.random(40, 90) / 100.0,
            thc = math.random(5, 15),
            thirst = 1.0,
            gen = 1
        }
        return {
            genetics = genData,
            Ertrag = ("%d%%"):format(math.floor(genData.yield * 100)),
            Wachstum = ("%d%%"):format(math.floor(genData.speed * 100)),
            Immunitaet = ("%d%%"):format(math.floor(genData.immunity * 100)),
            THC = ("%d%%"):format(genData.thc),
            Durst = ("%d%%"):format(math.floor(genData.thirst * 100)),
            Generation = genData.gen
        }
    end
end, {
    print = true,
    itemFilter = {
        ak47_seed = true,
        skunk_seed = true,
        amnesia_seed = true,
        widow_seed = true,
        ogkush_seed = true,
        purple_seed = true
    }
})
