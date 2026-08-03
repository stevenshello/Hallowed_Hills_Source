fx_version 'cerulean'
game 'gta5'

name 'hh_train_conductor'
author 'Hallowed Hills / Ghost + ChatGPT'
description 'Hallowed Hills QBCore Train Conductor job with auto job-end train deletion, clean dispatcher menu, route unlocks, strict metro spawn, cruise, reverse, passenger seating, hired drivers, bank payouts, and XP.'
version '3.0.1'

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

dependency 'qb-core'
