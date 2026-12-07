-- Framework selector/bootstrap (server-only).
-- Provider implementations live in qb.lua, qbx.lua and esx.lua.
Banking = Banking or {}
Banking.Framework = Banking.Framework or {}
local Framework = Banking.Framework

local function resourceStarted(name)
    return GetResourceState(name) == 'started'
end

local requested = (Config.Framework or 'auto'):lower()
if requested == 'auto' then
    if resourceStarted('qbx_core') then
        requested = 'qbx'
    elseif resourceStarted('qb-core') then
        requested = 'qb'
    elseif resourceStarted('es_extended') then
        requested = 'esx'
    else
        requested = 'unknown'
    end
end

Framework.name = requested
Framework.provider = requested
Framework.callbacks = {}
Framework.core = nil
Framework.ready = false
Framework.providerLoaded = false

-- Safe contract defaults keep the resource from crashing on unsupported or
-- misconfigured frameworks. A selected provider overrides these methods.
function Framework.getJobs() return nil, 'framework provider unavailable' end
function Framework.getPlayer() return nil end
function Framework.getIdentifier() return nil end
function Framework.getPlayerByIdentifier() return nil end
function Framework.getSource() return nil end
function Framework.getMoney() return 0 end
function Framework.removeMoney() return false end
function Framework.addMoney() return false end
function Framework.getPlayerData() return nil end
function Framework.registerCallback(name, handler)
    Framework.callbacks[name] = handler
end
function Framework.registerUsableItem() end
function Framework.notify(source, message, kind)
    TriggerClientEvent('QBCore:Notify', source, message, kind or 'error')
end

CreateThread(function()
    Wait(0)
    if Framework.name == 'unknown' then
        print('^1[od_banking] No supported server framework detected. Set Config.Framework to qb, qbx or esx.^0')
        return
    end
    if not Framework.providerLoaded then
        print(('^1[od_banking] Framework provider "%s" failed to load; banking callbacks remain unavailable.^0'):format(Framework.name))
        return
    end

    Framework.ready = true
    print(('^2[od_banking] Framework provider initialized: %s^0'):format(Framework.name))
    if Framework.name == 'qbx' and not Framework.qbCompatAvailable then
        print('^3[od_banking] qbx_core native provider is active, but qb-core compatibility is unavailable. Enable `setr qbx:enableBridge "true"` to preserve legacy QB-Core integrations.^0')
    end
end)
