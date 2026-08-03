fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'Hallowed Hills / Ghost'
description 'Gives brand new QBCore players ownership of a starter Crown Vic'
version '1.0.0'

shared_scripts {
    'config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

client_scripts {
    'client.lua'
}
