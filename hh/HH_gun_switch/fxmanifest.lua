fx_version 'cerulean'
game 'gta5'

description 'HH Gun Switch'
version '1.0.0'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    'server/main.lua'
}

dependencies {
    'qb-core',
    'qb-inventory',
    'qb-weapons'
}

lua54 'yes'
