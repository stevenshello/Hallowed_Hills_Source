Config = Config or {}

Config.CoreResources = { 'hd-core', 'qb-core' }
Config.Debug = true
Config.UseTarget = false
Config.UseProgressbar = true
Config.UseQBMenu = true
Config.AllowInventoryDuringActions = true
Config.Show3DTextDist = 2.0
Config.ActionCancelDistance = 35.0

Config.SpawnDealerPed = true
Config.DealerPedModel = `cs_miguelmadrazo`
Config.GraderTableZOffset = -0.95

Config.Points = {
    TobaccoField = vec4(-2774.8535, 1469.9475, 102.5375, 58.2467),
    Processor    = vec4(2049.8691, 3205.3936, 44.1864, 146.3189),
    Wrapper      = vec4(2131.7148, 4765.8130, 40.1390, 207.2648),
    Grader       = vec4(-111.2038, 6196.5674, 31.0250, 319.7444),
    Dealer       = vec3(308.73, -1712.3, 29.29),
    BaggerBench  = vec3(1392.01, 3606.61, 38.94)
}


Config.Items = {
    TobaccoLeaf   = 'tobacco_leaf',
    ProcTobacco   = 'processed_tobacco',
    CigarFinal    = 'graded_cigar',
    CigarWrap     = 'cigar_wrap',
    PointBaggie   = 'point_baggie',
    MethBrick     = 'meth_brick_70p',
    HalfMethBrick = 'meth_brick_35p',
    CokeBrick     = 'coke_brick',
    HalfCokeBrick = 'coke_brick_half',
    -- Crack bagging currently uses the same brick pipeline as coke.
    CrackBrick    = 'coke_brick',
    HalfCrackBrick = 'coke_brick_half',
    MethBag       = 'meth_baggy',
    CokeBag       = 'cokebaggy',
    CrackBag      = 'crack_baggy',
    XTCBrick      = 'xtc_brick',
    HalfXTCBrick  = 'xtc_brick_half',
    XTCBag        = 'xtcbaggy',
    LacedMethCig  = 'laced_cigar_meth',
    LacedCokeCig  = 'laced_cigar_coke',
    LacedCrackCig = 'laced_cigar_crack',
    LacedXTCCig   = 'laced_cigar_xtc',
    WeedA         = 'marijuana',
    WeedB         = 'marijuana',
    WeedHybrid    = 'marijuana',
    Joint         = 'joint',
    FentanylBrick = 'fentanyl_brick',
    HalfFentanylBrick = 'fentanyl_brick_half',
    HeroineBrick  = 'heroine_brick',
    HalfHeroineBrick = 'heroine_brick_half',
    FentanylDose  = 'fentanyl_dose',
    HeroineBaggy  = 'heroine_baggy',
    LacedFentCig  = 'laced_cigar_fentanyl',
    LacedHeroineCig = 'laced_cigar_heroine',
    LacedMethJoint = 'laced_joint_meth',
    LacedCokeJoint = 'laced_joint_coke',
    LacedCrackJoint = 'laced_joint_crack',
    LacedXTCJoint = 'laced_joint_xtc',
    LacedHeroineJoint = 'laced_joint_heroine',
    LacedFentJoint = 'laced_joint_fentanyl',
    LacedJoint    = 'laced_joint_fentanyl'
}

Config.TobaccoLeafWeight = 7000

Config.SkillName = 'drug_manufacturing'
Config.XPPer = {
    HarvestTobacco = 1,
    ProcessTobacco = 1,
    WrapCigar      = 1,
    BagDrugEach    = 2,
    LaceEach       = 2
}
Config.XPToLevel = 100

Config.Yield = {
    BaseMin = 5,
    BaseMax = 9,
    BonusPer10Lvls = 3,
    HardCap = 25
}

Config.GradeThresholds = { PoorMax = 40, GoodMax = 80 }
Config.GradeLevelBonusMax = 30

Config.SellPrice = {
    LacedMethCigar = 200,
    LacedCokeCigar = 600,
    LacedHeroineCigar = 500,
    LacedJoint     = 40
}

Config.CartelControl = {
    Enabled = true,
    ZoneId = 'drug_yard',
    BaseBankFee = 1000,
    ProductTaxPercent = 0.15,
    TrackingDurationSeconds = 900,
    TaxCashPerUnit = {
        processed_tobacco = 20,
        graded_cigar = 35,
        meth_baggy = 60,
        cokebaggy = 25,
        crack_baggy = 15,
        xtcbaggy = 30,
        heroine_baggy = 45,
        fentanyl_dose = 45,
        laced_cigar_meth = 200,
        laced_cigar_coke = 600,
        laced_cigar_crack = 300,
        laced_cigar_xtc = 250,
        laced_cigar_heroine = 500,
        laced_cigar_fentanyl = 500,
        laced_joint_meth = 40,
        laced_joint_coke = 40,
        laced_joint_crack = 40,
        laced_joint_xtc = 40,
        laced_joint_heroine = 40,
        laced_joint_fentanyl = 40
    }
}

Config.Timers = {
    Harvest = 6000,
    Process = 165000,
    Wrap    = 165000,
    Grade   = 165000,
    Bagging = 5000,
    Lacing  = 2500,
    Selling = 2000
}
