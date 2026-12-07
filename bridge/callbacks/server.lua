-- Framework-independent internal request/response transport (server-only).
Banking = Banking or {}
Banking.Framework = Banking.Framework or {}
local Framework = Banking.Framework

RegisterNetEvent(Banking.Events.request, function(requestId, callbackName, data)
    local playerSource = source
    local handler = Framework.callbacks[callbackName]
    if not handler or type(requestId) ~= 'number' then return end

    local ok, result = pcall(handler, playerSource, data)
    if not ok then
        print(('[od_banking] callback %s failed: %s'):format(callbackName, result))
        result = { success = false, message = Banking.Translate('error', 'error') }
    end
    TriggerClientEvent(Banking.Events.response, playerSource, requestId, result)
end)
