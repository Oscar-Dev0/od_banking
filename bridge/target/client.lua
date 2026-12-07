-- Target provider (client-only).
Banking = Banking or {}
Banking.Client = Banking.Client or {}
local Client = Banking.Client

local function started(resource)
    return GetResourceState(resource) == 'started'
end

function Client.addBankTarget(index, coords, onSelect)
    local resource = Config.TargetResource or 'qb-target'
    if not started(resource) then return false end

    if resource == 'ox_target' then
        exports.ox_target:addSphereZone({
            coords = coords,
            radius = 1.0,
            debug = false,
            options = {{
                name = ('od_banking_bank_%s'):format(index),
                icon = 'fa-solid fa-building-columns',
                label = 'Open Bank',
                onSelect = onSelect
            }}
        })
        return true
    end

    local ok = pcall(function()
        exports[resource]:AddCircleZone(('bank_%s'):format(index), coords, 1.0, {
            name = ('bank_%s'):format(index), useZ = true, debugPoly = false
        }, {
            options = {{ icon = 'fas fa-university', label = 'Open Bank', action = onSelect }},
            distance = 1.5
        })
    end)
    return ok
end
