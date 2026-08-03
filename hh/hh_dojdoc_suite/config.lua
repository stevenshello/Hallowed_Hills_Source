Config = {}

Config.Debug = false

Config.Defaults = {
    CaseStatus = "open",
    WarrantExpiryHours = 72,
    ProbationDays = 14,
    SentenceMinutes = 60,
    AutoWarrantOnProbationViolation = true,
    QueryLimit = 100
}

Config.CaseTypes = {
    criminal = true,
    civil = true,
    appeal = true,
    family = true,
    business = true
}

Config.CaseStatuses = {
    open = true,
    filed = true,
    pending_trial = true,
    trial = true,
    adjudicated = true,
    closed = true,
    dismissed = true
}

Config.WarrantTypes = {
    arrest = true,
    search = true,
    wiretap = true,
    seizure = true,
    probation_violation = true
}

Config.WarrantStatuses = {
    active = true,
    served = true,
    expired = true,
    canceled = true
}

Config.HearingTypes = {
    arraignment = true,
    motion = true,
    bench_trial = true,
    jury_trial = true,
    sentencing = true,
    appeal = true,
    civil_hearing = true
}

Config.Courtrooms = {
    "Courtroom A",
    "Courtroom B",
    "Courtroom C"
}

-- Role mapping by job name => minimum grade level.
-- If your job names differ, update them here.
Config.RoleAccess = {
    judge = {
        judge = 0,
        chief_justice = 0,
        chiefjustice = 0,
        seniorjudge = 0,
        justice = 0
    },
    prosecutor = {
        da = 0,
        district_attorney = 0,
        districtattorney = 0,
        assistantda = 0,
        prosecutor = 0
    },
    defense = {
        lawyer = 0,
        attorney = 0,
        paralegal = 0,
        public_defender = 0,
        publicdefender = 0
    },
    corrections = {
        corrections = 0,
        prison = 0
    },
    police = {
        police = 0,
        sheriff = 0,
        state = 0
    }
}

-- Optional commands for quick admin/testing flows.
Config.Commands = {
    Enabled = true,
    StatsCommand = "dojstats"
}
