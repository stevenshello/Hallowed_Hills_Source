fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hd_drug_lacing'
author 'Ghost + GPT'
description 'Cuban cigars + drug lacing system with skill progression (HD-Core/QBCore compatible)'
version '1.1.0'

shared_scripts {
    'config.lua',
    'shared/utils.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

-- Optional dependencies. Script will gracefully fall back if not present.
-- dependencies { 'qb-core', 'qb-target', 'qb-progressbar', 'qb-menu' }
