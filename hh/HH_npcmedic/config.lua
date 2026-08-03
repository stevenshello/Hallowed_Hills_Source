-- config.lua — FearX-NpcMedic Configuration
-- QBCore-only optimized settings

Config = {}

-- Force QBCore framework (auto-detection removed for reliability)
Config.Framework = 'qb'

-- ================= Toggle Options =================
Config.Debug = true  -- Debug logs to console (true/false)

-- ================= Core Settings =================
Config.Command = 'callmedic'   -- Command for manual calls
Config.WaitTime = 5           -- Seconds before medic spawn after dispatch
Config.HealTime = 10          -- Seconds for healing animation (increased for revival feel)
Config.HealAmount = 100       -- Armor to give after healing
Config.Cost = 500             -- Cost for manual medic calls

-- ================= Models & Vehicles =================
Config.MedicModel = 's_m_m_paramedic_01'
Config.AmbulanceModel = 'ambulance'

Config.Ambulance = {
    enabled = true,    -- true = ambulance, false = medic on foot
    speed = 40.0,      -- Driving speed
    timeout = 35       -- Teleport timeout in seconds
}

-- ================= Access Control =================
Config.AllowedJobs = {}  -- Empty = everyone allowed

Config.PaymentMethods = {
    cash = true,
    bank = true
}

-- ================= UI/Progress =================
Config.ProgressBarText = 'You are being revived by the medic...'

-- ================= Messages =================
Config.Messages = {
    notAllowed   = 'You are not allowed to call EMS.',
    alreadyCalled= 'EMS is already on the way.',
    notDead      = 'You must be down to call EMS.',
    calling      = 'Dispatching EMS...',
    medicDriving = 'Ambulance is en route to your location.',
    medicArrived = 'Medic has arrived and is approaching you.',
    arriving     = 'Medic is arriving...',
    healing      = 'Medic is treating you...',
    healed       = 'You have been treated by EMS.',
    cancelled    = 'Treatment cancelled.',
    noMoney      = 'You don\'t have enough money.',
    paidCash     = 'Paid $%s from cash',
    paidBank     = 'Paid $%s from bank account'
}
