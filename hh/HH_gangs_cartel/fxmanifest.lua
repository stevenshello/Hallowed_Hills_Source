fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gangs_cartel_qb'
description 'QBCore Gangs + Cartel Zones + Truck Missions with oxmysql persistence'
author 'https://haunteddreams.fun/hdrp/ (Dethkneel, ghost)'
version '0.2.0-qb'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/script.js',
    'html/style.css'
}

shared_scripts {
    'config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/gangdb.lua',      -- GangDB definition & callback registration
    'server/progression.lua', -- Gang XP + quest progression
    'server/main.lua',        -- Gang handlers
    'server/exports.lua',     -- Minimal exports
    'server/zones.lua',       -- Zone system
    'server/rewards.lua'      -- Reward system
}

client_scripts {
    'client/commands.lua',
    'client/main.lua',
    'client/quests_keybind.lua',
    'client/tracking.lua',
    'client/zones.lua'
}
