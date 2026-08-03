fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'HH_casino'
description 'Hallowed Hills Casino (clean rebuild)'
version '2.3.0'

shared_scripts {
    'config.lua'
}

ui_page 'html/index.html'

client_scripts {
    'client/main.lua'
}

server_scripts {
    'server/main.lua'
}

files {
    'html/index.html',
    'html/app.css',
    'html/app.js'
}

dependencies {
    'qb-core',
    'qb-inventory',
    'qb-menu',
    'qb-input',
    'qb-target'
}
