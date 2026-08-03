Config = {}

Config.InstallItem = 'portable_lightbar'
Config.InstallDurationMs = 8000

Config.Light = {
    Range = 12.0,
    Intensity = 8.0,
    HeightOffset = 0.25,
    ForwardOffsetFactor = 0.55,
    LateralOffsetFactor = 0.45,
    PropLateralOffset = 0.34,
    PropVerticalOffset = 0.04,
    SwapMs = 180,
    LensGlow = {
        Enabled = true,
        Size = 0.065,
        Brightness = 180,
        Alpha = 220
    }
}

Config.Prop = {
    ModelCandidates = {
        'longLightbar',
        'longLightbarRed',
        'lightbarTwoSticks'
    },
    SpawnAsVehicle = true,
    AttachBone = 'boot',
    Attach = {
        x = 0.0,
        y = -0.18,
        z = 0.28,
        pitch = 0.0,
        roll = 0.0,
        yaw = 0.0
    }
}

Config.Commands = {
    ToggleLightbar = 'lightbar',
    ToggleSiren = 'lightsiren'
}

Config.Keys = {
    ToggleLightbar = 'L',
    ToggleSiren = 'K'
}

Config.Siren = {
    FallbackPulseMs = 1250
}

Config.Traffic = {
    Enabled = true,        -- NPC traffic reacts to active lightbar siren
    Radius = 65.0,         -- Reaction distance around emergency vehicle
    ReactTickMs = 900,     -- How often reaction logic applies
    HoldMs = 1800,         -- Keep NPC in yield state this long before release
    SlowFactor = 0.55,     -- Speed multiplier applied while yielding
    PullRightOffset = 6.0, -- Meters to nudge NPC right
    PullAheadOffset = 18.0, -- Meters to nudge NPC forward while yielding
    ResumeDistance = 45.0   -- NPC resumes only when siren vehicle is farther than this distance
}
