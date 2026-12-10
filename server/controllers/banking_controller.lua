Banking.Controllers = Banking.Controllers or {}

local BankingController = {}
BankingController.__index = BankingController

function BankingController.new(dependencies)
    return setmetatable({
        framework = dependencies.framework,
        accounts = dependencies.accounts,
        statements = dependencies.statements,
        cards = dependencies.cards,
        accountService = dependencies.accountService,
        transactions = dependencies.transactions
    }, BankingController)
end

function BankingController:response(success, key)
    return { success = success, message = Banking.Translate(success and 'success' or 'error', key) }
end

function BankingController:openBank(source)
    if not Banking.State.ready then return {}, {}, nil end
    local player, identifier = Banking.GetPlayer(source)
    if not player or not identifier then return {}, {}, nil end
    local playerData = Banking.GetPlayerData(player, source)
    local accounts, statements = self.accountService:getVisibleAccounts(identifier, playerData, player)
    return accounts, statements, playerData
end

function BankingController:openATM(source)
    local player, identifier = Banking.GetPlayer(source)
    if not player or not identifier then return nil end

    -- Card PINs stay on the server. The UI only learns whether a card exists.
    local cards = self.framework.getBankCards(source)
    if not cards or #cards == 0 then return nil end

    local playerData = Banking.GetPlayerData(player, source)
    local accounts = {{
        account_name = 'checking',
        account_type = 'checking',
        account_balance = self.framework.getMoney(player, 'bank')
    }}
    return accounts, playerData
end

function BankingController:verifyCardPin(source, data)
    local player, identifier = Banking.GetPlayer(source)
    if not player or not identifier then return self:response(false, 'error') end

    data = type(data) == 'table' and data or {}
    local pin = tonumber(data.pin)
    if not pin or pin < 1000 or pin > 9999 or pin % 1 ~= 0 then
        return self:response(false, 'pin')
    end

    local cards = self.framework.getBankCards(source)
    if not cards or #cards == 0 then return self:response(false, 'card') end

    local now = os.time()
    local attempts = Banking.State.cardPinAttempts[identifier] or { count = 0, lockedUntil = 0 }
    if attempts.lockedUntil and attempts.lockedUntil > now then
        return self:response(false, 'pinLocked')
    end
    if attempts.lockedUntil and attempts.lockedUntil > 0 and attempts.lockedUntil <= now then
        attempts = { count = 0, lockedUntil = 0 }
    end

    local valid = false
    for _, card in ipairs(cards) do
        if card.legacyPin and tonumber(card.legacyPin) == pin then
            valid = true
            break
        end
        if card.cardNumber and self.cards.verify(identifier, card.cardNumber, pin) then
            valid = true
            break
        end
        if card.accountOnly and self.cards.verifyAny(identifier, pin) then
            valid = true
            break
        end
    end

    if not valid then
        attempts.count = (attempts.count or 0) + 1
        if attempts.count >= math.max(1, tonumber(Config.maxPinAttempts) or 5) then
            attempts.lockedUntil = now + math.max(1, tonumber(Config.pinLockSeconds) or 300)
        end
        Banking.State.cardPinAttempts[identifier] = attempts
        return self:response(false, attempts.lockedUntil > now and 'pinLocked' or 'pin')
    end

    Banking.State.cardPinAttempts[identifier] = nil
    local accounts, playerData = self:openATM(source)
    if not accounts then return self:response(false, 'card') end
    return {
        success = true,
        accounts = accounts,
        playerData = playerData
    }
end

