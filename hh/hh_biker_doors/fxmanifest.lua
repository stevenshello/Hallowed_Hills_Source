fx_version 'cerulean'
game 'gta5'

name 'hh_biker_doors'
description 'Hallowed Hills biker hideout doors'
version '1.0.0'

shared_scripts {
    '@qb-core/shared/locale.lua',
    '@hh_core/locales/en.lua',
    '@hh_core/Config/bikers_doors.lua'
}

server_scripts {
    'server/bikers_doors.lua'
}

client_scripts {
    'client/bikers_doors.lua'
}

dependencies {
    'qb-core',
    'hh_core'
}
