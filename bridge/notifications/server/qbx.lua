-- Qbox server notification provider.
Banking = Banking or {}
Banking.Framework = Banking.Framework or {}
local Framework = Banking.Framework
if Framework.name ~= 'qbx' then return end

function Framework.notify(source, message, kind)
    local ok = pcall(function()
        exports.qbx_core:Notify(source, message, kind or 'inform')
    end)
    if not ok then
        TriggerClientEvent('QBCore:Notify', source, message, kind or 'primary')
    end
end
