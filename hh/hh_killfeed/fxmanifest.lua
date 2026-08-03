fx_version 'cerulean'
game 'gta5'

name 'hh_killfeed'
author 'Codex'
description 'Standalone HH killfeed with talent tagging'
version '1.0.0'

ui_page 'html/index.html'

shared_scripts {
  'config.lua'
}

files {
  'html/index.html',
  'html/style.css',
  'html/app.js'
}

client_scripts {
  'client/main.lua'
}

server_scripts {
  'server/main.lua'
}

dependencies {
  'baseevents',
  'qb-core'
}