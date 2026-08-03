Config = {}

Config.Debug = true

Config.PoliceJobs = {
    police = true,
    sheriff = true
}

Config.Dispatch = {
    blipTime = 120000,
    blipSprite = 161,
    blipColor = 1,
    blipScale = 1.2
}

Config.Triggers = {
    ['shots_fired'] = {
        enabled = true,
        evidenceChance = 0.8,
        evidenceCount = 1,
        evidenceTypes = {'shell_casing', 'gunpowder_residue'},
        cooldown =  0,
        dispatchPolice = 0
    },
    ['Homicide'] = {
    enabled = true,
    evidenceChance = 1.0,
    evidenceCount = 1,
    cooldown =  0,
    dispatchPolice = 4
    },
    ['tropic-lootpeds:server:PedKilled'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        evidenceTypes = {'blood_spatter', 'fingerprint', 'dna'},
        cooldown =  60,
        dispatchPolice = 4
    },
    ['tropic-lootpeds:server:RobPed'] = {
        enabled = true,
        evidenceChance = 0.9,
        evidenceCount = 1,
        cooldown =  60,
        dispatchPolice = 2
    },
    ['lusty94_shops:server:RobTill'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        evidenceTypes = {'fingerprint', 'dna', 'footprint'},
        cooldown =  0,
        dispatchPolice = 3
    },
    ['ff_storerobbery:server:lootedSafe'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        cooldown = 0,
        dispatchPolice = 3
    },
    ['hd_chemical_robbery:server:startRobbery'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        cooldown = 0,
        dispatchPolice = 3
    },
    ['HH_pawnrobbery:server:StartRobbery'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        cooldown = 0,
        dispatchPolice = 3
    },
    ['sq-bankrobbery:server:PlasmaDrillingResult'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        cooldown = 0,
        dispatchPolice =999
    },
    ['vehicle_carjacking'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        cooldown =  0,
        dispatchPolice = 1
    },
    ['lockpicks:UseLockpick'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        cooldown =  0,
        dispatchPolice = 1
    },
    ['qb-bankrobbery:server:setBankState'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        cooldown = 0,
        dispatchPolice = 999
    },
    ['HH_ems:server:StoreDeathCause'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        cooldown =  0,
        dispatchPolice = 4
    },
    ['qb-ems:server:StoreDeathCause'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        cooldown =  0,
        dispatchPolice = 4
    },
    ['drug_manufacturing'] = {
        enabled = true,
        evidenceChance = 0.9,
        evidenceCount = 1,
        evidenceTypes = {'chemical_residue', 'drug_evidence'},
        cooldown =  0,
        dispatchPolice = 3
    },
    ['drug_distribution'] = {
        enabled = true,
        evidenceChance = 0.85,
        evidenceCount = 1,
        evidenceTypes = {'drug_evidence', 'paraphernalia'},
        cooldown =  0,
        dispatchPolice = 2
    },
    ['drug_possession'] = {
        enabled = true,
        evidenceChance = 0.7,
        evidenceCount = 1,
        evidenceTypes = {'drug_evidence'},
        cooldown =  0,
        dispatchPolice = 1
    },
    ['explosion'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        evidenceTypes = {'explosive_residue', 'shrapnel', 'burn_marks'},
        cooldown = 0,
        dispatchPolice = 4
    },
    ['vehicle_theft'] = {
        enabled = true,
        evidenceChance = 0.8,
        evidenceCount = 1,
        evidenceTypes = {'tool_marks', 'fingerprint'},
        cooldown = 0,
        dispatchPolice = 2
    },
    ['burglary'] = {
        enabled = true,
        evidenceChance = 0.75,
        evidenceCount = 1,
        evidenceTypes = {'tool_marks', 'fingerprint'},
        cooldown =  0,
        dispatchPolice = 2
    },
    ['arson'] = {
        enabled = true,
        evidenceChance = 0.9,
        evidenceCount = 1,
        evidenceTypes = {'accelerant_residue', 'burn_marks', 'chemical_residue'},
        cooldown =  0,
        dispatchPolice = 3
    },
    ['bank_robbery'] = {
        enabled = true,
        evidenceChance = 0.95,
        evidenceCount = 1,
        evidenceTypes = {'fingerprint', 'dna', 'surveillance_evidence', 'tool_marks'},
        cooldown = 0,
        dispatchPolice = 5
    },
    ['identity_fraud'] = {
        enabled = true,
        evidenceChance = 0.6,
        evidenceCount = 1,
        evidenceTypes = {'fraudulent_documents'},
        cooldown =  0,
        dispatchPolice = 1
    },
    ['cybercrime'] = {
        enabled = true,
        evidenceChance = 0.7,
        evidenceCount = 1,
        evidenceTypes = {'digital_evidence', 'access_logs'},
        cooldown =  0,
        dispatchPolice = 2
    },
    ['money_laundering'] = {
        enabled = true,
        evidenceChance = 0.65,
        evidenceCount = 1,
        evidenceTypes = {'financial_records', 'transaction_evidence'},
        cooldown = 0,
        dispatchPolice = 2
    },
    ['weapons_trafficking'] = {
        enabled = true,
        evidenceChance = 0.8,
        evidenceCount = 1,
        evidenceTypes = {'weapon_evidence', 'transaction_evidence'},
        cooldown =  0,
        dispatchPolice = 3
    },
    ['counterfeiting'] = {
        enabled = true,
        evidenceChance = 0.75,
        evidenceCount = 1,
        evidenceTypes = {'counterfeit_evidence', 'printing_evidence'},
        cooldown =  0,
        dispatchPolice = 2
    },
    ['extortion'] = {
        enabled = true,
        evidenceChance = 0.6,
        evidenceCount = 1,
        evidenceTypes = {'threat_evidence'},
        cooldown =  0,
        dispatchPolice = 1
    },
    ['racketeering'] = {
        enabled = true,
        evidenceChance = 0.5,
        evidenceCount = 1,
        evidenceTypes = {'financial_records', 'communication_evidence', 'witness_evidence'},
        cooldown =  0,
        dispatchPolice = 3
    },
    ['terrorism'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        evidenceTypes = {'explosive_residue', 'threat_evidence', 'communication_evidence', 'financial_records', 'surveillance_evidence'},
        cooldown = 0,
        dispatchPolice = 10
    },
    ['sd-methcar:server:blow'] = {
        enabled = true,
        evidenceChance = 1.0,
        evidenceCount = 1,
        evidenceTypes = {'chemical_residue', 'explosive_residue', 'drug_evidence', 'shrapnel'},
        cooldown = 0,
        dispatchPolice = 5
    }
}

-- Evidence bag item configuration for QB-Core
Config.EvidenceItem = {
    name = 'evidence_bag',
    label = 'Evidence Bag',
    weight = 1000,
    type = 'item',
    image = 'evidence_bag.png',
    unique = false,
    useable = true,  -- Changed to true so it can be used
    shouldClose = false,
    combinable = nil,
    description = 'A sealed evidence bag containing forensic evidence from a crime scene'
}
