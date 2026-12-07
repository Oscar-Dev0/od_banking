Banking = Banking or {}
Banking.Controllers = Banking.Controllers or {}

local NUIController = {}
NUIController.__index = NUIController

function NUIController.new(dependencies)
    return setmetatable({ client = dependencies.client }, NUIController)
end

function NUIController:callServer(name, data, callback)
    self.client.call('qb-banking:server:' .. name, data, function(result)
        callback(result or { success = false, message = Banking.Translate('error', 'error') })
    end)
end

function NUIController:register()
    RegisterNUICallback('closeApp', function(_, cb)
        SetNuiFocus(false, false)
        cb({ success = true })
    end)

    local callbacks = {
        withdraw = 'withdraw', deposit = 'deposit', verifyCardPin = 'verifyCardPin',
        internalTransfer = 'internalTransfer', externalTransfer = 'externalTransfer',
        orderCard = 'orderCard', openAccount = 'openAccount',
        renameAccount = 'renameAccount', deleteAccount = 'deleteAccount',
        addUser = 'addUser', removeUser = 'removeUser'
    }

    for nuiName, serverName in pairs(callbacks) do
        RegisterNUICallback(nuiName, function(data, cb)
            self:callServer(serverName, data, cb)
        end)
    end

    -- Backwards compatibility with older UI builds.
    RegisterNUICallback('depositMoney', function(data, cb)
        self:callServer('deposit', data, function(result) cb({ status = result }) end)
    end)
end

Banking.Controllers.nui = NUIController.new({ client = Banking.Client })
Banking.Controllers.nui:register()
