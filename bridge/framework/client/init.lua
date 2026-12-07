-- Framework selector/bootstrap (client-only).
-- Provider implementations live in qb.lua, qbx.lua and esx.lua.
Banking = Banking or {}
Banking.Client = Banking.Client or {}
local Client = Banking.Client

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

Client.framework = requested
Client.core = nil

if requested == 'unknown' then
    print('^1[od_banking] No supported client framework detected. Set Config.Framework to qb, qbx or esx.^0')
end
