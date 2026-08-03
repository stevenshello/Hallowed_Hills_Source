--[[
    HH TRAILERS CONFIG
    Resource: hh_trailers
    Version: 3.3.15

    QUICK TUNING NOTES
    ------------------
    Loaded/strapped vehicle placement:
      - Go to Config.Placement.modelOverrides
      - Lower z if the loaded vehicle floats.
      - Raise z if the loaded vehicle sinks into the deck.
      - Change y to move forward/back on the trailer.
      - Change x to move left/right.

    Flat towing placement:
      - Go to Config.FlatTow.positioning
      - towHitchOffset = where the tow bar connects on the towing vehicle.
      - towedTongueOffset = where the tow bar connects on the vehicle being pulled.
      - y = 'autoRear' now uses the REAL rear model bound instead of guessing from vehicle center.
      - If a custom vehicle still lies, use manual y numbers in Config.FlatTow.modelOverrides.

    Offset directions:
      x = left/right
      y = front/back; positive is forward, negative is rearward
      z = up/down

    Auto flat-tow y keywords:
      'autoRear'        = rear bumper area plus configured gap
      'autoRearBumper'  = exact rear model bound, no gap
      'autoFront'       = front bumper/tow point area
      'autoFrontBumper' = exact front model bound, no extra spacing
]]

Config = Config or {}

Config.Version = '3.3.15'
Config.Brand = 'HH Trailers'

--============================================================
-- 1. TARGET / KEYS / GENERAL BEHAVIOR
--============================================================

Config.Target = {
    enabled = true,
    distance = 4.0
}

Config.Keys = {
    load = 'J',          -- load / strap vehicle to trailer or bed
    unload = 'U',        -- unload / unstrap nearest loaded vehicle
    connect = 'G',       -- connect nearest trailer to current vehicle
    disconnect = 'H',    -- disconnect trailer / flat tow
    flatTow = 'K',       -- flat tow nearest vehicle behind current vehicle
    ramps = 'L'          -- fold trailer ramps up/down
}

Config.General = {
    -- false removes the constant floating control text near trailers.
    drawHints = false,

    -- true means load/unload/connect actions only work while basically stopped.
    stoppedOnly = true,
    maxOperateSpeed = 0.75, -- meters/sec, about 1.6 MPH

    -- false lets occupied vehicles be loaded if your server allows that.
    requireEmptyVehicleToLoad = false,

    maxCarrierDistance = 5.0,
    maxLoadVehicleDistance = 8.5,

    -- Network-control retry tuning. Raise this if your server is laggy.
    requestControlTries = 60,
    requestControlWaitMs = 25
}

--============================================================
-- 2. LOADING / STRAPPING RULES
--============================================================

Config.Loading = {
    enabled = true,

    winchDurationMs = 3500,
    unloadDurationMs = 3000,

    -- Lift used while moving a vehicle into position.
    liftZ = 1.05,

    freezeCarrierDuringWinch = true,
    disableCollisionWhileMoving = true,
    attachAfterLoad = true,

    -- true = use the configured x/y/z slot values exactly.
    -- This helps custom trailers that do not raycast cleanly.
    useConfiguredSlotOffsets = true,

    -- Bike side-by-side logic.
    autoChooseBikeSlots = true,
    allowTwoBikesSideBySide = true,
    sideBySideBikesOnly = true,
    sideBySideMaxWidth = 1.10, -- keeps wider quads/ATVs out of bike side slots

    defaultUnloadBackDistance = 6.5
}

-- Classes/models that are small enough for compact truck/trailer slots.
-- Quads/ATVs are allowed here, but NOT in the side-by-side bike-only lists.
Config.SmallVehicleClasses = {
    [8] = true,  -- motorcycles
    [13] = true  -- cycles / bicycles
}

Config.SmallVehicleModels = {
    -- quads / ATVs, center slot only
    'blazer', 'blazer2', 'blazer3', 'blazer4', 'blazer5', 'verus',

    -- motorcycles / bikes
    'manchez', 'manchez2', 'manchez3', 'sanchez', 'sanchez2',
    'bati', 'bati2', 'akuma', 'avarus', 'bagger', 'bf400', 'carbonrs',
    'chimera', 'cliffhanger', 'daemon', 'daemon2', 'defiler', 'diablous',
    'diablous2', 'double', 'enduro', 'esskey', 'faggio', 'faggio2', 'faggio3',
    'fcr', 'fcr2', 'gargoyle', 'hakuchou', 'hakuchou2', 'hexer', 'innovation',
    'lectro', 'nemesis', 'nightblade', 'pcj', 'ratbike', 'ruffian', 'shotaro',
    'sovereign', 'thrust', 'vader', 'vindicator', 'vortex', 'wolfsbane',
    'zombiea', 'zombieb'
}

