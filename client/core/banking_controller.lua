Banking = Banking or {}
Banking.Controllers = Banking.Controllers or {}

local BankingClientController = {}
BankingClientController.__index = BankingClientController

function BankingClientController.new(dependencies)
    return setmetatable({
        client = dependencies.client,
        config = dependencies.config,
        activeBankZones = 0,
        blips = {}
    }, BankingClientController)
end

function BankingClientController:openBank()
    self.client.call('qb-banking:server:openBank', {}, function(data)
        if not data or not data.playerData then
            self.client.notify(Banking.Translate('error', 'unavailable'), 'error')
            return
        end
        SetNuiFocus(true, true)
        SendNUIMessage({
            action = 'openBank',
            accounts = data.accounts or {},
            statements = data.statements or {},
            playerData = data.playerData
        })
    end)
end

function BankingClientController:openATM()
    self.client.call('qb-banking:server:openATM', {}, function(data)
        if not data or data.success ~= true then
            self.client.notify((data and data.message) or Banking.Translate('error', 'card'), 'error')
            return
        end
        SetNuiFocus(true, true)
        SendNUIMessage({ action = 'openATM' })
    end)
end

function BankingClientController:setupBlips()
    for _, coords in ipairs(self.config.locations) do
        local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
        SetBlipSprite(blip, self.config.blipInfo.sprite)
        SetBlipDisplay(blip, 4)
        SetBlipScale(blip, self.config.blipInfo.scale)
        SetBlipColour(blip, self.config.blipInfo.color)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(tostring(self.config.blipInfo.name))
        EndTextCommandSetBlipName(blip)
        self.blips[#self.blips + 1] = blip
    end
end

function BankingClientController:setupTargets()
    if not self.config.useTarget then return false end
    local allAdded = true
    for index, coords in ipairs(self.config.locations) do
        local added = self.client.addBankTarget(index, coords, function() self:openBank() end)
        if not added then allAdded = false end
    end
    return allAdded
end

function BankingClientController:setupLibZones()
    if not lib or not lib.zones or not lib.zones.sphere then return false end

    self.activeBankZones = 0
    for index, coords in ipairs(self.config.locations) do
        lib.zones.sphere({
            coords = coords,
            radius = self.config.InteractionDistance or 2.0,
            debug = false,
            onEnter = function()
                self.activeBankZones = self.activeBankZones + 1
                if self.activeBankZones == 1 then
                    self.client.showHelp(self.config.InteractionText or '[E] Open Bank')
                end
            end,
            onExit = function()
                self.activeBankZones = math.max(0, self.activeBankZones - 1)
                if self.activeBankZones == 0 then self.client.hideHelp() end
            end
        })
    end

    RegisterCommand('+qb_banking_open', function()
        if self.activeBankZones > 0 then self:openBank() end
    end, false)
    RegisterCommand('-qb_banking_open', function() end, false)
    RegisterKeyMapping(
        '+qb_banking_open',
        'Open bank',
        'keyboard',
        self.config.InteractionKeyMapping or 'E'
    )
    return true
end

local Controller = BankingClientController.new({ client = Banking.Client, config = Config })
Banking.Controllers.client = Controller
Controller:setupBlips()
local targetsReady = Controller:setupTargets()
if not targetsReady and not Controller:setupLibZones() then
    print('^1[od_banking] No supported target or ox_lib zone API found; bank interactions are unavailable.^0')
end

RegisterNetEvent(Banking.Events.useCard, function()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    for _, model in ipairs(Config.atmModels) do
        local object = GetClosestObjectOfType(coords.x, coords.y, coords.z, 1.5, joaat(model), false, false, false)
        if object and object ~= 0 then
            Controller:openATM()
            return
        end
    end
    Banking.Client.notify('You must be near an ATM.', 'error')
end)
