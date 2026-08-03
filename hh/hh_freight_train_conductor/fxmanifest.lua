fx_version 'cerulean'
game 'gta5'

name 'hh_freight_train_conductor'
author 'Hallowed Hills / Ghost'
description 'Hallowed Hills Freight Train Conductor job with level 30 progression, route contracts, single NPC map blip, station auto-stop, turnaround route handling, auto-delete trains at job end, cruise-hold manual freight driving, adjacent-track switching, direction flip controls, fuel-branch Darnel starts, auto-pay hired drivers, dispatcher NPC, and cab re-entry.'
version '1.6.0'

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
