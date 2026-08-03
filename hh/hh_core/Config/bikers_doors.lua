Config = Config or {}

local bikerDoorDefaults = {
    Enabled = true,
    Debug = false,
    RequiredJob = 'bikers',
    SearchCenter = vector3(161.0, -1300.0, 29.3),
    SearchRadius = 140.0,
    InteractDistance = 2.0,
    SearchRefreshMs = 3000,
    Doors = {
        -- Pawn/Bikers doors (anchored to pawn area to avoid matching other shops that reuse door models)
        { key = 'pawn_main', model = 'k4mb1_door_pawn_main', minGrade = 0, label = 'Pawn Main Door', requiredJob = 'bikers', searchOrigin = vector3(161.0, -1300.0, 29.3), searchRadius = 80.0 },
        { key = 'offdoor_247', model = 'v_ilev_247_offdorr', minGrade = 0, label = 'Pawn Office Door', requiredJob = 'bikers', searchOrigin = vector3(161.0, -1300.0, 29.3), searchRadius = 80.0 },
        { key = 'fib_door3', model = 'v_ilev_fib_door3', minGrade = 2, label = 'Pawn Secure Door', requiredJob = 'bikers', searchOrigin = vector3(161.0, -1300.0, 29.3), searchRadius = 80.0 },
        { key = 'bk_safegate', model = 'v_ilev_bk_safegate', minGrade = 2, label = 'Pawn Safe Gate', requiredJob = 'bikers', searchOrigin = vector3(161.0, -1300.0, 29.3), searchRadius = 80.0 },
        { key = 'cf_officedoor', model = 'v_ilev_cf_officedoor', minGrade = 2, label = 'Pawn Manager Door', requiredJob = 'bikers', searchOrigin = vector3(161.0, -1300.0, 29.3), searchRadius = 80.0 },

        -- Weed shop doors (controlled by weedshop job)
        { key = 'weed_shop_front', model = 'v_ilev_247_offdorr', minGrade = 0, label = 'Weed Shop Front Door', requiredJob = 'weedshop', searchOrigin = vector3(380.2268, -826.7684, 29.3022), searchRadius = 40.0 },
        { key = 'weed_shop_office', model = 'v_ilev_cf_officedoor', minGrade = 2, label = 'Weed Shop Office Door', requiredJob = 'weedshop', searchOrigin = vector3(380.2268, -826.7684, 29.3022), searchRadius = 40.0 },
    }
}

_G.HH_BikerDoorsConfig = bikerDoorDefaults
Config.BikerDoors = Config.BikerDoors or bikerDoorDefaults
