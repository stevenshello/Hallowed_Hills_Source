Config = Config or {}

Config.Command = 'itemaudit'
Config.AutoRunOnStart = false
Config.AutoRunDelayMs = 15000

Config.MaxFileSizeKB = 1024
Config.MaxLocationsPerItem = 8
Config.MaxItemsPrinted = 300

Config.FileExtensions = {
    '.lua',
    '.json',
    '.cfg',
    '.sql',
    '.js',
    '.ts'
}

Config.IgnoreResources = {
    ['qb-core'] = true,
    ['_cfx_internal'] = true,
    ['monitor'] = true
}

Config.IgnoreItems = {
    ['none'] = true,
    ['nil'] = true,
    ['true'] = true,
    ['false'] = true,
    ['default'] = true,
    ['item'] = true,
    ['items'] = true
}
