fx_version 'cerulean'
game 'gta5'

description 'HD Gang Radio - Integration with PMA-Voice for gang communication'
version '1.0.0'
author 'HD Developments'

shared_scripts {
    'config.lua'
}

ui_page 'html/index.html'

client_scripts {
    'client.lua'
}

server_scripts {
    'server.lua'
}

dependencies {
    'qb-core',
    'pma-voice', -- Ensure PMA-Voice is loaded before this resource
    'qb-inventory'
}

files {
    'html/index.html',
    'html/style.css',
    'html/app.js'
}

lua54 'yes'