-- Only these can use LEFT/RIGHT side-by-side slots.
-- Do NOT add quads here unless you want quad side-by-side back.
Config.SideBySideBikeClasses = {
    [8] = true,   -- motorcycles
    [13] = true   -- bicycles
}

Config.SideBySideBikeModels = {
    'manchez', 'manchez2', 'manchez3', 'sanchez', 'sanchez2',
    'bati', 'bati2', 'akuma', 'avarus', 'bagger', 'bf400', 'carbonrs',
    'chimera', 'cliffhanger', 'daemon', 'daemon2', 'defiler', 'diablous',
    'diablous2', 'double', 'enduro', 'esskey', 'faggio', 'faggio2', 'faggio3',
    'fcr', 'fcr2', 'gargoyle', 'hakuchou', 'hakuchou2', 'hexer', 'innovation',
    'lectro', 'nemesis', 'nightblade', 'pcj', 'ratbike', 'ruffian', 'shotaro',
    'sovereign', 'thrust', 'vader', 'vindicator', 'vortex', 'wolfsbane',
    'zombiea', 'zombieb'
}

-- Hard block list for side-by-side slots.
Config.NoSideBySideModels = {
    'blazer', 'blazer2', 'blazer3', 'blazer4', 'blazer5', 'verus'
}

--============================================================
-- 3. TRAILER CONNECT / DISCONNECT
--============================================================

Config.TrailerConnect = {
    enabled = true,

    -- Native GTA hitch check radius.
    radius = 1.35,

    -- Makes stubborn/custom trailers attach behind the tow vehicle if GTA refuses native hitching.
    fallbackEntityAttach = true,

    maxDistance = 7.5,
    gap = 0.35,
    zOffset = 0.05
}

-- Known trailer/towable models.
Config.TrailerHitchModels = {
    'trailers', 'trailers2', 'trailers3', 'trailers4', 'trflat', 'trflat2',
    'tanker', 'tanker2', 'trailerlogs', 'tvtrailer', 'boattrailer',
    'raketrailer', 'docktrailer', 'freighttrailer', 'armytrailer', 'armytrailer2',
    'graintrailer', 'baletrailer', 'proptrailer', 'cablecar'
}

--============================================================
-- 4. FLAT TOWING / TOW BAR PIVOT TUNING
--============================================================

