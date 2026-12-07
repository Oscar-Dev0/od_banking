-- QB-Core client notifications and help-text provider.
Banking = Banking or {}
Banking.Client = Banking.Client or {}
local Client = Banking.Client
if Client.framework ~= 'qb' then return end

function Client.notify(message, kind)
    if Client.core and Client.core.Functions and Client.core.Functions.Notify then
        Client.core.Functions.Notify(message, kind or 'primary')
    else
        TriggerEvent('QBCore:Notify', message, kind or 'primary')
    end
end

function Client.showHelp(message)
    if lib and lib.showTextUI then
        lib.showTextUI(message, { position = 'left' })
    elseif Client.core and Client.core.Functions and Client.core.Functions.DrawText then
        Client.core.Functions.DrawText(message, 'left')
    else
        BeginTextCommandDisplayHelp('STRING')
        AddTextComponentSubstringPlayerName(message)
        EndTextCommandDisplayHelp(0, false, true, -1)
    end
end

function Client.hideHelp()
    if lib and lib.hideTextUI then
        lib.hideTextUI()
    elseif Client.core and Client.core.Functions and Client.core.Functions.HideText then
        Client.core.Functions.HideText()
    else
        ClearAllHelpMessages()
    end
end
