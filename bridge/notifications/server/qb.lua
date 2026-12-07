-- QB-Core server notification provider.
Banking = Banking or {}
Banking.Framework = Banking.Framework or {}
local Framework = Banking.Framework
if Framework.name ~= 'qb' then return end

function Framework.notify(source, message, kind)
    TriggerClientEvent('QBCore:Notify', source, message, kind or 'primary')
end
