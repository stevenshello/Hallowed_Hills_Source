fx_version 'cerulean'
game 'gta5'

name 'hh_solo_tutorial'
author 'GHOST / Hallowed Hills'
description 'Hallowed Hills solo play tutorial: basic keys, driving, and third-eye ALT training.'
version '1.0.0'

lua54 'yes'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js'
}
