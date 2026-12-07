-- ESX server notification provider.
Banking = Banking or {}
Banking.Framework = Banking.Framework or {}
local Framework = Banking.Framework
if Framework.name ~= 'esx' then return end

function Framework.notify(source, message, _kind)
    TriggerClientEvent('esx:showNotification', source, message)
end
