-- Framework-independent internal request/response transport (client-only).
Banking = Banking or {}
Banking.Client = Banking.Client or {}
local Client = Banking.Client

local pending = {}
local sequence = 0

RegisterNetEvent(Banking.Events.response, function(requestId, result)
    local callback = pending[requestId]
    if not callback then return end
    pending[requestId] = nil
    callback(result)
end)

function Client.call(name, data, callback)
    sequence = sequence + 1
    pending[sequence] = callback or function() end
    TriggerServerEvent(Banking.Events.request, sequence, name, data or {})
end