function BankingController:registerCallbacks()
    local framework = self.framework

    framework.registerCallback('qb-banking:server:openBank', function(source)
        local accounts, statements, playerData = self:openBank(source)
        return { accounts = accounts, statements = statements, playerData = playerData }
    end, function(source)
        return self:openBank(source)
    end)

    framework.registerCallback('qb-banking:server:openATM', function(source)
        local accounts = self:openATM(source)
        if not accounts then return self:response(false, 'card') end
        return { success = true }
    end, function(source)
        -- Legacy callback shape without exposing card PINs to external clients.
        return self:openATM(source)
    end)
    framework.registerCallback('qb-banking:server:verifyCardPin', function(source, data)
        return self:verifyCardPin(source, data)
    end)

    framework.registerCallback('qb-banking:server:withdraw', function(source, data) return self.transactions:withdraw(source, data) end)
    framework.registerCallback('qb-banking:server:deposit', function(source, data) return self.transactions:deposit(source, data) end)
    framework.registerCallback('qb-banking:server:internalTransfer', function(source, data) return self.transactions:internalTransfer(source, data) end)
    framework.registerCallback('qb-banking:server:externalTransfer', function(source, data) return self.transactions:externalTransfer(source, data) end)
    framework.registerCallback('qb-banking:server:openAccount', function(source, data) return self.transactions:openSharedAccount(source, data) end)

    framework.registerCallback('qb-banking:server:orderCard', function(source, data)
        local player, identifier = Banking.GetPlayer(source)
        if not player or not identifier then return self:response(false, 'error') end
        data = type(data) == 'table' and data or {}
        local pin = tonumber(data.pin)
        if not pin or pin < 1000 or pin > 9999 or pin % 1 ~= 0 then return self:response(false, 'pin') end

        local price = math.max(0, tonumber(Config.cardPrice) or 0)
        if price > 0 then
            if framework.getMoney(player, 'bank') < price then return self:response(false, 'money') end
            if not framework.removeMoney(player, 'bank', price, 'Bank card purchase') then return self:response(false, 'money') end
        end

        local function refund()
            if price > 0 then
                local ok, refunded = pcall(framework.addMoney, player, 'bank', price, 'Bank card refund')
                if not ok or not refunded then
                    print(('[od_banking] Failed to refund bank card purchase for %s'):format(tostring(identifier)))
                end
            end
        end

        local playerData = Banking.GetPlayerData(player, source)
        local digits = { tostring(math.random(4, 9)) }
        for index = 2, 16 do digits[index] = tostring(math.random(0, 9)) end
        local cardNumber = table.concat(digits)
        local info = {
            citizenid = identifier,
            name = ((playerData.charinfo and playerData.charinfo.firstname) or '') .. ' ' .. ((playerData.charinfo and playerData.charinfo.lastname) or ''),
            cardNumber = cardNumber
        }

        local stored = false
        local storeOk, storeResult = pcall(function()
            return self.cards.create(identifier, cardNumber, pin)
        end)
        stored = storeOk and storeResult == true
        if not stored then
            refund()
            return self:response(false, 'error')
        end

        local addOk, added = pcall(function()
            return framework.addItem(source, Config.cardItem, 1, info)
        end)
        if not addOk or not added then
            pcall(self.cards.delete, cardNumber)
            refund()
            return self:response(false, 'error')
        end

        return self:response(true, 'card')
    end)

    framework.registerCallback('qb-banking:server:renameAccount', function(source, data)
        local ok, reason = self.accountService:rename(source, data and data.oldName, data and data.newName)
        return self:response(ok, ok and 'rename' or reason or 'error')
    end)
    framework.registerCallback('qb-banking:server:deleteAccount', function(source, data)
        local ok, reason = self.accountService:delete(source, data and data.accountName)
        return self:response(ok, ok and 'delete' or reason or 'error')
    end)
    framework.registerCallback('qb-banking:server:addUser', function(source, data)
        local ok, reason = self.accountService:addUser(source, data and data.accountName, data and data.userName)
        return self:response(ok, ok and 'userAdd' or reason or 'error')
    end)
    framework.registerCallback('qb-banking:server:removeUser', function(source, data)
        local ok, reason = self.accountService:removeUser(source, data and data.accountName, data and data.userName)
        return self:response(ok, ok and 'userRemove' or reason or 'error')
    end)
end

Banking.Controllers.banking = BankingController.new({
    framework = Banking.Framework,
    accounts = Banking.Repositories.accounts,
    statements = Banking.Repositories.statements,
    cards = Banking.Repositories.cards,
    accountService = Banking.Services.accounts,
    transactions = Banking.Services.transactions
})
local Controller = Banking.Controllers.banking
Controller:registerCallbacks()

-- Public compatibility exports used by other resources.
local function CreatePlayerAccount(source, name, balance, users)
    return Controller.accountService:createPlayerAccount(source, name, tonumber(balance) or 0, users) ~= false
end
local function CreateJobAccount(name, balance) return Controller.accountService:createJobAccount(name, balance) ~= false end
local function CreateGangAccount(name, balance) return Controller.accountService:createGangAccount(name, balance) ~= false end
local function CreateBankStatement(source, account, amount, reason, kind, accountType)
    local _, identifier = Banking.GetPlayer(source)
    if not identifier then return false end
    if accountType == 'player' then account = 'checking' end
    return Controller.statements.create(identifier, account, tonumber(amount) or 0, reason or 'External transaction', kind or 'deposit')
end

-- Bossmenu society cash deposits use the regular OD Banking deposit flow so
-- cash validation, account permissions, statements and rollback stay aligned.
local function DepositJobMoney(source, jobName, amount, reason)
    if not Banking.State.ready or type(jobName) ~= 'string' then
        return { success = false, error = 'unavailable' }
    end
    local player, identifier = Banking.GetPlayer(source)
    local playerData = player and Banking.GetPlayerData(player, source)
    if not playerData or not playerData.job or playerData.job.name ~= jobName or playerData.job.isboss ~= true then
        return { success = false, error = 'access' }
    end
    local account = Controller.accountService:getJobBalance(jobName)
    if not identifier or account == nil then return { success = false, error = 'account' } end
    return Controller.transactions:deposit(source, {
        accountName = jobName,
        amount = amount,
        reason = Banking.NormalizeReason(reason, 'Bossmenu society deposit')
    })
end

