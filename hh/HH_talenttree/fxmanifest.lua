fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hd_talenttree'
author 'https://haunteddreams.fun/hdrp/ (Dethkneel, ghost)'
description 'Modular Talent Tree / Perk framework for QBCore'
version '1.1.1'

ui_page 'html/index.html'

files {
  'html/index.html',
  'html/script.js',
  'html/style.css'
}

shared_script 'config.lua'
client_scripts { 'client/main.lua' }
server_scripts {
  '@oxmysql/lib/MySQL.lua',
  'server/main.lua'
}

provides { 'hd_talenttree' }

-- Dependencies: Load AFTER these resources are ready
dependencies {
  'qb-core',
  'ox_lib'
}

-- Ensure proper boot order
ensure 'qb-core'
ensure 'ox_lib'
