fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'HH_blip_creator'
author 'Hallowed Hills / Open rebuild'
description 'Open-source HH blip creator with in-game menu placement tools'
version '1.2.0'

ui_page 'html/index.html'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client.lua'
}

server_scripts {
    'server.lua'
}

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
    'locales/*.json',
    'blips.json'
}
