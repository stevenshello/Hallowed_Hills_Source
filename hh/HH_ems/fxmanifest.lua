fx_version 'cerulean'
game 'gta5'

author 'ChatGPT (generated)'
description 'qb-ems | Advanced EMS System (ND_Ambulance style) - pure QBCore compatible (no ox/nd dependencies)'



shared_scripts {
    'shared/config.lua'
}

ui_page 'ui/index.html'

files {
    'ui/index.html',
    'ui/style.css',
    'ui/app.js'
}

client_scripts {
    'client/main.lua',
    'client/items.lua',
    'client/stretcher.lua',
    'client/job.lua',
    'client/elevator.lua',
    'client/garage.lua'
}

server_scripts {
    'server/main.lua',
    'server/items.lua'
    
}
