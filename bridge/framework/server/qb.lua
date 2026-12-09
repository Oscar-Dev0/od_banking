-- QB-Core server provider.
Banking = Banking or {}
Banking.Framework = Banking.Framework or {}
local Framework = Banking.Framework
if Framework.name ~= 'qb' then return end
Framework.providerLoaded = true

local callbacks = {}
local usableItems = {}

local function getCore()
    if GetResourceState('qb-core') ~= 'started' then return nil end
    local ok, core = pcall(function() return exports['qb-core']:GetCoreObject() end)
    if ok and type(core) == 'table' then
        Framework.core = core
        return core
    end
    return nil
end

local function registerCallbacks()
    local core = getCore()
    local functions = core and core.Functions
    if not functions or type(functions.CreateCallback) ~= 'function' then return end

    for name, entry in pairs(callbacks) do
        functions.CreateCallback(name, function(source, cb, data)
            cb((entry.legacyHandler or entry.handler)(source, data))
        end)
    end
end

local function registerUsableItems()
    local core = getCore()
    local functions = core and core.Functions
    if not functions or type(functions.CreateUseableItem) ~= 'function' then return end

    for itemName, callback in pairs(usableItems) do
        functions.CreateUseableItem(itemName, callback)
    end
end

local function refreshCore()
    if not getCore() then return end
    registerCallbacks()
    registerUsableItems()
end

refreshCore()
AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= 'qb-core' then return end
    CreateThread(function()
        -- QB-Core can announce its start before its exports and functions are ready.
        for _ = 1, 40 do
            Wait(250)
            if getCore() then
                registerCallbacks()
                registerUsableItems()
                return
            end
        end
        print('^1[od_banking] QB-Core started but GetCoreObject was unavailable; compatibility callbacks were not registered.^0')
    end)
end)

function Framework.getJobs()
    local core = getCore()
    if core and core.Shared and type(core.Shared.Jobs) == 'table' then
        return core.Shared.Jobs
    end
    local success, jobs = pcall(function() return exports['qb-core']:GetShared('Jobs') end)
    if success and type(jobs) == 'table' then return jobs end
    return nil, 'QB-Core Shared.Jobs registry is unavailable'
end

function Framework.getPlayer(source)
    local core = getCore()
    if core and core.Functions and core.Functions.GetPlayer then
        return core.Functions.GetPlayer(source)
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
    local core = getCore()
    if core and core.Functions and core.Functions.GetPlayerByCitizenId then
        local player = core.Functions.GetPlayerByCitizenId(identifier)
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
    callbacks[name] = { handler = handler, legacyHandler = legacyHandler }
    registerCallbacks()
end

function Framework.registerUsableItem(itemName, callback)
    usableItems[itemName] = callback
    registerUsableItems()
end
