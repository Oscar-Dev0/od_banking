Banking.Repositories = Banking.Repositories or {}
local Repository = {}
Banking.Repositories.accounts = Repository

function Repository.loadAll()
    local rows = MySQL.query.await('SELECT * FROM bank_accounts') or {}
    Banking.State.accounts = {}
    for _, account in ipairs(rows) do
        account.account_balance = tonumber(account.account_balance) or 0
        Banking.State.accounts[account.account_name] = account
    end
    return rows
end

function Repository.get(accountName)
    return Banking.State.accounts[accountName]
end

-- Reads the authoritative row for external integrations, refreshing the local
-- cache so direct SQL updates made by compatible resources cannot leave a stale
-- society balance in memory.
function Repository.refresh(accountName)
    local account = MySQL.single.await(
        'SELECT * FROM bank_accounts WHERE account_name = ?',
        { accountName }
    )
    if not account then
        Banking.State.accounts[accountName] = nil
        return nil
    end

    account.account_balance = tonumber(account.account_balance) or 0
    Banking.State.accounts[accountName] = account
    return account
end

function Repository.create(citizenid, accountName, balance, accountType, users)
    local insertId = MySQL.insert.await(
        'INSERT INTO bank_accounts (citizenid, account_name, account_balance, account_type, users) VALUES (?, ?, ?, ?, ?)',
        { citizenid, accountName, balance, accountType, users or '[]' }
    )
    if not insertId then return false end
    local account = MySQL.single.await('SELECT * FROM bank_accounts WHERE account_name = ?', { accountName })
    if not account then return false end
    account.account_balance = tonumber(account.account_balance) or 0
    Banking.State.accounts[accountName] = account
    return account
end

-- Ensures a framework-owned account exists without resetting an existing balance.
-- Returns account, created. Existing rows are never overwritten.
function Repository.ensureFrameworkAccount(accountName, balance, accountType)
    local insertId = MySQL.insert.await(
        'INSERT IGNORE INTO bank_accounts (citizenid, account_name, account_balance, account_type, users) VALUES (NULL, ?, ?, ?, ?)',
        { accountName, balance, accountType, '[]' }
    )

    local account = MySQL.single.await(
        'SELECT * FROM bank_accounts WHERE account_name = ?',
        { accountName }
    )
    if not account then return nil, false end

    account.account_balance = tonumber(account.account_balance) or 0
    Banking.State.accounts[accountName] = account

    local numericInsertId = tonumber(insertId)
    local created = numericInsertId ~= nil and numericInsertId > 0
    return account, created
end

function Repository.adjust(accountName, amount, direction)
    local sql
    local params
    if direction == 'deposit' then
        sql = 'UPDATE bank_accounts SET account_balance = account_balance + ? WHERE account_name = ?'
        params = { amount, accountName }
    else
        sql = 'UPDATE bank_accounts SET account_balance = account_balance - ? WHERE account_name = ? AND account_balance >= ?'
        params = { amount, accountName, amount }
    end
    local affected = MySQL.update.await(sql, params)
    if not affected or affected < 1 then return false end
    local account = Banking.State.accounts[accountName]
    if account then
        account.account_balance = (tonumber(account.account_balance) or 0) + (direction == 'deposit' and amount or -amount)
        if account.account_type == 'job' then
            -- The event carries only the job account name; bossmenu clients
            -- fetch the current balance through their server-authorized callback.
            TriggerClientEvent('od_banking:client:SocietyBalanceChanged', -1, accountName)
        end
    end
    return true
end

function Repository.rename(oldName, newName, citizenid)
    local success = MySQL.transaction.await({
        { query = 'UPDATE bank_accounts SET account_name = ? WHERE account_name = ? AND citizenid = ?', values = { newName, oldName, citizenid } },
        { query = 'UPDATE bank_statements SET account_name = ? WHERE account_name = ?', values = { newName, oldName } }
    })
    if not success then return false end
    local account = Banking.State.accounts[oldName]
    if account then
        Banking.State.accounts[oldName] = nil
        account.account_name = newName
        Banking.State.accounts[newName] = account
    end
    if Banking.State.statements[oldName] then
        Banking.State.statements[newName] = Banking.State.statements[oldName]
        Banking.State.statements[oldName] = nil
    end
    return true
end

function Repository.delete(accountName, citizenid)
    local success = MySQL.transaction.await({
        { query = 'DELETE FROM bank_statements WHERE account_name = ?', values = { accountName } },
        { query = 'DELETE FROM bank_accounts WHERE account_name = ? AND citizenid = ?', values = { accountName, citizenid } }
    })
    if not success then return false end
    Banking.State.accounts[accountName] = nil
    Banking.State.statements[accountName] = nil
    return true
end

function Repository.updateUsers(accountName, citizenid, usersJson)
    local affected = MySQL.update.await(
        'UPDATE bank_accounts SET users = ? WHERE account_name = ? AND citizenid = ?',
        { usersJson, accountName, citizenid }
    )
    if not affected or affected < 1 then return false end
    if Banking.State.accounts[accountName] then Banking.State.accounts[accountName].users = usersJson end
    return true
end
