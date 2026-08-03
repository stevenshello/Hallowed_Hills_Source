Config = Config or {}

Config.Debug = false

Config.CreditOfficeJob = 'creditoffice'
Config.RepoJob = 'repossessor'
Config.AllowRepoToManageCases = true

Config.DefaultProfile = {
    score = 580,
    usedLimit = 0
}

Config.ScoreRules = {
    min = 300,
    max = 850,
    paymentOnTime = 6,
    paymentLate = 2,
    missedPayment = -30,
    defaultPenalty = -60,
    cardPayment = 3,
    lowUtilizationReward = 1,
    highUtilizationPenalty = -4,
    loanApproved = 2
}

Config.Card = {
    minScore = 520,
    defaultLimit = 10000,
    minLimit = 2000,
    maxLimit = 100000,
    apr = 0.24,
    billingIntervalDays = 30,
    utilizationSafe = 0.30,
    utilizationHigh = 0.80
}

Config.Loan = {
    minAmount = 5000,
    maxAmount = 5000000,
    minTermWeeks = 4,
    maxTermWeeks = 104,
    defaultTermWeeks = 24,
    paymentIntervalDays = 7,
    lateFeePercent = 0.05,
    repoAfterMissedPayments = 2,
    interestByType = {
        vehicle = 0.12,
        house = 0.08,
        business = 0.10,
        other = 0.15
    }
}

Config.DelinquencyCheckMinutes = 10

Config.UseWorldPrompts = true
Config.InteractDistance = 2.0

Config.BankLocations = {
    { label = 'Legion Bank', coords = vector3(149.47, -1040.22, 29.37) },
    { label = 'Hawick Bank', coords = vector3(313.27, -280.08, 54.17) },
    { label = 'Great Ocean Bank', coords = vector3(-2962.74, 482.98, 15.70) }
}

Config.CreditOfficeLocations = {
    { label = 'Downtown Credit Office', coords = vector3(-1082.29, -247.53, 37.76) }
}
