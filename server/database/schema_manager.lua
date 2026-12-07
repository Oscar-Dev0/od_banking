-- OD Banking schema manager.
-- Creates missing tables and applies safe, idempotent compatibility upgrades before repositories load.
Banking = Banking or {}
Banking.Database = Banking.Database or {}
local Database = Banking.Database

local SCHEMA_VERSION = '3.3.0'
local REQUIRED_TABLES = {
    [[CREATE TABLE IF NOT EXISTS `bank_accounts` (
        `id` int(11) NOT NULL AUTO_INCREMENT,
        `citizenid` varchar(80) DEFAULT NULL,
        `account_name` varchar(50) DEFAULT NULL,
        `account_balance` int(11) NOT NULL DEFAULT 0,
        `account_type` enum('shared','job','gang') NOT NULL,
        `users` longtext DEFAULT '[]',
        PRIMARY KEY (`id`),
        UNIQUE KEY `account_name` (`account_name`)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci]],
    [[CREATE TABLE IF NOT EXISTS `bank_statements` (
        `id` int(11) NOT NULL AUTO_INCREMENT,
        `citizenid` varchar(80) DEFAULT NULL,
        `account_name` varchar(50) DEFAULT 'checking',
        `amount` int(11) DEFAULT NULL,
        `reason` varchar(50) DEFAULT NULL,
        `statement_type` enum('deposit','withdraw') DEFAULT NULL,
        `date` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
        PRIMARY KEY (`id`),
        KEY `citizenid` (`citizenid`),
        KEY `idx_bank_statements_citizenid_date` (`citizenid`, `date`),
        KEY `idx_bank_statements_account_date` (`account_name`, `date`)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci]],
    [[CREATE TABLE IF NOT EXISTS `bank_cards` (
        `id` bigint NOT NULL AUTO_INCREMENT,
        `citizenid` varchar(80) NOT NULL,
        `card_number` varchar(32) NOT NULL,
        `pin_hash` char(64) NOT NULL,
        `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
        PRIMARY KEY (`id`),
        UNIQUE KEY `card_number` (`card_number`),
        KEY `citizenid` (`citizenid`)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci]],
    [[CREATE TABLE IF NOT EXISTS `od_banking_schema_migrations` (
        `version` varchar(32) NOT NULL,
        `applied_at` timestamp NOT NULL DEFAULT current_timestamp(),
        PRIMARY KEY (`version`)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci]]
}

local function query(sql, parameters)
    return MySQL.query.await(sql, parameters or {})
end

local function getCurrentDatabase()
    local row = MySQL.single.await('SELECT DATABASE() AS database_name')
    return row and row.database_name
end

local function columnInfo(tableName, columnName)
    return MySQL.single.await([[
        SELECT DATA_TYPE AS data_type,
               CHARACTER_MAXIMUM_LENGTH AS max_length,
               IS_NULLABLE AS is_nullable
        FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = ?
        LIMIT 1
    ]], { tableName, columnName })
end

local function ensureIdentifierColumn(tableName, identifierLength, nullable)
    local info = columnInfo(tableName, 'citizenid')
    local nullDefinition = nullable and 'DEFAULT NULL' or 'NOT NULL'
    if not info then
        query(('ALTER TABLE `%s` ADD COLUMN `citizenid` varchar(%d) %s'):format(tableName, identifierLength, nullDefinition))
        return
    end

    local currentLength = tonumber(info.max_length) or 0
    if info.data_type ~= 'varchar' or currentLength < identifierLength then
        query(('ALTER TABLE `%s` MODIFY COLUMN `citizenid` varchar(%d) %s'):format(tableName, identifierLength, nullDefinition))
        print(('^2[od_banking] Updated %s.citizenid to varchar(%d).^0'):format(tableName, identifierLength))
    end
end

local function indexExists(tableName, indexName)
    local row = MySQL.single.await([[
        SELECT COUNT(*) AS total
        FROM information_schema.STATISTICS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND INDEX_NAME = ?
    ]], { tableName, indexName })
    return (tonumber(row and row.total) or 0) > 0
end

local function ensureIndex(tableName, indexName, columns, unique)
    if indexExists(tableName, indexName) then return end

    if unique then
        local duplicates = MySQL.single.await(
            ('SELECT COUNT(*) AS total FROM (SELECT `%s` FROM `%s` WHERE `%s` IS NOT NULL GROUP BY `%s` HAVING COUNT(*) > 1) AS duplicates_found')
                :format(columns, tableName, columns, columns)
        )
        if (tonumber(duplicates and duplicates.total) or 0) > 0 then
            print(('^3[od_banking] Cannot create unique index %s on %s: duplicate values already exist. Existing data was left untouched.^0')
                :format(indexName, tableName))
            return
        end
    end

    local indexType = unique and 'UNIQUE INDEX' or 'INDEX'
    query(('ALTER TABLE `%s` ADD %s `%s` (%s)'):format(tableName, indexType, indexName, columns))
    print(('^2[od_banking] Created missing index %s on %s.^0'):format(indexName, tableName))
end

function Database.ensure()
    local databaseConfig = Config.Database or {}
    if databaseConfig.AutoMigrate == false then
        print('^3[od_banking] Automatic schema setup is disabled by Config.Database.AutoMigrate.^0')
        return true
    end

    local databaseName = getCurrentDatabase()
    assert(databaseName and databaseName ~= '', 'No database selected by oxmysql. Check your connection string.')

    for _, statement in ipairs(REQUIRED_TABLES) do
        query(statement)
    end

    -- Safe upgrades for databases created by older qb-banking releases.
    local identifierLength = math.max(80, math.min(255, math.floor(tonumber(databaseConfig.IdentifierLength) or 80)))
    ensureIdentifierColumn('bank_accounts', identifierLength, true)
    ensureIdentifierColumn('bank_statements', identifierLength, true)
    ensureIdentifierColumn('bank_cards', identifierLength, false)
    if databaseConfig.EnsureIndexes ~= false then
        ensureIndex('bank_accounts', 'account_name', 'account_name', true)
        ensureIndex('bank_statements', 'idx_bank_statements_citizenid_date', 'citizenid, date', false)
        ensureIndex('bank_statements', 'idx_bank_statements_account_date', 'account_name, date', false)
        ensureIndex('bank_cards', 'card_number', 'card_number', true)
        ensureIndex('bank_cards', 'citizenid', 'citizenid', false)
    end

    query('INSERT IGNORE INTO od_banking_schema_migrations (version) VALUES (?)', { SCHEMA_VERSION })

    print(('^2[od_banking] Database schema ready (%s, schema %s). Missing tables/indexes were created automatically; existing records were preserved.^0')
        :format(databaseName, SCHEMA_VERSION))
    return true
end
