Banking.Repositories = Banking.Repositories or {}
local Repository = {}
Banking.Repositories.statements = Repository

function Repository.loadAll()
    local rows = MySQL.query.await('SELECT * FROM bank_statements ORDER BY id ASC') or {}
    Banking.State.statements = {}
    for _, statement in ipairs(rows) do
        statement.amount = tonumber(statement.amount) or 0
        local accountType = statement.account_name == 'checking' and 'player' or 'shared'
        Banking.CacheStatement(statement, accountType)
    end
    return rows
end

function Repository.create(citizenid, accountName, amount, reason, statementType)
    local insertId = MySQL.insert.await(
        'INSERT INTO bank_statements (citizenid, account_name, amount, reason, statement_type) VALUES (?, ?, ?, ?, ?)',
        { citizenid, accountName, amount, reason, statementType }
    )
    if not insertId then return false end
    Banking.CacheStatement({
        id = insertId,
        citizenid = citizenid,
        account_name = accountName,
        amount = amount,
        reason = reason,
        date = os.time() * 1000,
        statement_type = statementType
    }, accountName == 'checking' and 'player' or 'shared')
    return true, insertId
end

function Repository.deleteById(statementId)
    local affected = MySQL.update.await('DELETE FROM bank_statements WHERE id = ?', { statementId })
    if not affected or affected < 1 then return false end
    for _, accountStatements in pairs(Banking.State.statements) do
        if type(accountStatements) == 'table' then
            for _, list in pairs(accountStatements) do
                if type(list) == 'table' then
                    for index = #list, 1, -1 do
                        if tonumber(list[index].id) == tonumber(statementId) then table.remove(list, index) end
                    end
                end
            end
            for index = #accountStatements, 1, -1 do
                if tonumber(accountStatements[index].id) == tonumber(statementId) then table.remove(accountStatements, index) end
            end
        end
    end
    return true
end

function Repository.getDailyWithdrawals(citizenid)
    local row = MySQL.single.await(
        "SELECT COALESCE(SUM(amount), 0) AS total FROM bank_statements WHERE citizenid = ? AND statement_type = 'withdraw' AND date >= CURDATE() AND date < (CURDATE() + INTERVAL 1 DAY)",
        { citizenid }
    )
    return tonumber(row and row.total) or 0
end
