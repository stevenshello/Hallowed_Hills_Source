Config = {}

-- Turn this on while testing. Server/client will print exactly why a catch did or did not reward.
Config.Debug = false

-- auto = use ox_inventory if started, otherwise QBCore inventory functions.
-- qb = force QBCore player.Functions inventory
-- ox = force ox_inventory exports
Config.Inventory = 'auto'

Config.Trader = {
    pedModel = 'a_m_m_salton_01',
    coords = vector4(-1320.354, -1321.592, 4.761, 112.0),
    targetDistance = 2.5,
    blip = {
        enabled = true,
        sprite = 68,
        color = 3,
        scale = 0.75,
        shortRange = true,
        name = 'Fish Trader'
    }
}

Config.Fishing = {
    castDurationMin = 4500,
    castDurationMax = 8500,

    -- This was 18. That made fishing feel broken because nearly 1/5 casts ended before reward.
    lineBreakChance = 5,

    -- Server-side catch roll after the cast. Set to 100 while testing if wanted.
    catchSuccessChance = 90,

    -- Prevent event spam/exploit. Must be less than castDurationMin.
    minCastSeconds = 3,

    -- ox progress circle is still used. Skillcheck is optional because it was the main reason players caught nothing.
    minigame = {
        enabled = false,
        useOxSkillCheck = true,
        difficulty = { 'easy' },
        keys = { 'e' },
        fallbackSuccessChance = 90
    }
}

Config.BuyMenu = {
    {
        id = 1,
        name = 'fishing_rod',
        label = 'Fishing Rod',
        price = 1200,
        buyMax = 1,
        image = '/web/buy/FISHING_ROD.png'
    },
    {
        id = 2,
        name = 'fishing_bait',
        label = 'Fishing Bait',
        price = 10,
        buyMax = 10,
        image = '/web/buy/FISHING_BAIT.png'
    },
    {
        id = 3,
        name = 'fishing_rope',
        label = 'Fishing Rope',
        price = 150,
        buyMax = 10,
        image = '/web/buy/FISHING_ROPE.png'
    },
    {
        id = 4,
        name = 'fishing_hook',
        label = 'Fishing Hook',
        price = 50,
        buyMax = 10,
        image = '/web/buy/FISHING_HOOK.png'
    },
}

Config.SellMenu = {
    {
        id = 1,
        name = 'snapper_fish',
        label = 'Snapper',
        price = 1200,
        sellMax = 1,
        catchChance = 8,
        image = '/web/sell/snapper_fish.png'
    },
    {
        id = 2,
        name = 'catfish_fish',
        label = 'Catfish',
        price = 80,
        sellMax = 10,
        catchChance = 40,
        image = '/web/sell/catfish_fish.png'
    },
    {
        id = 3,
        name = 'trout_fish',
        label = 'Trout',
        price = 175,
        sellMax = 10,
        catchChance = 32,
        image = '/web/sell/trout_fish.png'
    },
    {
        id = 4,
        name = 'tuna_fish',
        label = 'Tuna',
        price = 300,
        sellMax = 10,
        catchChance = 20,
        image = '/web/sell/tuna_fish.png'
    },
}

Config.CatchSettings = {
    minCatch = 1,
    maxCatch = 1
}
