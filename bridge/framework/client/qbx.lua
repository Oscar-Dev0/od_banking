-- Qbox client provider. Legacy QBCore compatibility is supplied by qb-core.
Banking = Banking or {}
Banking.Client = Banking.Client or {}
local Client = Banking.Client
if Client.framework ~= 'qbx' then return end

local ok, core = pcall(function()
    return exports['qb-core']:GetCoreObject()
end)
if ok and type(core) == 'table' then
    Client.core = core
else
    -- Client banking functionality can still use native Qbox events where possible.
    print('^3[od_banking] Qbox QB-Core compatibility object unavailable; native/event fallbacks will be used.^0')
end
