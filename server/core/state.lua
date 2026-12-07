Banking = Banking or {}
Banking.State = {
    accounts = {},
    statements = {},
    cardPinAttempts = {},
    ready = false
}

function Banking.GetPlayer(source)
    local player = Banking.Framework.getPlayer(source)
    if not player then return nil, nil end
    return player, Banking.Framework.getIdentifier(player)
end

function Banking.GetPlayerData(player, source)
    return Banking.Framework.getPlayerData(player, source)
end

function Banking.GetAccountUsers(account)
    if not account or type(account.users) ~= 'string' then return {} end
    local ok, users = pcall(json.decode, account.users)
    if not ok or type(users) ~= 'table' then return {} end
    return users
end

function Banking.IsAccountOwner(account, identifier)
    return account and account.citizenid == identifier
end

function Banking.IsAccountUser(account, identifier)
    for _, user in ipairs(Banking.GetAccountUsers(account)) do
        if user == identifier then return true end
    end
    return false
end

function Banking.CanAccessAccount(playerData, identifier, account)
    if not account then return false end
    if account.account_type == 'shared' then
        return Banking.IsAccountOwner(account, identifier) or Banking.IsAccountUser(account, identifier)
    end
    if account.account_type == 'job' then
        return playerData.job and playerData.job.name == account.account_name and playerData.job.isboss == true
    end
    if account.account_type == 'gang' then
        return playerData.gang and playerData.gang.name == account.account_name and playerData.gang.isboss == true
    end
    return false
end

function Banking.CanManageAccount(account, identifier)
    return account and account.account_type == 'shared' and account.citizenid == identifier
end

function Banking.GetNumberOfAccounts(identifier)
    local count = 0
    for _, account in pairs(Banking.State.accounts) do
        if account.citizenid == identifier then count = count + 1 end
    end
    return count
end

function Banking.GetStatements(identifier, accountName)
    if accountName == 'checking' then
        return (Banking.State.statements[identifier] and Banking.State.statements[identifier].checking) or {}
    end
    return Banking.State.statements[accountName] or {}
end

function Banking.CacheStatement(statement, accountType)
    local accountName = statement.account_name or 'checking'
    if accountType == 'player' or accountName == 'checking' then
        local identifier = statement.citizenid
        Banking.State.statements[identifier] = Banking.State.statements[identifier] or {}
        Banking.State.statements[identifier][accountName] = Banking.State.statements[identifier][accountName] or {}
        local list = Banking.State.statements[identifier][accountName]
        list[#list + 1] = statement
    else
        Banking.State.statements[accountName] = Banking.State.statements[accountName] or {}
        local list = Banking.State.statements[accountName]
        list[#list + 1] = statement
    end
end
