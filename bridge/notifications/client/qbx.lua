-- Qbox notifications. The compatibility event is retained for QB resources.
Banking = Banking or {}
Banking.Client = Banking.Client or {}
local Client = Banking.Client
if Client.framework ~= 'qbx' then return end

function Client.notify(message, kind)
    if Client.core and Client.core.Functions and Client.core.Functions.Notify then
        Client.core.Functions.Notify(message, kind or 'primary')
    elseif lib and lib.notify then
        lib.notify({ description = message, type = kind or 'inform' })
    else
        TriggerEvent('QBCore:Notify', message, kind or 'primary')
    end
end

function Client.showHelp(message)
    if lib and lib.showTextUI then
        lib.showTextUI(message, { position = 'left' })
    else
        BeginTextCommandDisplayHelp('STRING')
        AddTextComponentSubstringPlayerName(message)
        EndTextCommandDisplayHelp(0, false, true, -1)
    end
end

function Client.hideHelp()
    if lib and lib.hideTextUI then lib.hideTextUI() else ClearAllHelpMessages() end
end
