fx_version 'cerulean'
game 'gta5'

description 'QB Meth Lab'
version '1.0.0'

client_scripts {
    'config.lua',
    'client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'config.lua',
    'server.lua'
}

dependencies {
    'qb-core',
    'qb-inventory',
    'qb-target',
    'qb-menu'
}

lua54 'yes'
