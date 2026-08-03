fx_version 'cerulean'
game 'gta5'

name 'hallowed_hills_ems_police'
author 'Hallowed Hills'
description 'EMS/Police utility pack: entry tools, shields, tourniquet, patrol missions, cones/checkpoint assets'
version '1.0.0'

shared_scripts {
    '@qb-core/shared/locale.lua',
    'config.lua',
    'shared/*.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    'server/main.lua'
}

dependencies {
    'qb-core'
}
