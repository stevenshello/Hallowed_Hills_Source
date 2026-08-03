fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'Hallowed Hills / GHOST'
description 'HH Civilian Jobs - rebuilt QBCore civilian work pack with levels, server-side payouts, and hireable drivers'
version '1.0.9'

shared_scripts {
    'shared/config.lua',
    'shared/jobs.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    'server/main.lua'
}

dependencies {
    'qb-core',
    'qb-menu'
}

-- Optional resources detected at runtime:
-- ox_target, qb-target, qb-fuel, LegacyFuel, ps-fuel, lc_fuel, cdn-fuel, qs-fuel, ox_inventory
