-- ESX server provider.
Banking = Banking or {}
Banking.Framework = Banking.Framework or {}
local Framework = Banking.Framework
if Framework.name ~= 'esx' then return end
Framework.providerLoaded = true

local ok, shared = pcall(function() return exports['es_extended']:getSharedObject() end)
if ok and type(shared) == 'table' then Framework.core = shared end

function Framework.getJobs()
    if Framework.core and type(Framework.core.GetJobs) == 'function' then
        local success, jobs = pcall(function() return Framework.core.GetJobs() end)
        if success and type(jobs) == 'table' then return jobs end
    end
    if Framework.core and type(Framework.core.Jobs) == 'table' then return Framework.core.Jobs end
    return nil, 'ESX jobs registry is unavailable'
end

function Framework.getPlayer(source)
    if Framework.core and type(Framework.core.GetPlayerFromId) == 'function' then
        return Framework.core.GetPlayerFromId(source)
    end
    return nil
end

function Framework.getIdentifier(player)
    if not player then return nil end
    if type(player.getIdentifier) == 'function' then return player.getIdentifier() end
    return player.identifier
end

function Framework.getPlayerByIdentifier(identifier)
    if not identifier then return nil end
    if Framework.core and type(Framework.core.GetPlayerFromIdentifier) == 'function' then
        local player = Framework.core.GetPlayerFromIdentifier(identifier)
        if player then return player end
    end
    for _, playerId in ipairs(GetPlayers()) do
        local player = Framework.getPlayer(tonumber(playerId))
        if Framework.getIdentifier(player) == identifier then return player end
    end
    return nil
end

function Framework.getSource(player)
    if not player then return nil end
    return tonumber(player.source)
end

function Framework.getMoney(player, account)
    if not player then return 0 end
    if account == 'cash' then
        return tonumber(player.getMoney and player.getMoney()) or 0
    end
    local data = player.getAccount and player.getAccount(account)
    return tonumber(data and data.money) or 0
end

function Framework.removeMoney(player, account, amount, reason)
    if not player or not tonumber(amount) or amount <= 0 then return false end
    if account == 'cash' then
        if type(player.removeMoney) ~= 'function' then return false end
        player.removeMoney(amount, reason or 'od_banking')
    else
        if type(player.removeAccountMoney) ~= 'function' then return false end
        player.removeAccountMoney(account, amount, reason or 'od_banking')
    end
    return true
end

function Framework.addMoney(player, account, amount, reason)
    if not player or not tonumber(amount) or amount <= 0 then return false end
    if account == 'cash' then
        if type(player.addMoney) ~= 'function' then return false end
        player.addMoney(amount, reason or 'od_banking')
    else
        if type(player.addAccountMoney) ~= 'function' then return false end
        player.addAccountMoney(account, amount, reason or 'od_banking')
    end
    return true
end

function Framework.getPlayerData(player, source)
    if not player then return nil end
    local identifier = Framework.getIdentifier(player)
    local name = (type(player.getName) == 'function' and player.getName()) or GetPlayerName(source or player.source) or 'Player'
    local first, last = name:match('^(%S+)%s*(.*)$')
    local job = (type(player.getJob) == 'function' and player.getJob()) or {}
    local grade = tonumber(job.grade) or 0
    local boss = job.grade_name == 'boss' or grade >= (Config.ESXBossGrade or 4)
    return {
        source = source or player.source,
        citizenid = identifier,
        charinfo = { firstname = first or name, lastname = last or '' },
        money = { cash = Framework.getMoney(player, 'cash'), bank = Framework.getMoney(player, 'bank') },
        job = { name = job.name or 'unemployed', isboss = boss, grade = grade },
        gang = { name = 'none', isboss = false }
    }
end

function Framework.registerCallback(name, handler, legacyHandler)
    Framework.callbacks[name] = handler
    if Framework.core and type(Framework.core.RegisterServerCallback) == 'function' then
        Framework.core.RegisterServerCallback(name, function(source, cb, data)
            cb((legacyHandler or handler)(source, data))
        end)
    end
end

function Framework.registerUsableItem(itemName, callback)
    if Framework.core and type(Framework.core.RegisterUsableItem) == 'function' then
        Framework.core.RegisterUsableItem(itemName, callback)
    end
end
