Config = {}

Config.CrateModel = 'prop_mil_crate_02'

-- The full GTA super-yacht is not a single movable prop.
-- It is built from IPL/map pieces at fixed world locations, so we rotate between
-- full yacht locations instead of spawning a shell model at arbitrary coordinates.
Config.YachtLocations = {
    {
        name = 'Dignity Heist Yacht',
        kind = 'ipl',
        anchor = vector4(-2027.946, -1036.695, 6.707587, 160.0),
        ipls = {
            'smboat',
            'smboat_lod',
            'hei_yacht_heist',
            'hei_yacht_heist_lod',
            'hei_yacht_heist_slod',
            'hei_yacht_heist_enginrm',
            'hei_yacht_heist_enginrm_lod',
            'hei_yacht_heist_Lounge',
            'hei_yacht_heist_lounge_lod',
            'hei_yacht_heist_Bridge',
            'hei_yacht_heist_bridge_lod',
            'hei_yacht_heist_Bar',
            'hei_yacht_heist_bar_lod',
            'hei_yacht_heist_Bedrm',
            'hei_yacht_heist_bedrm_lod',
            'hei_yacht_heist_DistantLights',
            'hei_yacht_heist_LODLights'
        },
        crateSpawns = {
            vector4(-2069.7681, -1019.7037, 11.9106, 51.0877),
            vector4(-2072.0693, -1026.9991, 11.9106, 161.5945),
            vector4(-2072.6240, -1028.0502, 11.9074, 69.9577),
            vector4(-2052.9600, -1035.0383, 8.9715, 76.9222),
            vector4(-2050.3188, -1023.1393, 8.9715, 73.5497),
            vector4(-2018.6608, -1039.2612, 2.4457, 79.5683),
            vector4(-2029.7139, -1038.0516, 6.3056, 171.6063)
        }
    },
    {
        name = 'Gunrunning Heist Yacht',
        kind = 'ipl',
        anchor = vector4(-1418.21, 6749.81, 10.98968, 90.0),
        ipls = {
            'gr_heist_yacht2',
            'gr_heist_yacht2_lod',
            'gr_heist_yacht2_slod',
            'gr_heist_yacht2_bar',
            'gr_heist_yacht2_bar_lod',
            'gr_heist_yacht2_bedrm',
            'gr_heist_yacht2_bedrm_lod',
            'gr_heist_yacht2_bridge',
            'gr_heist_yacht2_bridge_lod',
            'gr_heist_yacht2_enginrm',
            'gr_heist_yacht2_enginrm_lod',
            'gr_heist_yacht2_lounge',
            'gr_heist_yacht2_lounge_lod'
        },
        crateSpawns = {
            vector4(-1366.2510, 6735.1216, 6.7337, 248.3067),
            vector4(-1367.7748, 6732.6226, 2.5828, 152.6322),
            vector4(-1423.7886, 6760.8350, 5.8820, 70.9090),
            vector4(-1424.1128, 6756.6533, 5.8841, 72.2218),
            vector4(-1434.0078, 6749.6221, 5.8817, 197.7043),
            vector4(-1449.6394, 6762.7695, 5.8871, 258.2826),
            vector4(-1443.7913, 6758.5801, 8.9711, 258.7640),
            vector4(-1425.8121, 6749.1743, 8.9714, 161.4414)
        }
    }
}

Config.MinCrates = 5
Config.MaxCrates = 7

Config.InitialSpawnDelay = 30000
Config.YachtLifetime = 1800000 -- 30 minutes active
Config.RespawnTime = 1800000 -- 30 minutes downtime before the next location
Config.IplLoadWait = 3000
Config.Debug = true
Config.LeavingSoonWarningTime = 300000 -- 5 minutes before despawn

Config.ShowBlip = true
Config.BlipSprite = 427
Config.BlipColor = 1
Config.BlipScale = 0.85
Config.BlipName = 'Salvage Yacht'

Config.InteractDistance = 2.0
Config.SearchTime = 165000

Config.LootRollsMin = 1
Config.LootRollsMax = 2

Config.IllegalLoot = {
    { item = 'processed_cocaine', min = 1, max = 4, chance = 45 },
    { item = 'cokebaggy', min = 1, max = 5, chance = 40 },
    { item = 'meth_baggy', min = 1, max = 4, chance = 35 },
    { item = 'oxy', min = 1, max = 6, chance = 35 },
    { item = 'heroine_baggy', min = 1, max = 3, chance = 30 },
    { item = 'joint', min = 1, max = 4, chance = 25 },
    { item = 'lockpick', min = 1, max = 2, chance = 30 },
    { item = 'advancedlockpick', min = 1, max = 1, chance = 12 },
    { item = 'rifle_ammo', min = 1, max = 3, chance = 20 },
    { item = 'weapon_assaultrifle', min = 1, max = 1, chance = 8 },
    { item = 'weapon_microsmg', min = 1, max = 1, chance = 10 }
}

Config.YachtSpotted = 'A salvage yacht has been spotted off the coast!'
Config.YachtLeavingSoon = 'The yacht is leaving soon.'
Config.YachtMoved = 'The salvage yacht has moved to a new location.'
Config.LootFound = 'You found loot in the crate!'
Config.CrateBusy = 'This crate has already been looted.'
Config.YachtMissing = 'That yacht is no longer available.'
