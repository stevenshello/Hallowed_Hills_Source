fx_version 'cerulean'
game 'gta5'

name 'hh_givecar'
description 'Admin command to transfer current vehicle ownership to another player'
author 'Codex'
version '1.0.0'

dependency 'oxmysql'
server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

client_script 'client.lua'