Config.FlatTow = {
    enabled = true,
    label = 'Flat Tow Vehicle',
    maxDistance = 6.5,
    keepTowedEngineOff = true,

    -- physical = pivot tow-bar behavior; fixed = old rigid attach.
    pivotLikeTrailer = true,
    pivotMode = 'physical',

    -- Physical attach tuning.
    breakForce = 250000.0,
    collision = false,

    -- Keeps the towed vehicle acting like it is in neutral/free rolling.
    -- This repeatedly releases brakes/handbrake and lets the tow bar pull the vehicle naturally.
    freeRolling = {
        enabled = true,
        maintenanceIntervalMs = 250,

        -- Keep the engine off, but do NOT lock the drivetrain/brakes.
        engineOff = true,
        handbrakeOff = true,
        brakeLightsOff = true,
        undriveable = false,

        -- Physics helpers for cars that try to glue themselves to the road.
        forceDynamic = true,
        activatePhysics = true,
        gravity = true,
        putOnGroundOnAttach = true,

        -- Optional native helpers. These are only called if your FiveM build exposes them.
        setNeutralGear = true,
        releaseBrakeNative = true,
        releaseClutch = true
    },

    -- Main flat-tow placement tuneables.
    positioning = {
        -- Extra space between tow vehicle rear bumper and towed vehicle front bumper
        -- when using y = 'autoRear'. Raise this if the towed vehicle clips the bumper.
        gap = 0.45,

        -- Extra vertical adjustment for the spawned/attached towed vehicle.
        -- Positive raises the towed vehicle. Negative lowers it.
        zOffset = 0.02,

        -- Fine tune the automatic bumper calculations.
        -- rearInset/frontInset move the hook point inward from the bumper.
        -- rearExtra/frontExtra add spacing outside the bumper.
        autoOffsets = {
            rearInset = 0.00,
            rearExtra = 0.00,
            frontInset = 0.00,
            frontExtra = 0.05
        },

        -- Safety clamp used by tow-truck overrides so a bad tune cannot place
        -- the pulled vehicle inside the towing vehicle body again.
        -- minBehindRear = closest allowed hitch point behind the tow vehicle rear bound.
        -- maxBehindRear = farthest allowed hitch point behind the tow vehicle rear bound.
        towHitchSafety = {
            enabled = true,
            minBehindRear = 0.12,
            maxBehindRear = 0.60
        },

        -- Where the tow bar hooks onto the TOWING vehicle.
        -- y = 'autoRear' means REAL rear model bound minus gap/rearExtra.
        -- If autoRear is still wrong for a custom model, change y to a number.
        towHitchOffset = {
            x = 0.0,
            y = 'autoRear',
            z = 0.35
        },

        -- Where the tow bar hooks onto the TOWED vehicle. This is generic and applies to ANY vehicle being pulled.
        -- y = 'autoFront' means REAL front model bound plus frontExtra.
        -- If autoFront is wrong for a custom model, change y to a number.
        -- yAdjust/zAdjust let you nudge every pulled vehicle while still keeping automatic model bounds.
        towedTongueOffset = {
            x = 0.0,
            y = 'autoFront',
            z = 0.36,
            yAdjust = 0.08
        }
    },

    -- Per-model tow-bar placement overrides.
    -- Add custom vehicles here when the flat tow bar is too high/low or too close/far.
    -- You can tune the towing vehicle, the towed vehicle, or both.
    modelOverrides = {
        -- TOW TRUCK WHEEL-LIFT PRESET
        -- Use this when the towtruck/towtruck2 is the vehicle doing the pulling.
        -- yAdjust moves the hitch farther behind the truck without losing the automatic rear-bound calculation.
        -- z is raised slightly to meet the wheel-lift / hook area cleaner than the generic bumper preset.
        {
            models = { 'towtruck', 'towtruck2' },

            -- Reverted base: v3.3.6 physical tow behavior, NO hook-bone override.
            -- Lift stays the same as the good-lift build.
            -- v3.3.16 tightens the screenshot gap again while keeping the good lift height.
            -- It still avoids the broken hook-bone path and does not spawn a fake hook.
            -- yAdjust: positive = closer to tow truck, negative = farther back.
            towHitchOffset = {
                x = 0.0,
                y = 'autoRearBumper',
                z = 1.02,
                yAdjust = 1.48,
                clampToRearBounds = false
            }
        },

        -- Example: lower the tow point on a low sports car being pulled.
        -- {
        --     models = { 'sultan' },
        --     towedTongueOffset = { x = 0.0, y = 'autoFront', z = 0.24 }
        -- },

        -- Example: raise the rear hitch point on pickups doing the towing.
        -- {
        --     models = { 'sadler', 'bison', 'sandking', 'sandking2' },
        --     towHitchOffset = { x = 0.0, y = 'autoRear', z = 0.50 }
        -- },

        -- Example: completely manual offsets when autoRear/autoFront is wrong.
        -- Use /hhflatdebug while beside the vehicle to see its minY/maxY bounds.
        -- {
        --     models = { 'yourcustomcar' },
        --     towHitchOffset = { x = 0.0, y = -2.85, z = 0.42 },
        --     towedTongueOffset = { x = 0.0, y = 2.35, z = 0.30 }
        -- }
    }
}

-- Backward-compatible fields used by the current client code.
Config.FlatTow.gap = Config.FlatTow.positioning.gap
Config.FlatTow.zOffset = Config.FlatTow.positioning.zOffset
Config.FlatTow.towHitchOffset = Config.FlatTow.positioning.towHitchOffset
Config.FlatTow.towedTongueOffset = Config.FlatTow.positioning.towedTongueOffset

--============================================================
-- 5. CARRIER MODEL GROUPS
--============================================================

-- These can hold strapped/loaded vehicles.
Config.TrailerCarrierModels = {
    'flatbed', 'slamtruck', 'towtruck', 'towtruck2',
    'trflat', 'trflat2', 'trailers', 'trailers2', 'trailers3', 'trailers4',
    'boattrailer', 'raketrailer', 'tvtrailer', 'docktrailer', 'freighttrailer',
    'armytrailer', 'armytrailer2', 'trailerlogs'
}

-- Pickup/truck beds are mainly for bikes/quads. Cars are blocked by default.
Config.TruckBedModels = {
    'bison', 'bison2', 'bison3', 'bobcatxl', 'bodhi2', 'sadler', 'sadler2',
    'sandking', 'sandking2', 'rebel', 'rebel2', 'ratloader', 'ratloader2',
    'slamvan', 'slamvan2', 'slamvan3', 'yosemite', 'yosemite2', 'yosemite3',
    'contender', 'everon', 'caracara2', 'guardian', 'riata', 'winky',
    'kamacho', 'outlaw', 'hellion'
}

