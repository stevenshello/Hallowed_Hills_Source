Config = Config or {}

Config.UseTarget = GetConvar('UseTarget', 'false') == 'true' -- Use qb-target interactions (don't change this, go to your server.cfg and add `setr UseTarget true` to use this and just that from true to false or the other way around)

Config.AvailableJobs = {                                     -- Only used when not using qb-jobs.
    -- Original QB Jobs
    ['trucker'] = { ['label'] = 'Trucker', ['isManaged'] = false },
    ['taxi'] = { ['label'] = 'Taxi', ['isManaged'] = false },
    ['tow'] = { ['label'] = 'Tow Truck', ['isManaged'] = false },
    ['reporter'] = { ['label'] = 'News Reporter', ['isManaged'] = false },
    ['garbage'] = { ['label'] = 'Garbage Collector', ['isManaged'] = false },
    ['bus'] = { ['label'] = 'Bus Driver', ['isManaged'] = false },
    ['hotdog'] = { ['label'] = 'Hot Dog Stand', ['isManaged'] = false },

    -- Custom Jobs
    ['airline'] = { ['label'] = 'Airline Pilot', ['isManaged'] = false },
    ['trucker_tycoon'] = { ['label'] = 'Trucker Tycoon', ['isManaged'] = false }
}

Config.JobStartLocations = {                                -- GPS waypoint coordinates for job starts
    -- Original QB Jobs
    ['trucker'] = vec3(1211.0, -3200.0, 5.0),              -- LS Harbor (trucking location)
    ['taxi'] = vec3(903.3, -127.5, 78.1),                   -- Taxi HQ downtown
    ['tow'] = vec3(-182.2, -1318.4, 31.3),                  -- Tow truck place near docks
    ['reporter'] = vec3(-580.0, -930.0, 23.8),              -- News station
    ['garbage'] = vec3(-320.5, -1546.9, 27.7),              -- Garbage depot near airport
    ['bus'] = vec3(457.6, -597.9, 28.5),                    -- Bus depot
    ['hotdog'] = vec3(40.7, -1001.2, 29.4),                 -- Hot dog stand vendor location

    -- Custom/New Jobs (add more as needed)
    ['airline'] = vec3(-1037.6, -2737.6, 20.2),             -- Airline location
    ['trucker_tycoon'] = vec3(275.4, -3015.5, 5.3),         -- For hd_trucker_tycoon
}

Config.Cityhalls = {
    { -- Cityhall 1
        coords = vec3(-265.0, -963.6, 31.2),
        showBlip = true,
        blipData = {
            sprite = 487,
            display = 4,
            scale = 0.65,
            colour = 0,
            title = 'City Services'
        },
        licenses = {
            ['id_card'] = {
                label = 'ID Card',
                cost = 500,
            },
            ['driver_license'] = {
                label = 'Driver License',
                cost = 5000,
                metadata = 'driver'
            },
            ['weaponlicense'] = {
                label = 'Weapon License',
                cost = 2500,
                metadata = 'weapon'
            },
        }
    },
}

Config.WeaponLicenseTest = {
    enabled = true,
    passPercent = 75, -- 16 questions => need 12 correct
    questions = {
        { question = 'You should treat every firearm as if it is loaded.', answer = true },
        { question = 'It is safe to point a firearm at something you do not intend to destroy if the safety is on.', answer = false },
        { question = 'Before handling a firearm, you should verify the chamber and magazine are clear.', answer = true },
        { question = 'Safe storage can include a locked container or lock device to prevent unauthorized access.', answer = true },
        { question = 'You should place your finger on the trigger while deciding whether to shoot.', answer = false },
        { question = 'You should know your target and what is beyond it before firing.', answer = true },
        { question = 'Alcohol or drugs can impair safe firearm handling and decision making.', answer = true },
        { question = 'A firearm should be handed to another person without checking if it is unloaded first.', answer = false },
        { question = 'Children and unauthorized persons should be prevented from accessing firearms.', answer = true },
        { question = 'If a firearm malfunctions, keeping it pointed in a safe direction is important.', answer = true },
        { question = 'Ignoring posted no-weapons rules is acceptable if you have a license.', answer = false },
        { question = 'You are responsible for each round fired from your firearm.', answer = true },
        { question = 'It is acceptable to store a loaded firearm unsecured in a shared home.', answer = false },
        { question = 'Reading and following manufacturer instructions is part of responsible ownership.', answer = true },
        { question = 'You should only transport firearms in a lawful and safe manner.', answer = true },
        { question = 'If you are unsure about local firearm laws, you should still proceed without checking.', answer = false }
    }
}

Config.DrivingSchools = {
    { -- Driving School 1
        coords = vec3(240.3, -1379.89, 33.74),
        showBlip = true,
        blipData = {
            sprite = 225,
            display = 4,
            scale = 0.65,
            colour = 3,
            title = 'Driving School'
        },
        instructors = {
            'DJD56142',
            'DXT09752',
            'SRI85140',
        }
    },
}

Config.Peds = {
    -- Cityhall Ped
    {
        model = 'a_m_m_hasjew_01',
        coords = vec4(-262.79, -964.18, 30.22, 181.71),
        scenario = 'WORLD_HUMAN_STAND_MOBILE',
        cityhall = true,
        zoneOptions = { -- Used for when UseTarget is false
            length = 3.0,
            width = 3.0,
            debugPoly = false
        }
    },
    -- Driving School Ped
    {
        model = 'a_m_m_eastsa_02',
        coords = vec4(240.91, -1379.2, 32.74, 138.96),
        scenario = 'WORLD_HUMAN_STAND_MOBILE',
        drivingschool = true,
        zoneOptions = { -- Used for when UseTarget is false
            length = 3.0,
            width = 3.0
        }
    }
}
