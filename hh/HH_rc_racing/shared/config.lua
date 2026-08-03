Config = Config or {}

Config.Debug = false
Config.VehicleModel = 'f10m5rc'
Config.VehiclePlate = 'RCRACE'
Config.FreezeAfterSpawnMs = 3000
Config.CheckpointRadius = 10.0

Config.MinPlayers = 2
Config.MaxPlayers = 8
Config.EntryFee = {
    default = 5000,
    minimum = 0,
    maximum = 25000
}
Config.EntryFeeAccount = 'bank'
Config.RewardAccount = 'cash'
Config.BaseWinnerBonus = 10000

Config.Race = {
    countdownSeconds = 7,
    timeoutSeconds = 900,
    finishGraceSeconds = 60
}

Config.PayoutPercents = {
    [1] = 0.60,
    [2] = 0.28,
    [3] = 0.12
}

Config.Commands = {
    create = 'rccreate',
    join = 'rcjoin',
    leave = 'rcleave',
    list = 'rclist',
    start = 'rcstart',
    cancel = 'rccancel'
}

Config.Tracks = {
    cityloop = {
        label = 'City Loop',
        laps = 2,
        startGrid = vector4(302.28, -1412.38, 29.37, 49.50),
        checkpoints = {
            vector3(418.27, -1288.49, 30.09),
            vector3(386.50, -1051.62, 29.46),
            vector3(197.66, -983.95, 29.42),
            vector3(120.08, -1180.83, 28.95),
            vector3(197.66, -1328.08, 29.42)
        }
    },
    dockyard = {
        label = 'Dockyard Run',
        laps = 2,
        startGrid = vector4(1075.83, -2972.10, 5.90, 269.50),
        checkpoints = {
            vector3(951.79, -2990.74, 5.90),
            vector3(874.43, -2834.65, 5.90),
            vector3(1033.36, -2724.88, 13.76),
            vector3(1201.44, -2856.41, 5.90),
            vector3(1198.74, -3025.96, 5.90)
        }
    }
}
