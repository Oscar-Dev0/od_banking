-- ESX client provider.
Banking = Banking or {}
Banking.Client = Banking.Client or {}
local Client = Banking.Client
if Client.framework ~= 'esx' then return end

local ok, core = pcall(function()
    return exports['es_extended']:getSharedObject()
end)
if ok and type(core) == 'table' then
    Client.core = core
else
    print('^1[od_banking] Failed to initialize the ESX client provider.^0')
end
