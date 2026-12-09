fx_version 'cerulean'
game 'gta5'
lua54 'yes'

-- Replaces dependency resolution; bridge/compat/qb_exports.lua registers the runtime export aliases.
provide 'qb-banking'

name 'od_banking'
author 'OscarDev (based on Kakarot qb-banking)'
description 'OD Banking - Modular multi-framework banking resource with automatic database setup'
version '3.3.2'

ui_page 'html/index.html'

shared_scripts {
    'config.lua',
    'locales/en.lua',
    'locales/de.lua',
    'locales/it.lua',
    'locales/es.lua',
    'shared/constants.lua'
}

client_scripts {
    '@ox_lib/init.lua',
    'bridge/framework/client/init.lua',
    'bridge/framework/client/qb.lua',
    'bridge/framework/client/qbx.lua',
    'bridge/framework/client/esx.lua',
    'bridge/callbacks/client.lua',
    'bridge/notifications/client/qb.lua',
    'bridge/notifications/client/qbx.lua',
    'bridge/notifications/client/esx.lua',
    'bridge/target/client.lua',
    'client/core/banking_controller.lua',
    'client/core/nui_controller.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'bridge/compat/qb_exports.lua',
    'bridge/framework/server/init.lua',
    'bridge/framework/server/qb.lua',
    'bridge/framework/server/qbx.lua',
    'bridge/framework/server/esx.lua',
    'bridge/inventory/qb.lua',
    'bridge/inventory/qbx.lua',
    'bridge/inventory/esx.lua',
    'bridge/inventory/server.lua',
    'bridge/notifications/server/qb.lua',
    'bridge/notifications/server/qbx.lua',
    'bridge/notifications/server/esx.lua',
    'bridge/callbacks/server.lua',
    'server/database/schema_manager.lua',
    'server/core/state.lua',
    'server/repositories/account_repository.lua',
    'server/repositories/statement_repository.lua',
    'server/repositories/card_repository.lua',
    'server/services/job_account_sync_service.lua',
    'server/services/account_service.lua',
    'server/services/transaction_service.lua',
    'server/controllers/banking_controller.lua',
    'server/init.lua'
}

files {
    'html/index.html',
    'html/script.js',
    'html/js/*.js',
    'html/style.css',
    'html/css/*.css'
}

dependency 'oxmysql'
dependency 'ox_lib'
