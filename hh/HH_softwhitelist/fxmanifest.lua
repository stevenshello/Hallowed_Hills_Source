fx_version 'cerulean'
game 'gta5'

name 'HH_softwhitelist'
author 'Hallowed Hills'
description 'Hallowed Hills soft whitelist gating — players can join but restricted actions/combat require Discord whitelist role.'
version '1.1.0'

lua54 'yes'

shared_scripts {
    'config.lua'
}

server_scripts {
    'server/main.lua'
}

client_scripts {
    'client/main.lua'
}