-- Pays an online employee from a job account and records both sides in
-- bank_statements: a society withdrawal and a checking deposit for the worker.
local function PayJobEmployee(source, jobName, targetIdentifier, amount, reason)
    if not Banking.State.ready or type(jobName) ~= 'string'
        or type(targetIdentifier) ~= 'string' or targetIdentifier == '' then
        return { success = false, error = 'unavailable' }
    end

    amount = Banking.IsValidAmount(amount)
    if not amount then return { success = false, error = 'amount' } end

    local manager, managerIdentifier = Banking.GetPlayer(source)
    local managerData = manager and Banking.GetPlayerData(manager, source)
    if not managerIdentifier or not managerData or not managerData.job
        or managerData.job.name ~= jobName or managerData.job.isboss ~= true then
        return { success = false, error = 'access' }
    end

    local target = Banking.Framework.getPlayerByIdentifier(targetIdentifier)
    if not target then return { success = false, error = 'player' } end
    local targetSource = Banking.Framework.getSource(target)
    local targetData = Banking.GetPlayerData(target, targetSource)
    if not targetData or targetData.citizenid ~= targetIdentifier
        or not targetData.job or targetData.job.name ~= jobName then
        return { success = false, error = 'player' }
    end

    local balance, balanceError = Controller.accountService:getJobBalance(jobName)
    if balance == nil then return { success = false, error = balanceError or 'account' } end
    if balance < amount then return { success = false, error = 'money' } end

    local note = Banking.NormalizeReason(reason, 'Empleado')
    local statementReason = Banking.NormalizeReason(('Pago %s: %s'):format(jobName, note), 'Pago de sociedad')
    if not Controller.accounts.adjust(jobName, amount, 'withdraw') then
        return { success = false, error = 'money' }
    end

    if not Banking.Framework.addMoney(target, 'bank', amount, statementReason) then
        Controller.accounts.adjust(jobName, amount, 'deposit')
        return { success = false, error = 'error' }
    end

    local societyRecorded, societyStatementId = Controller.statements.create(
        managerIdentifier, jobName, amount, statementReason, 'withdraw'
    )
    local employeeRecorded, employeeStatementId = Controller.statements.create(
        targetIdentifier, 'checking', amount, statementReason, 'deposit'
    )
    if not societyRecorded or not employeeRecorded then
        if societyStatementId then Controller.statements.deleteById(societyStatementId) end
        if employeeStatementId then Controller.statements.deleteById(employeeStatementId) end
        Banking.Framework.removeMoney(target, 'bank', amount, 'Bossmenu payment rollback')
        Controller.accounts.adjust(jobName, amount, 'deposit')
        return { success = false, error = 'error' }
    end

    return { success = true, message = 'Pago enviado y registrado en OD Banking.' }
end

local function AddMoney(accountName, amount, reason)
    amount = Banking.IsValidAmount(amount)
    if not amount or not Controller.accounts.get(accountName) then return false end
    if not Controller.accounts.adjust(accountName, amount, 'deposit') then return false end
    if not Controller.statements.create(nil, accountName, amount, reason or 'External Deposit', 'deposit') then
        Controller.accounts.adjust(accountName, amount, 'withdraw')
        return false
    end
    return true
end
local function RemoveMoney(accountName, amount, reason)
    amount = Banking.IsValidAmount(amount)
    if not amount or not Controller.accounts.get(accountName) then return false end
    if not Controller.accounts.adjust(accountName, amount, 'withdraw') then return false end
    if not Controller.statements.create(nil, accountName, amount, reason or 'External Withdrawal', 'withdraw') then
        Controller.accounts.adjust(accountName, amount, 'deposit')
        return false
    end
    return true
end
local function GetAccount(name) return Controller.accountService:getAccount(name) end
local function GetAccountBalance(name) return Controller.accountService:getBalance(name) end
local function GetJobAccountBalance(name) return Controller.accountService:getJobBalance(name) end

Banking.RegisterCompatibilityExport('CreatePlayerAccount', CreatePlayerAccount)
Banking.RegisterCompatibilityExport('CreateJobAccount', CreateJobAccount)
Banking.RegisterCompatibilityExport('CreateGangAccount', CreateGangAccount)
Banking.RegisterCompatibilityExport('CreateBankStatement', CreateBankStatement)
Banking.RegisterCompatibilityExport('DepositJobMoney', DepositJobMoney)
Banking.RegisterCompatibilityExport('PayJobEmployee', PayJobEmployee)
Banking.RegisterCompatibilityExport('AddMoney', AddMoney)
Banking.RegisterCompatibilityExport('AddGangMoney', AddMoney)
Banking.RegisterCompatibilityExport('RemoveMoney', RemoveMoney)
Banking.RegisterCompatibilityExport('RemoveGangMoney', RemoveMoney)
Banking.RegisterCompatibilityExport('GetAccount', GetAccount)
Banking.RegisterCompatibilityExport('GetGangAccount', GetAccount)
Banking.RegisterCompatibilityExport('GetAccountBalance', GetAccountBalance)
Banking.RegisterCompatibilityExport('GetJobAccountBalance', GetJobAccountBalance)

-- Call this export after registering jobs at runtime in another resource.
Banking.RegisterCompatibilityExport('SyncJobAccounts', function()
    if not Banking.State.ready then return false, 'banking_not_ready' end
    return Banking.Services.jobAccounts:sync()
end)

Controller.framework.registerUsableItem(Config.cardItem, function(source)
    TriggerClientEvent(Banking.Events.useCard, source)
end)
