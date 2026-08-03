Config = {}

Config.HealthPenalties = {
    gunshot = 0.5,
    melee   = 0.6,
    burn    = 0.8
}

Config.ReviveReward = 250 -- reward for EMS per revive
Config.DefibSuccessChanceNonEMS = 100 -- percent
Config.DefibSuccessChanceEMS = 100

Config.Anim = {
    dead_dict = "amb@world_human_bum_slumped@male@back@base",
    dead_anim = "base",
    veh_dead_dict = "veh@std@ds@base",
    veh_dead_anim = "sit_slumped" -- placeholder
}

-- Stretcher model/object (prop)
Config.StretcherModel = "prop_ld_binbag_01" -- placeholder prop for stretcher
Config.StretcherNetName = "qbems_stretcher"

-- Added for job functionality
Config.UseTarget = true -- Uses qb-target for interactions
Config.Helicopter = 'dlswift'
Config.VehiclePlate = "EMS "
Config.HelicopterPlate = "EMSHEL "

Config.DeathTimer = {
    incapacitatedTime = 300, -- 5 minutes in ms
    flatpackedTime = 300, -- 5 minutes in ms
}

Config.AuthorizedVehicles = {
    [1] = {
        ['fordambo'] = 'Ford Ambulance',
        ['fdnyambo'] = 'FDNY Ambulance',
        ['emsnspeedo'] = 'EMS Speedo',
        ['amrvan'] = 'AMR Van',
        ['dlbuffalo'] = 'DL Buffalo',
    },
    [3] = {
        ['dlgranger'] = 'DL Granger',
        ['ambo1'] = 'Ambulance 1',
        ['tcfiretruck'] = 'TC Firetruck',
    }
}

Config.VehicleSettings = {
    ['fordambo'] = {
        ['extras'] = {
            ['1'] = false,
            ['2'] = true,
            ['3'] = true,
            ['4'] = true,
            ['5'] = true,
            ['6'] = true,
            ['7'] = true,
            ['8'] = true,
            ['9'] = true,
            ['10'] = true,
            ['11'] = true,
            ['12'] = true,
        }
    },
    ['fdnyambo'] = {
        ['extras'] = {
            ['1'] = false,
            ['2'] = true,
            ['3'] = true,
            ['4'] = true,
            ['5'] = true,
            ['6'] = true,
            ['7'] = true,
            ['8'] = true,
            ['9'] = true,
            ['10'] = true,
            ['11'] = true,
            ['12'] = true,
        }
    },
    ['emsnspeedo'] = {
        ['extras'] = {
            ['1'] = false,
            ['2'] = true,
            ['3'] = true,
            ['4'] = true,
            ['5'] = true,
            ['6'] = true,
            ['7'] = true,
            ['8'] = true,
            ['9'] = true,
            ['10'] = true,
            ['11'] = true,
            ['12'] = true,
        }
    },
    ['amrvan'] = {
        ['extras'] = {
            ['1'] = false,
            ['2'] = true,
            ['3'] = true,
            ['4'] = true,
            ['5'] = true,
            ['6'] = true,
            ['7'] = true,
            ['8'] = true,
            ['9'] = true,
            ['10'] = true,
            ['11'] = true,
            ['12'] = true,
        }
    },
    ['dlbuffalo'] = {
        ['extras'] = {
            ['1'] = false,
            ['2'] = true,
            ['3'] = true,
            ['4'] = true,
            ['5'] = true,
            ['6'] = true,
            ['7'] = true,
            ['8'] = true,
            ['9'] = true,
            ['10'] = true,
            ['11'] = true,
            ['12'] = true,
        }
    },
    ['dlgranger'] = {
        ['extras'] = {
            ['1'] = false,
            ['2'] = true,
            ['3'] = true,
            ['4'] = true,
            ['5'] = true,
            ['6'] = true,
            ['7'] = true,
            ['8'] = true,
            ['9'] = true,
            ['10'] = true,
            ['11'] = true,
            ['12'] = true,
        }
    },
    ['ambo1'] = {
        ['extras'] = {
            ['1'] = false,
            ['2'] = true,
            ['3'] = true,
            ['4'] = true,
            ['5'] = true,
            ['6'] = true,
            ['7'] = true,
            ['8'] = true,
            ['9'] = true,
            ['10'] = true,
            ['11'] = true,
            ['12'] = true,
        }
    },
    ['tcfiretruck'] = {
        ['extras'] = {
            ['1'] = false,
            ['2'] = true,
            ['3'] = true,
            ['4'] = true,
            ['5'] = true,
            ['6'] = true,
            ['7'] = true,
            ['8'] = true,
            ['9'] = true,
            ['10'] = true,
            ['11'] = true,
            ['12'] = true,
        }
    },
    ['dlswift'] = {
        ['extras'] = {
            ['1'] = false,
            ['2'] = true,
            ['3'] = true,
            ['4'] = true,
            ['5'] = true,
            ['6'] = true,
            ['7'] = true,
            ['8'] = true,
            ['9'] = true,
            ['10'] = true,
            ['11'] = true,
            ['12'] = true,
        }
    },
    ['motoheli316'] = {
        ['extras'] = {
            ['1'] = false,
            ['2'] = true,
            ['3'] = true,
            ['4'] = true,
            ['5'] = true,
            ['6'] = true,
            ['7'] = true,
            ['8'] = true,
            ['9'] = true,
            ['10'] = true,
            ['11'] = true,
            ['12'] = true,
        }
    }
}

Config.Locations = {
    ['duty'] = { vector3(311.18, -599.25, 43.29) },
    ['vehicle'] = { vector4(291.1339, -573.7299, 42.3853, 316.9176) },
    ['helicopter'] = { vector4(351.5613, -587.4991, 74.5560, 160.5000) }, -- EMS helicopter garage
}