Config.AllowGenericLargeCarriers = true
Config.GenericLargeCarrierMinimum = {
    length = 5.2,
    width = 1.75
}

--============================================================
-- 6. DEFAULT CARRIER PROFILES / SLOT POSITIONS
--============================================================

-- Slot offsets are local to the carrier vehicle:
-- x = left/right, y = front/back, z = height, heading = loaded vehicle heading offset.
-- accepts = 'any' for cars/bikes/quads, 'small' for bikes/quads only.
-- sideBySideOnly = true means this slot only accepts true bikes/bicycles, not quads.
Config.CarrierProfiles = {
    trailer = {
        label = 'Trailer / Flatbed',
        allowCars = true,
        allowSmall = true,
        rampBackDistance = 6.5,
        slots = {
            car_center = {
                label = 'Center Strap',
                x = 0.0, y = 0.0, z = 0.82, heading = 0.0,
                accepts = 'any'
            },
            bike_left = {
                label = 'Left Bike Strap',
                x = -0.55, y = -0.05, z = 0.86, heading = 0.0,
                accepts = 'small', sideBySideOnly = true
            },
            bike_right = {
                label = 'Right Bike Strap',
                x = 0.55, y = -0.05, z = 0.86, heading = 0.0,
                accepts = 'small', sideBySideOnly = true
            },
            bike_center = {
                label = 'Center Bike / Quad Strap',
                x = 0.0, y = -0.05, z = 0.86, heading = 0.0,
                accepts = 'small'
            }
        }
    },

    truck_bed = {
        label = 'Truck Bed',
        allowCars = false,
        allowSmall = true,
        rampBackDistance = 4.2,
        slots = {
            bike_left = {
                label = 'Left Bike Bed Strap',
                x = -0.43, y = -1.10, z = 0.70, heading = 0.0,
                accepts = 'small', sideBySideOnly = true
            },
            bike_right = {
                label = 'Right Bike Bed Strap',
                x = 0.43, y = -1.10, z = 0.70, heading = 0.0,
                accepts = 'small', sideBySideOnly = true
            },
            bike_center = {
                label = 'Center Bike / Quad Bed Strap',
                x = 0.0, y = -1.05, z = 0.70, heading = 0.0,
                accepts = 'small'
            }
        }
    },

    generic_large = {
        label = 'Large Vehicle Bed',
        allowCars = true,
        allowSmall = true,
        rampBackDistance = 6.0,
        slots = {
            car_center = {
                label = 'Center Strap',
                x = 0.0, y = -0.15, z = 0.95, heading = 0.0,
                accepts = 'any'
            },
            bike_left = {
                label = 'Left Bike Strap',
                x = -0.55, y = -0.15, z = 0.98, heading = 0.0,
                accepts = 'small', sideBySideOnly = true
            },
            bike_right = {
                label = 'Right Bike Strap',
                x = 0.55, y = -0.15, z = 0.98, heading = 0.0,
                accepts = 'small', sideBySideOnly = true
            },
            bike_center = {
                label = 'Center Bike / Quad Strap',
                x = 0.0, y = -0.15, z = 0.98, heading = 0.0,
                accepts = 'small'
            }
        }
    }
}

--============================================================
-- 7. PER-MODEL LOADED / STRAPPED VEHICLE POSITION TUNING
--============================================================

