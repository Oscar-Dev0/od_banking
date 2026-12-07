-- QB-Core server provider.
Banking = Banking or {}
Banking.Framework = Banking.Framework or {}
local Framework = Banking.Framework
if Framework.name ~= 'qb' then return end
Framework.providerLoaded = true

local ok, core = pcall(function() return exports['qb-core']:GetCoreObject() end)
if ok and type(core) == 'table' then Framework.core = core end

function Framework.getJobs()
    if Framework.core and Framework.core.Shared and type(Framework.core.Shared.Jobs) == 'table' then
        return Framework.core.Shared.Jobs
    end
    local success, jobs = pcall(function() return exports['qb-core']:GetShared('Jobs') end)
    if success and type(jobs) == 'table' then return jobs end
    return nil, 'QB-Core Shared.Jobs registry is unavailable'
end

function Framework.getPlayer(source)
    if Framework.core and Framework.core.Functions and Framework.core.Functions.GetPlayer then
        return Framework.core.Functions.GetPlayer(source)
    end
    return nil
end

function Framework.getIdentifier(player)
    if not player then return nil end
    local data = player.PlayerData or {}
    return data.citizenid or data.license or player.identifier
end

function Framework.getPlayerByIdentifier(identifier)
    if not identifier then return nil end
    if Framework.core and Framework.core.Functions and Framework.core.Functions.GetPlayerByCitizenId then
        local player = Framework.core.Functions.GetPlayerByCitizenId(identifier)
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
    local data = player.PlayerData or {}
    if data.source then return tonumber(data.source) end
    if player.source then return tonumber(player.source) end
    for _, playerId in ipairs(GetPlayers()) do
        local source = tonumber(playerId)
        if Framework.getPlayer(source) == player then return source end
    end
    return nil
end

function Framework.getMoney(player, account)
    local money = player and player.PlayerData and player.PlayerData.money
    return tonumber(money and money[account]) or 0
end

function Framework.removeMoney(player, account, amount, reason)
    if not player or not tonumber(amount) or amount <= 0 then return false end
    local functions = player.Functions
    if not functions or type(functions.RemoveMoney) ~= 'function' then return false end
    return functions.RemoveMoney(account, amount, reason or 'od_banking') ~= false
end

function Framework.addMoney(player, account, amount, reason)
    if not player or not tonumber(amount) or amount <= 0 then return false end
    local functions = player.Functions
    if not functions or type(functions.AddMoney) ~= 'function' then return false end
    return functions.AddMoney(account, amount, reason or 'od_banking') ~= false
end

function Framework.getPlayerData(player, source)
    if not player then return nil end
    local data = player.PlayerData or {}
    return {
        source = source or data.source,
        citizenid = data.citizenid or data.license,
        charinfo = data.charinfo or { firstname = GetPlayerName(source or data.source) or 'Player', lastname = '' },
        money = data.money or { cash = 0, bank = 0 },
        job = data.job or { name = 'unemployed', isboss = false },
        gang = data.gang or { name = 'none', isboss = false }
    }
end

function Framework.registerCallback(name, handler, legacyHandler)
    Framework.callbacks[name] = handler
    local functions = Framework.core and Framework.core.Functions
    if functions and type(functions.CreateCallback) == 'function' then
        functions.CreateCallback(name, function(source, cb, data)
            cb((legacyHandler or handler)(source, data))
        end)
    end
end

function Framework.registerUsableItem(itemName, callback)
    local functions = Framework.core and Framework.core.Functions
    if functions and type(functions.CreateUseableItem) == 'function' then
        functions.CreateUseableItem(itemName, callback)
    end
end
