fx_version 'cerulean'
game 'gta5'

lua54 'yes'

name 'Hallowed Hills MDT'
description 'QBCore police MDT inspired by Anzus tablet/PC workflows (warrants, BOLOs, incidents, announcement, threat level, duty roster)'
author 'Cline'
version '1.0.0'

ui_page 'html/index.html'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

files {
    'html/index.html',
    'html/style.css',
    'html/app.js'
}

dependencies {
    'qb-core',
    'oxmysql'
}
