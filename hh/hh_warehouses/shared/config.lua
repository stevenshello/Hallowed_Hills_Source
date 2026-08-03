Config = Config or {}

Config.Debug = false
Config.ResourcePrefix = 'hh_warehouses'
Config.MaxLevel = 10
Config.RoutingBucketOffset = 51000

-- Inventory adapter:
--   qb  = qb-inventory server export OpenInventory
--   ox  = ox_inventory RegisterStash + client open event, optional, not required by this package
Config.Inventory = 'qb'

Config.Target = {
    enabled = true,
    distance = 2.0
}

Config.Keys = {
    interact = 38 -- E
}

Config.Notify = {
    title = 'HH Warehouses'
}

Config.Blip = {
    enabled = true,
    coords = vector3(1184.92, -3108.2, 5.04),
    sprite = 473,
    scale = 0.75,
    color = 27,
    label = 'HH Warehouses'
}

Config.NPC = {
    coords = vector4(1184.92, -3108.2, 5.04, 6.32),
    -- Dock worker model is reliable and fits the warehouse location.
    model = 's_m_m_dockwork_01',
    scenario = 'WORLD_HUMAN_CLIPBOARD_FACILITY',
    -- Docks/MLO floors can report collision under the visible floor.
    -- This script now uses manual Z placement by default instead of ground snapping.
    spawnZOffset = 1.15,
    useGroundSnap = false,
    -- In-game helper commands. Set to false/nil to disable.
    respawnCommand = 'hhwhnpc',
    teleportCommand = 'hhwhnpctp',
    raiseCommand = 'hhwhnpcup',
    lowerCommand = 'hhwhnpcdown'
}

Config.Exit = {
    coords = vector4(1185.92, -3107.15, 5.04, 6.32)
}

Config.ParkIn = {
    enabled = true,
    enterCoords = vector4(1189.4525, -3106.6699, 5.5906, 0.7470),
    radius = 4.0,
    minimumLevel = 4
}

Config.Purchase = {
    price = 25000,
    defaultName = 'HH Warehouse'
}

Config.Discord = {
    enabled = false,
    botName = 'HH Warehouse Logger',
    avatar = '',
    webhooks = {
        purchase = '',
        upgrade = '',
        sell = '',
        stash = '',
        access = ''
    }
}

