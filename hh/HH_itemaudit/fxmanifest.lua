fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'HH_itemaudit'
author 'HH / Codex'
description 'Scans all resources for referenced item names and reports missing ones vs qb-core/shared/items.lua'
version '1.0.0'

shared_scripts {
    'shared/config.lua'
}

server_scripts {
    'server/main.lua'
}
