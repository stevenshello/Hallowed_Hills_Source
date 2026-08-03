Config = {}

Config.Jobs = {
    police = true,
    ems = true,
    ambulance = true,
}

Config.JobAliases = {
    police = { 'leo', 'lspd', 'bcso', 'sast', 'sheriff', 'statepolice', 'highwaypatrol', 'law', 'law_enforcement', 'lawenforcement' },
    ems = { 'ambulance', 'medical', 'medic', 'paramedic' },
    ambulance = { 'ems', 'medical', 'medic', 'paramedic' },
}

Config.PoliceOnly = {
    shield = true,
    entry_tools = true,
    checkpoints = true,
}

Config.Items = {
    tourniquet = 'tourniquet',
    breaching_kit = 'breaching_kit',
    cone = 'traffic_cone',
    barricade = 'road_barrier',
    caution_tape = 'caution_tape',
    riot_shield = 'riot_shield',
}

Config.Tourniquet = {
    useTimeMs = 6500,
    bleedStopTimeSec = 300,
    targetDistance = 2.0,
}

Config.Checkpoint = {
    maxPlaced = 15,
    props = {
        cone = `prop_roadcone02a`,
        barrier = `prop_barrier_work05`,
        caution = `prop_barrier_work06a`,
    }
}

Config.Dispatch = {
    enabled = true,
    minIntervalSec = 1800,
    maxIntervalSec = 2700,
    assignmentTimeoutSec = 2700,
    resolveTimeMs = 8500,
    requireOnDuty = true,
    allowManualPatrolCommand = false,
}

Config.Patrol = {
    enabled = true,
    intervalSec = 1800, -- 30 minutes
    assignmentTimeoutSec = 2700,
}

Config.DispatchCalls = {
    police = {
        {
            title = 'Assault in Progress',
            description = 'Reports of a violent altercation. Respond and secure scene.',
            location = vec3(215.76, -917.34, 30.69),
            reward = 420,
        },
        {
            title = 'Disturbance Call',
            description = 'Multiple 911 complaints. De-escalate and clear area.',
            location = vec3(-157.81, -1684.42, 33.32),
            reward = 360,
        },
        {
            title = 'Shots Fired Report',
            description = 'Possible shots fired. Respond with caution.',
            location = vec3(824.44, -1037.62, 26.17),
            reward = 500,
        },
    },
    ems = {
        {
            title = 'Medical Distress Call',
            description = 'Citizen reports severe chest pain. Provide treatment.',
            location = vec3(255.45, -375.32, 44.14),
            reward = 390,
        },
        {
            title = 'Injury at Residence',
            description = 'Possible wounded person at a residence. Evaluate and stabilize.',
            location = vec3(-704.11, -923.06, 19.01),
            reward = 410,
        },
        {
            title = 'Unresponsive Civilian',
            description = 'Caller reports unresponsive person on sidewalk.',
            location = vec3(184.92, -1010.31, 29.33),
            reward = 450,
        },
    }
}

Config.PatrolMissions = {
    police = {
        {
            name = 'Downtown Sweep',
            reward = 250,
            points = {
                vec3(427.29, -979.49, 30.71),
                vec3(380.79, -773.83, 29.29),
                vec3(259.81, -620.64, 42.28),
            }
        },
        {
            name = 'Vespucci Beach Patrol',
            reward = 300,
            points = {
                vec3(-1163.75, -1567.47, 4.39),
                vec3(-1268.13, -1164.90, 6.90),
                vec3(-1351.46, -1038.92, 8.43),
            }
        }
    },
    ems = {
        {
            name = 'Hospital Outreach Route',
            reward = 230,
            points = {
                vec3(299.81, -584.82, 43.26),
                vec3(340.16, -579.34, 28.80),
                vec3(352.16, -596.75, 28.77),
            }
        },
        {
            name = 'North City Medical Sweep',
            reward = 280,
            points = {
                vec3(-253.55, 6334.13, 32.42),
                vec3(-449.03, 6012.55, 31.72),
                vec3(-325.89, 6232.55, 31.49),
            }
        }
    }
}

-- Compatibility aliases for common QBCore job naming.
Config.DispatchCalls.ambulance = Config.DispatchCalls.ambulance or Config.DispatchCalls.ems
Config.PatrolMissions.ambulance = Config.PatrolMissions.ambulance or Config.PatrolMissions.ems
