Config = {
    UseTarget = GetConvar('UseTarget', 'false') == 'true',

    MaxWeight = 20000,
    MaxSlots = 40,

    StashSize = {
        maxweight = 2000000,
        slots = 100
    },

    DropSize = {
        maxweight = 1000000,
        slots = 50
    },

    Keybinds = {
        Open = 'TAB',
        Hotbar = 'Z',
    },

    BackpackSystem = {
        Enabled = true,
        Tiers = {
            -- Values here are bonus carry weight added on top of base MaxWeight.
            { item = 'duffle1', maxweight = 100000 }, -- 20kg base + 100kg bag = 120kg total
            { item = 'duffle2', maxweight = 105000 },
            { item = 'duffle3', maxweight = 115000 },
            { item = 'duffle4', maxweight = 120000 },
            { item = 'duffle5', maxweight = 125000 },
            { item = 'duffle6', maxweight = 135000 }
        },
        LockToggleItem = 'backpack_lock_fob',
        ProtectOnlyWhenDead = true
    },

    CleanupDropTime = 15,    -- in minutes
    CleanupDropInterval = 1, -- in minutes

    ItemDropObject = `bkr_prop_duffel_bag_01a`,
    ItemDropObjectBone = 28422,
    ItemDropObjectOffset = {
        vector3(0.260000, 0.040000, 0.000000),
        vector3(90.000000, 0.000000, -78.989998),
    },

    VendingObjects = {
        'prop_vend_soda_01',
        'prop_vend_soda_02',
        'prop_vend_water_01',
        'prop_vend_coffe_01',
    },

    VendingItems = {
        { name = 'kurkakola',    price = 4, amount = 50 },
        { name = 'water_bottle', price = 4, amount = 50 },
    },
}
