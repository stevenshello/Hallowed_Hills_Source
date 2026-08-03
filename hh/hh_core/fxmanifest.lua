fx_version 'cerulean'
game 'gta5'

name 'hh_core'
description 'Hallowed Hills shared config/locales'
version '1.0.0'

shared_scripts {
    '@qb-core/shared/locale.lua',
    'locales/en.lua',
    'Config/config.lua',
    'Config/bikers_doors.lua'
}

client_scripts {
    'client/failsafe.lua',
    'client/chat_mouse_focus.lua'
}

dependencies {
    'qb-core'
}
