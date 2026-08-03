fx_version 'cerulean'
game 'gta5'

name 'hh_weed_delivery'
description 'Hallowed Hills weed supply pickup and Burrito delivery job with levels and hireable drivers'
author 'Hallowed Hills / Ghost'
version '1.0.0'

lua54 'yes'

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
    'qb-core'
}
