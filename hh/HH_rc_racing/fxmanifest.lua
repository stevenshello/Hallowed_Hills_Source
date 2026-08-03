fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'HH_rc_racing'
description 'RC car race lobbies and payouts for Hallowed Hills'
version '1.0.0'

shared_scripts {
    'shared/config.lua'
}

server_scripts {
    'server/main.lua'
}

client_scripts {
    'client/main.lua'
}

dependencies {
    'qb-core'
}
