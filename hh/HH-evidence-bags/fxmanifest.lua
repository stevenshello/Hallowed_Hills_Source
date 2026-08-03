fx_version 'cerulean'
game 'gta5'
lua54 'yes'

description 'HH Crime Evidence System (Full Dynamic Trigger Version)'

shared_scripts {
    'config.lua'
}

server_scripts {
    'server/main.lua',
    'server/crime_router.lua',
    'server/uv_flashlight.lua'
}

client_scripts {
    'client/main.lua',
    'client/uv_flashlight.lua'
}
