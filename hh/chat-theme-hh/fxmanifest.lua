fx_version 'cerulean'
game 'gta5'

name 'chat-theme-hh'
author 'HH'
description 'Custom HH theme for system chat resource'

files {
  'style.css',
  'shadow.js'
}

chat_theme 'hhpurple' {
  styleSheet = 'style.css',
  script = 'shadow.js',
  msgTemplates = {
    default = '<b>{0}</b><span>{1}</span>'
  }
}