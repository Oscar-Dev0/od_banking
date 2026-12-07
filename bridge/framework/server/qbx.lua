-- Qbox server provider. Native qbx_core APIs are preferred; qb-core is used
-- only for the compatibility object and legacy callback registration.
Banking = Banking or {}
Banking.Framework = Banking.Framework or {}
local Framework = Banking.Framework
if Framework.name ~= 'qbx' then return end
Framework.providerLoaded = true

local ok, core = pcall(function() return exports['qb-core']:GetCoreObject() end)
if ok and type(core) == 'table' then
    Framework.core = core
    Framework.qbCompatAvailable = true
else
    Framework.qbCompatAvailable = false
end

function Framework.getJobs()
    local success, jobs = pcall(function() return exports.qbx_core:GetJobs() end)
    if success and type(jobs) == 'table' then return jobs end
    if Framework.core and Framework.core.Shared and type(Framework.core.Shared.Jobs) == 'table' then
        return Framework.core.Shared.Jobs
    end
    return nil, success and 'qbx_core:GetJobs returned an invalid value' or tostring(jobs)
end

function Framework.getPlayer(source)
    local success, player = pcall(function() return exports.qbx_core:GetPlayer(source) end)
    if success and player then return player end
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
    local success, player = pcall(function() return exports.qbx_core:GetPlayerByCitizenId(identifier) end)
    if success and player then return player end
    if Framework.core and Framework.core.Functions and Framework.core.Functions.GetPlayerByCitizenId then
        player = Framework.core.Functions.GetPlayerByCitizenId(identifier)
        if player then return player end
    end
    for _, playerId in ipairs(GetPlayers()) do
        player = Framework.getPlayer(tonumber(playerId))
        if Framework.getIdentifier(player) == identifier then return player end
    end
    return nil
end

function Framework.getSource(player)
    if not player then return nil end
    local identifier = Framework.getIdentifier(player)
    if identifier then
        local success, source = pcall(function() return exports.qbx_core:GetSource(identifier) end)
        if success and tonumber(source) and tonumber(source) > 0 then return tonumber(source) end
    end
    local data = player.PlayerData or {}
    if data.source then return tonumber(data.source) end
    if player.source then return tonumber(player.source) end
    return nil
end

function Framework.getMoney(player, account)
    if not player then return 0 end
    local source = Framework.getSource(player)
    if source then
        local success, amount = pcall(function() return exports.qbx_core:GetMoney(source, account) end)
        if success and type(amount) == 'number' then return amount end
    end
    local money = player.PlayerData and player.PlayerData.money
    return tonumber(money and money[account]) or 0
end

function Framework.removeMoney(player, account, amount, reason)
    if not player or not tonumber(amount) or amount <= 0 then return false end
    local source = Framework.getSource(player)
    if source then
        local success, result = pcall(function()
            return exports.qbx_core:RemoveMoney(source, account, amount, reason or 'od_banking')
        end)
        if success then return result == true end
    end
    local functions = player.Functions
    if functions and type(functions.RemoveMoney) == 'function' then
        return functions.RemoveMoney(account, amount, reason or 'od_banking') ~= false
    end
    return false
end

function Framework.addMoney(player, account, amount, reason)
    if not player or not tonumber(amount) or amount <= 0 then return false end
    local source = Framework.getSource(player)
    if source then
        local success, result = pcall(function()
            return exports.qbx_core:AddMoney(source, account, amount, reason or 'od_banking')
        end)
        if success then return result == true end
    end
    local functions = player.Functions
    if functions and type(functions.AddMoney) == 'function' then
        return functions.AddMoney(account, amount, reason or 'od_banking') ~= false
    end
    return false
end

function Framework.getPlayerData(player, source)
    if not player then return nil end
    local data = player.PlayerData or {}
    return {
        source = source or data.source or Framework.getSource(player),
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
    local success = pcall(function() exports.qbx_core:CreateUseableItem(itemName, callback) end)
    if success then return end
    local functions = Framework.core and Framework.core.Functions
    if functions and type(functions.CreateUseableItem) == 'function' then
        functions.CreateUseableItem(itemName, callback)
    end
end