-- Economy note:
-- upgradePrice is the cost paid while currently on that level to reach the next level.
-- sellPrice is intentionally lower than total investment to avoid money-printing loops.
Config.Levels = {
    [1] = {
        label = 'Starter Storage',
        inside = vector4(1087.5791, -3099.4136, -39.0000, 272.2493),
        management = vector4(1088.3536, -3101.2981, -39.0000, 96.1188),
        parkIn = false,
        upgradePrice = 35000,
        sellPrice = 15000,
        storages = {
            { coords = vector3(1096.32, -3098.52, -39.0), slots = 35, weight = 250000, object = `xm_prop_rsply_crate04a` }
        }
    },
    [2] = {
        label = 'Expanded Storage',
        inside = vector4(1087.5791, -3099.4136, -39.0000, 272.2493),
        management = vector4(1088.3536, -3101.2981, -39.0000, 89.1188),
        parkIn = false,
        upgradePrice = 50000,
        sellPrice = 30000,
        storages = {
            { coords = vector3(1096.32, -3098.52, -39.0), slots = 45, weight = 350000, object = `xm_prop_rsply_crate04a` }
        }
    },
    [3] = {
        label = 'Double Storage',
        inside = vector4(1087.5791, -3099.4136, -39.0000, 272.2493),
        management = vector4(1088.3536, -3101.2981, -39.0000, 89.1188),
        parkIn = false,
        upgradePrice = 75000,
        sellPrice = 50000,
        storages = {
            { coords = vector3(1096.32, -3098.52, -39.0), slots = 45, weight = 400000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1102.56, -3098.4, -39.0), slots = 45, weight = 400000, object = `xm_prop_rsply_crate04a` }
        }
    },
    [4] = {
        label = 'Vehicle Bay',
        inside = vector4(1048.48, -3097.2, -39.0, 273.04),
        management = vector4(1048.9535, -3100.7112, -39.0000, 91.3417),
        parkIn = vector4(1071.2435, -3101.8140, -39.0000, 180.3704),
        upgradePrice = 100000,
        sellPrice = 80000,
        storages = {
            { coords = vector3(1056.76, -3097.36, -39.0), slots = 55, weight = 500000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1056.8, -3107.8, -39.0), slots = 55, weight = 500000, object = `xm_prop_rsply_crate04a` }
        }
    },
    [5] = {
        label = 'Commercial Storage',
        inside = vector4(1048.48, -3097.2, -39.0, 273.04),
        management = vector4(1048.9535, -3100.7112, -39.0000, 91.3417),
        parkIn = vector4(1071.2435, -3101.8140, -39.0000, 180.3704),
        upgradePrice = 140000,
        sellPrice = 115000,
        storages = {
            { coords = vector3(1056.76, -3097.36, -39.0), slots = 55, weight = 600000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1056.8, -3107.8, -39.0), slots = 55, weight = 600000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1065.2, -3108.12, -39.0), slots = 55, weight = 600000, object = `xm_prop_rsply_crate04a` }
        }
    },
    [6] = {
        label = 'Bulk Storage',
        inside = vector4(1048.48, -3097.2, -39.0, 273.04),
        management = vector4(1048.9535, -3100.7112, -39.0000, 91.3417),
        parkIn = vector4(1071.2435, -3101.8140, -39.0000, 180.3704),
        upgradePrice = 190000,
        sellPrice = 155000,
        storages = {
            { coords = vector3(1056.76, -3097.36, -39.0), slots = 65, weight = 700000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1056.8, -3107.8, -39.0), slots = 65, weight = 700000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1065.2, -3108.12, -39.0), slots = 65, weight = 700000, object = `xm_prop_rsply_crate04a` }
        }
    },
    [7] = {
        label = 'Industrial Storage',
        inside = vector4(997.84, -3092.0, -39.0, 266.56),
        management = vector4(994.4815, -3100.0662, -38.9959, 266.1508),
        parkIn = vector4(1024.3523, -3101.5586, -38.9999, 88.2186),
        upgradePrice = 250000,
        sellPrice = 205000,
        storages = {
            { coords = vector3(1006.12, -3093.48, -39.0), slots = 70, weight = 850000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1015.44, -3093.28, -39.0), slots = 70, weight = 850000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1015.92, -3100.92, -39.0), slots = 70, weight = 850000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1005.88, -3101.04, -39.0), slots = 70, weight = 850000, object = `xm_prop_rsply_crate04a` }
        }
    },
    [8] = {
        label = 'Premium Storage',
        inside = vector4(997.84, -3092.0, -39.0, 266.56),
        management = vector4(994.4815, -3100.0662, -38.9959, 266.1508),
        parkIn = vector4(1024.3523, -3101.5586, -38.9999, 88.2186),
        upgradePrice = 325000,
        sellPrice = 270000,
        storages = {
            { coords = vector3(1006.12, -3093.48, -39.0), slots = 75, weight = 1000000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1015.44, -3093.28, -39.0), slots = 75, weight = 1000000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1015.92, -3100.92, -39.0), slots = 75, weight = 1000000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1005.88, -3101.04, -39.0), slots = 75, weight = 1000000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1006.12, -3106.72, -39.0), slots = 75, weight = 1000000, object = `xm_prop_rsply_crate04a` }
        }
    },
    [9] = {
        label = 'Executive Storage',
        inside = vector4(997.84, -3092.0, -39.0, 266.56),
        management = vector4(994.4815, -3100.0662, -38.9959, 266.1508),
        parkIn = vector4(1024.3523, -3101.5586, -38.9999, 88.2186),
        upgradePrice = 425000,
        sellPrice = 350000,
        storages = {
            { coords = vector3(1006.12, -3093.48, -39.0), slots = 85, weight = 1250000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1015.44, -3093.28, -39.0), slots = 85, weight = 1250000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1015.92, -3100.92, -39.0), slots = 85, weight = 1250000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1005.88, -3101.04, -39.0), slots = 85, weight = 1250000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1006.12, -3106.72, -39.0), slots = 85, weight = 1250000, object = `xm_prop_rsply_crate04a` }
        }
    },
    [10] = {
        label = 'Hallowed Vault',
        inside = vector4(997.84, -3092.0, -39.0, 266.56),
        management = vector4(994.64, -3100.0, -39.0, 266.1508),
        parkIn = vector4(1024.3523, -3101.5586, -38.9999, 88.2186),
        upgradePrice = 0,
        sellPrice = 450000,
        storages = {
            { coords = vector3(1006.12, -3093.48, -39.0), slots = 100, weight = 1500000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1015.44, -3093.28, -39.0), slots = 100, weight = 1500000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1015.92, -3100.92, -39.0), slots = 100, weight = 1500000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1005.88, -3101.04, -39.0), slots = 100, weight = 1500000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1006.12, -3106.72, -39.0), slots = 100, weight = 1500000, object = `xm_prop_rsply_crate04a` },
            { coords = vector3(1015.72, -3106.68, -39.0), slots = 100, weight = 1500000, object = `xm_prop_rsply_crate04a` }
        }
    }
}
