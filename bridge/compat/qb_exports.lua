-- Register normal exports on od_banking and compatibility exports under the
-- legacy qb-banking namespace. This mirrors Qbox's QB export bridge contract.
Banking = Banking or {}

function Banking.RegisterCompatibilityExport(name, callback)
    assert(type(name) == 'string' and name ~= '', 'export name must be a non-empty string')
    assert(type(callback) == 'function', 'export callback must be a function')

    exports(name, callback)
    AddEventHandler(('__cfx_export_qb-banking_%s'):format(name), function(setCallback)
        setCallback(callback)
    end)
end
