Config = {}

Config.Debug = false

Config.BrickToWax = {
    enabled = true,
    command = "makewax",
    waxItem = "hh_wax",
    yieldMin = 2,
    yieldMax = 4,
    sources = {
        { item = "weed_brick", remove = 1 },
        { prefix = "weed_brick_", remove = 1 }
    }
}

Config.Smokeables = {
    hh_joint_small = {
        label = "Small Joint",
        style = "joint",
        thc = 28,
        durationMs = 28000,
        stressRelief = 8
    },
    hh_joint_medium = {
        label = "Medium Joint",
        style = "joint",
        thc = 46,
        durationMs = 36000,
        stressRelief = 12
    },
    hh_joint_large = {
        label = "Large Joint",
        style = "joint",
        thc = 68,
        durationMs = 50000,
        stressRelief = 18
    },
    hh_cigar_small = {
        label = "Small Cigar",
        style = "cigar",
        thc = 24,
        durationMs = 30000,
        stressRelief = 7
    },
    hh_cigar_medium = {
        label = "Medium Cigar",
        style = "cigar",
        thc = 40,
        durationMs = 42000,
        stressRelief = 11
    },
    hh_cigar_large = {
        label = "Large Cigar",
        style = "cigar",
        thc = 62,
        durationMs = 56000,
        stressRelief = 16
    }
}

Config.Devices = {
    hh_bong = {
        label = "Bong",
        style = "bong",
        thcMultiplier = 1.20,
        durationMs = 52000,
        sourceItems = {
            { item = "hh_wax", amount = 1, thc = 82, label = "Wax Bowl" },
            { item = "marijuana", amount = 1, thc = 48, label = "Ground Weed" },
            { item = "weed_og", amount = 1, thc = 56, label = "OG Pack" },
            { item = "weed_hybrid", amount = 1, thc = 52, label = "Hybrid Pack" }
        }
    },
    hh_dab_rig = {
        label = "Dab Rig",
        style = "bong", -- Explicitly uses bong-style smoking anim
        thcMultiplier = 1.35,
        durationMs = 62000,
        sourceItems = {
            { item = "hh_wax", amount = 1, thc = 92, label = "Wax Dab" }
        }
    },
    hh_pipe = {
        label = "Pipe",
        style = "pipe",
        thcMultiplier = 1.10,
        durationMs = 42000,
        sourceItems = {
            { item = "hh_wax", amount = 1, thc = 76, label = "Wax Pack" },
            { item = "marijuana", amount = 1, thc = 42, label = "Ground Weed" }
        }
    }
}

Config.Animations = {
    joint = {
        propModel = "p_cs_joint_02",
        bone = 28422,
        offset = { x = -0.01, y = 0.0, z = 0.01 },
        rotation = { x = 0.0, y = 0.0, z = 0.0 },
        durationMs = 3800,
        candidates = {
            { dict = "amb@world_human_aa_smoke@male@idle_a", anim = "idle_b", flag = 49 },
            { dict = "amb@world_human_aa_smoke@male@idle_a", anim = "idle_c", flag = 49 }
        }
    },
    cigar = {
        propModel = "prop_cigar_02",
        bone = 28422,
        offset = { x = -0.02, y = 0.0, z = 0.01 },
        rotation = { x = 0.0, y = 0.0, z = 0.0 },
        durationMs = 4200,
        candidates = {
            { dict = "amb@world_human_aa_smoke@male@idle_a", anim = "idle_b", flag = 49 },
            { dict = "amb@world_human_aa_smoke@male@idle_a", anim = "idle_c", flag = 49 }
        }
    },
    bong = {
        propModel = "hei_heist_sh_bong_01",
        bone = 18905,
        offset = { x = 0.14, y = 0.04, z = 0.02 },
        rotation = { x = -100.0, y = 0.0, z = 8.0 },
        durationMs = 5200,
        candidates = {
            { dict = "anim@safehouse@bong", anim = "bong_stage1", flag = 49 },
            { dict = "anim@safehouse@bong", anim = "bong_stage2", flag = 49 },
            { dict = "amb@world_human_aa_smoke@male@idle_a", anim = "idle_c", flag = 49 }
        }
    },
    pipe = {
        propModel = "prop_cs_ciggy_01",
        bone = 28422,
        offset = { x = -0.005, y = 0.0, z = 0.0 },
        rotation = { x = 0.0, y = 0.0, z = 0.0 },
        durationMs = 3600,
        candidates = {
            { dict = "amb@world_human_aa_smoke@male@idle_a", anim = "idle_b", flag = 49 },
            { dict = "amb@world_human_aa_smoke@male@idle_a", anim = "idle_c", flag = 49 }
        }
    }
}

Config.Effects = {
    visualMinThc = 30,
    sprintMinThc = 55,
    armorMinThc = 75,
    armorBonus = 5,
    timecycle = "spectator5",
    postFx = "DrugsDrivingIn",
    minStrength = 0.08,
    maxStrength = 0.65,
    minShake = 0.1,
    maxShake = 0.8,
    minSprintBoost = 1.03,
    maxSprintBoost = 1.16
}
