Config = Config or {}

-- Framework: 'auto', 'qbx', 'qb' or 'esx'.
Config.Framework = 'auto'

-- Database schema is checked and safely upgraded automatically before banking starts.
Config.Database = {
    AutoMigrate = true,
    IdentifierLength = 80,
    EnsureIndexes = true
}

Config.useTarget = GetConvar('UseTarget', 'false') == 'true'
-- Supported target resources: qb-target, ox_target, flow-target (qb-target compatible API).
Config.TargetResource = 'qb-target'
Config.InteractionDistance = 2.0
Config.InteractionKeyMapping = 'E'
Config.InteractionText = '[E] Open Bank'

Config.atmModels = {
    'prop_atm_01',
    'prop_atm_02',
    'prop_atm_03',
    'prop_fleeca_atm'
}

Config.useDailyLimit = true
Config.dailyLimit = 500000
Config.maxAccounts = 2
Config.maxTransactionAmount = 10000000
Config.maxAccountNameLength = 30
Config.cardItem = 'bank_card'
Config.cardPrice = 0
Config.maxPinAttempts = 5
Config.pinLockSeconds = 300
Config.ESXBossGrade = 4

-- Automatically create one shared bank account for every registered framework job.
-- Account names match framework job names to remain compatible with existing exports.
Config.JobAccounts = {
    Enabled = true,
    SyncOnStart = true,
    InitialBalance = 0, -- Applied only when a job account is first created.
    IncludeUnemployed = false,
    ExcludedJobs = {}, -- Unemployed is controlled separately by IncludeUnemployed.
    SyncCommand = 'banking_syncjobs',
    AcePermission = 'qb-banking.syncjobs',
    AllowGroupAdmin = true
}
Config.Locale = 'es'

Config.blipInfo = {
    name = 'Bank',
    sprite = 108,
    color = 2,
    scale = 0.55
}

Config.locations = {
    vector3(149.05, -1041.3, 29.37),
    vector3(313.32, -280.03, 54.17),
    vector3(-351.94, -50.72, 49.04),
    vector3(-1212.68, -331.83, 37.78),
    vector3(-2961.67, 482.31, 15.7),
    vector3(1175.64, 2707.71, 38.09),
    vector3(247.65, 223.87, 106.29),
    vector3(-111.98, 6470.56, 31.63)
}
