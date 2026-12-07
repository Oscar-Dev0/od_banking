-- ESX client notifications and help-text provider.
Banking = Banking or {}
Banking.Client = Banking.Client or {}
local Client = Banking.Client
if Client.framework ~= 'esx' then return end

function Client.notify(message, kind)
    if Client.core and Client.core.ShowNotification then
        Client.core.ShowNotification(message)
    else
        TriggerEvent('esx:showNotification', message)
    end
end

function Client.showHelp(message)
    if lib and lib.showTextUI then
        lib.showTextUI(message, { position = 'left' })
    elseif Client.core and Client.core.ShowHelpNotification then
        Client.core.ShowHelpNotification(message)
    else
        BeginTextCommandDisplayHelp('STRING')
        AddTextComponentSubstringPlayerName(message)
        EndTextCommandDisplayHelp(0, false, true, -1)
    end
end

function Client.hideHelp()
    if lib and lib.hideTextUI then
        lib.hideTextUI()
    elseif Client.core and Client.core.HideUI then
        Client.core.HideUI()
    else
        ClearAllHelpMessages()
    end
end