Config.Placement = {
    enabled = true,

    -- Add custom trailer/truck models here when the loaded vehicle sits wrong.
    -- Change z first for height. Then y for forward/back. Then x for left/right.
    modelOverrides = {
        {
            models = { 'trflat', 'trflat2' },
            inherit = 'trailer',
            label = 'Flat Trailer',
            rampBackDistance = 6.8,
            slots = {
                car_center = { label = 'Center Strap', x = 0.0, y = -0.15, z = 0.72, heading = 0.0, accepts = 'any' },
                bike_left = { label = 'Left Bike Strap', x = -0.55, y = -0.20, z = 0.76, heading = 0.0, accepts = 'small', sideBySideOnly = true },
                bike_right = { label = 'Right Bike Strap', x = 0.55, y = -0.20, z = 0.76, heading = 0.0, accepts = 'small', sideBySideOnly = true },
                bike_center = { label = 'Center Bike / Quad Strap', x = 0.0, y = -0.20, z = 0.76, heading = 0.0, accepts = 'small' }
            }
        },
        {
            models = { 'trailers', 'trailers2', 'trailers3', 'trailers4' },
            inherit = 'trailer',
            label = 'Utility Trailer',
            rampBackDistance = 7.0,
            slots = {
                car_center = { label = 'Center Strap', x = 0.0, y = -0.05, z = 0.82, heading = 0.0, accepts = 'any' },
                bike_left = { label = 'Left Bike Strap', x = -0.55, y = -0.10, z = 0.86, heading = 0.0, accepts = 'small', sideBySideOnly = true },
                bike_right = { label = 'Right Bike Strap', x = 0.55, y = -0.10, z = 0.86, heading = 0.0, accepts = 'small', sideBySideOnly = true },
                bike_center = { label = 'Center Bike / Quad Strap', x = 0.0, y = -0.10, z = 0.86, heading = 0.0, accepts = 'small' }
            }
        },
        -- KNOWN GOOD: saved exactly for the stock flatbed truck model.
        -- Do not change this block unless the flatbed itself starts sitting wrong.
        {
            models = { 'flatbed' },
            inherit = 'generic_large',
            label = 'Flatbed Truck - Saved Good Position',
            rampBackDistance = 6.2,
            slots = {
                car_center = { label = 'Center Strap', x = 0.0, y = -1.25, z = 1.05, heading = 0.0, accepts = 'any' },
                bike_left = { label = 'Left Bike Strap', x = -0.55, y = -1.25, z = 1.08, heading = 0.0, accepts = 'small', sideBySideOnly = true },
                bike_right = { label = 'Right Bike Strap', x = 0.55, y = -1.25, z = 1.08, heading = 0.0, accepts = 'small', sideBySideOnly = true },
                bike_center = { label = 'Center Bike / Quad Strap', x = 0.0, y = -1.25, z = 1.08, heading = 0.0, accepts = 'small' }
            }
        },

        -- Separate starting tune for the Slamtruck.
        -- This one should NOT reuse flatbed's -1.25 / 1.05 because the deck origin/height differs.
        {
            models = { 'slamtruck' },
            inherit = 'generic_large',
            label = 'Slamtruck - WIP Position',
            rampBackDistance = 5.7,
            slots = {
                car_center = { label = 'Center Strap', x = 0.0, y = -0.55, z = 0.78, heading = 0.0, accepts = 'any' },
                bike_left = { label = 'Left Bike Strap', x = -0.48, y = -0.60, z = 0.82, heading = 0.0, accepts = 'small', sideBySideOnly = true },
                bike_right = { label = 'Right Bike Strap', x = 0.48, y = -0.60, z = 0.82, heading = 0.0, accepts = 'small', sideBySideOnly = true },
                bike_center = { label = 'Center Bike / Quad Strap', x = 0.0, y = -0.60, z = 0.82, heading = 0.0, accepts = 'small' }
            }
        },

        -- Tow trucks are their own WIP profile because the hook/boom deck is not the same as the flatbed deck.
        {
            models = { 'towtruck', 'towtruck2' },
            inherit = 'generic_large',
            label = 'Tow Truck - WIP Position',
            rampBackDistance = 4.8,
            slots = {
                car_center = { label = 'Center Strap', x = 0.0, y = -1.05, z = 0.72, heading = 0.0, accepts = 'any' },
                bike_left = { label = 'Left Bike Strap', x = -0.45, y = -1.05, z = 0.76, heading = 0.0, accepts = 'small', sideBySideOnly = true },
                bike_right = { label = 'Right Bike Strap', x = 0.45, y = -1.05, z = 0.76, heading = 0.0, accepts = 'small', sideBySideOnly = true },
                bike_center = { label = 'Center Bike / Quad Strap', x = 0.0, y = -1.05, z = 0.76, heading = 0.0, accepts = 'small' }
            }
        }
    },

    -- Compatibility alias for older code/readme wording.
    flatTowOverrides = Config.FlatTow.modelOverrides
}

--============================================================
-- 8. FOLDING RAMP TUNING
--============================================================

Config.Ramps = {
    enabled = true,
    keyEnabled = true,

    autoOpenForLoad = true,
    autoCloseAfterLoad = true,
    actionDelayMs = 650,
    onlyWhenStopped = true,

    -- Many trailers use door 5 or 4 as the ramp/trunk.
    defaultDoors = { 5, 4 },

    -- Some custom trailers use extras instead of doors.
    -- Example entry: { id = 1, enabledWhenOpen = true }
    defaultExtras = {},

    modelOverrides = {
        {
            models = { 'trflat', 'trflat2' },
            doors = { 5, 4 },
            extras = {}
        },
        {
            models = { 'trailers', 'trailers2', 'trailers3', 'trailers4' },
            doors = { 5, 4 },
            extras = {}
        },
        {
            models = { 'flatbed', 'slamtruck', 'towtruck', 'towtruck2' },
            doors = { 5, 4 },
            extras = {}
        }
    }
}
