fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hh_admin_gunmenu'
author 'Hallowed Hills'
description 'Admin-only gun spawn menu using server weapon list'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_scripts {
    'client.lua'
}

server_scripts {
    'server.lua'
}

dependencies {
    'qb-core',
    'ox_lib'
}
