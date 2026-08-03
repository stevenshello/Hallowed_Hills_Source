fx_version 'cerulean'
game 'gta5'

name 'Hallowed_hills_hud_full'
author 'codex'
description 'Configurable transparent HUD with live GTA minimap integration'
version '2.0.0'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style_v4.css',
    'html/app_v4.js',
    'stream/circlemap.ytd',
    'stream/squaremap.ytd',
    'stream/minimap.gfx',
    'stream/minimap.ytd'
}

client_script 'client.lua'
