fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'Elvo-Script'
description 'Standalone inventory with ground drops and oxmysql persistence'
version '1.1.0'

ui_page 'html/index.html'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

files {
    'html/index.html',
    'html/style.css',
    'html/app.js'
}

dependencies {
    'oxmysql'
}
