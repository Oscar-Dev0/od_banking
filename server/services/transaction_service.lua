Banking.Services = Banking.Services or {}

local TransactionService = {}
TransactionService.__index = TransactionService

function TransactionService.new(dependencies)
    return setmetatable({
        accounts = dependencies.accounts,
        statements = dependencies.statements,
        accountService = dependencies.accountService,
        framework = dependencies.framework
    }, TransactionService)
end

local function result(success, key)
    return {
        success = success,
        message = Banking.Translate(success and 'success' or 'error', key)
    }
end

function TransactionService:validateSource(source)
    local player, identifier = Banking.GetPlayer(source)
    local data = player and Banking.GetPlayerData(player, source)
    if not player or not identifier or not data then return nil end
    return player, identifier, data
end

function TransactionService:canUse(playerData, identifier, accountName)
    if accountName == 'checking' then return true end
    return Banking.CanAccessAccount(playerData, identifier, self.accounts.get(accountName))
end

function TransactionService:checkDailyLimit(identifier, amount)
    if not Config.useDailyLimit then return true end
    return self.statements.getDailyWithdrawals(identifier) + amount <= (Config.dailyLimit or math.huge)
end

function TransactionService:createStatement(source, identifier, accountName, amount, reason, kind)
    return self.statements.create(identifier, accountName, amount, reason, kind)
end

function TransactionService:removeFromAccount(player, accountName, amount, reason)
    if accountName == 'checking' then
        return self.framework.removeMoney(player, 'bank', amount, reason)
    end
    return self.accounts.adjust(accountName, amount, 'withdraw')
end

function TransactionService:addToAccount(player, accountName, amount, reason)
    if accountName == 'checking' then
        return self.framework.addMoney(player, 'bank', amount, reason)
    end
    return self.accounts.adjust(accountName, amount, 'deposit')
end

function TransactionService:withdraw(source, data)
    local player, identifier, playerData = self:validateSource(source)
    if not player then return result(false, 'error') end
    data = type(data) == 'table' and data or {}

    local accountName = data.accountName
    local amount = Banking.IsValidAmount(data.amount)
    if not amount then return result(false, 'amount') end
    if not self:canUse(playerData, identifier, accountName) then return result(false, 'access') end
    if not self:checkDailyLimit(identifier, amount) then return result(false, 'limit') end

    local balance = accountName == 'checking' and self.framework.getMoney(player, 'bank') or self.accountService:getBalance(accountName)
    if balance < amount then return result(false, 'money') end

    local reason = Banking.NormalizeReason(data.reason, 'Bank Withdrawal')
    if not self:removeFromAccount(player, accountName, amount, 'bank withdrawal: ' .. reason) then return result(false, 'money') end
    if not self.framework.addMoney(player, 'cash', amount, 'bank withdrawal: ' .. reason) then
        self:addToAccount(player, accountName, amount, 'bank withdrawal rollback')
        return result(false, 'error')
    end
    if not self:createStatement(source, identifier, accountName, amount, reason, 'withdraw') then
        self.framework.removeMoney(player, 'cash', amount, 'bank statement rollback')
        self:addToAccount(player, accountName, amount, 'bank statement rollback')
        return result(false, 'error')
    end
    return result(true, 'withdraw')
end

function TransactionService:deposit(source, data)
    local player, identifier, playerData = self:validateSource(source)
    if not player then return result(false, 'error') end
    data = type(data) == 'table' and data or {}

    local accountName = data.accountName
    local amount = Banking.IsValidAmount(data.amount)
    if not amount then return result(false, 'amount') end
    if not self:canUse(playerData, identifier, accountName) then return result(false, 'access') end
    if self.framework.getMoney(player, 'cash') < amount then return result(false, 'money') end

    local reason = Banking.NormalizeReason(data.reason, 'Bank Deposit')
    if not self.framework.removeMoney(player, 'cash', amount, 'bank deposit: ' .. reason) then return result(false, 'money') end
    if not self:addToAccount(player, accountName, amount, 'bank deposit: ' .. reason) then
        self.framework.addMoney(player, 'cash', amount, 'bank deposit rollback')
        return result(false, 'error')
    end
    if not self:createStatement(source, identifier, accountName, amount, reason, 'deposit') then
        self:removeFromAccount(player, accountName, amount, 'bank statement rollback')
        self.framework.addMoney(player, 'cash', amount, 'bank statement rollback')
        return result(false, 'error')
    end
    return result(true, 'deposit')
end

function TransactionService:internalTransfer(source, data)
    local player, identifier, playerData = self:validateSource(source)
    if not player then return result(false, 'error') end
    data = type(data) == 'table' and data or {}

    local fromName, toName = data.fromAccountName, data.toAccountName
    local amount = Banking.IsValidAmount(data.amount)
    if not amount then return result(false, 'amount') end
    if not fromName or not toName or fromName == toName then return result(false, 'sameAccount') end
    if not self:canUse(playerData, identifier, fromName) or not self:canUse(playerData, identifier, toName) then return result(false, 'access') end
    if fromName == 'checking' and not self:checkDailyLimit(identifier, amount) then return result(false, 'limit') end

    local sourceBalance = fromName == 'checking' and self.framework.getMoney(player, 'bank') or self.accountService:getBalance(fromName)
    if sourceBalance < amount then return result(false, 'money') end

    local reason = Banking.NormalizeReason(data.reason, 'Internal transfer')
    if not self:removeFromAccount(player, fromName, amount, reason) then return result(false, 'money') end
    if not self:addToAccount(player, toName, amount, reason) then
        self:addToAccount(player, fromName, amount, 'transfer rollback')
        return result(false, 'error')
    end

    local first, firstId = self:createStatement(source, identifier, fromName, amount, reason, 'withdraw')
    local second, secondId = self:createStatement(source, identifier, toName, amount, reason, 'deposit')
    if not first or not second then
        if firstId then self.statements.deleteById(firstId) end
        if secondId then self.statements.deleteById(secondId) end
        self:removeFromAccount(player, toName, amount, 'statement rollback')
        self:addToAccount(player, fromName, amount, 'statement rollback')
        return result(false, 'error')
    end
    return result(true, 'transfer')
end

function TransactionService:externalTransfer(source, data)
    local player, identifier, playerData = self:validateSource(source)
    if not player then return result(false, 'error') end
    data = type(data) == 'table' and data or {}

    local fromName, targetIdentifier = data.fromAccountName, data.toAccountNumber
    local amount = Banking.IsValidAmount(data.amount)
    if not amount then return result(false, 'amount') end
    if type(targetIdentifier) ~= 'string' or targetIdentifier == identifier then return result(false, 'player') end
    if not self:canUse(playerData, identifier, fromName) then return result(false, 'access') end
    if fromName == 'checking' and not self:checkDailyLimit(identifier, amount) then return result(false, 'limit') end

    local target = self.framework.getPlayerByIdentifier(targetIdentifier)
    if not target then return result(false, 'player') end
    local sourceBalance = fromName == 'checking' and self.framework.getMoney(player, 'bank') or self.accountService:getBalance(fromName)
    if sourceBalance < amount then return result(false, 'money') end

    local reason = Banking.NormalizeReason(data.reason, 'External transfer')
    if not self:removeFromAccount(player, fromName, amount, reason) then return result(false, 'money') end
    if not self.framework.addMoney(target, 'bank', amount, reason) then
        self:addToAccount(player, fromName, amount, 'external transfer rollback')
        return result(false, 'error')
    end

    local targetSource = self.framework.getSource(target)
    local first, firstId = self:createStatement(source, identifier, fromName, amount, reason, 'withdraw')
    local second, secondId = targetSource and self:createStatement(targetSource, targetIdentifier, 'checking', amount, reason, 'deposit')
    if not first or not second then
        if firstId then self.statements.deleteById(firstId) end
        if secondId then self.statements.deleteById(secondId) end
        self.framework.removeMoney(target, 'bank', amount, 'external transfer rollback')
        self:addToAccount(player, fromName, amount, 'external transfer rollback')
        return result(false, 'error')
    end
    return result(true, 'transfer')
end

function TransactionService:openSharedAccount(source, data)
    local player, identifier = self:validateSource(source)
    if not player then return result(false, 'error') end
    data = type(data) == 'table' and data or {}

    local name = data.accountName
    local amount = tonumber(data.amount)
    if not Banking.IsValidAccountName(name) then return result(false, 'name') end
    if not amount or amount < 0 or amount % 1 ~= 0 or amount > (Config.maxTransactionAmount or math.huge) then return result(false, 'amount') end
    if Banking.GetNumberOfAccounts(identifier) >= (Config.maxAccounts or 2) then return result(false, 'accounts') end
    if self.accounts.get(name) then return result(false, 'duplicate') end
    if self.framework.getMoney(player, 'bank') < amount then return result(false, 'money') end
    if amount > 0 and not self:checkDailyLimit(identifier, amount) then return result(false, 'limit') end

    if amount > 0 and not self.framework.removeMoney(player, 'bank', amount, 'Opened account ' .. name) then return result(false, 'money') end
    local account = self.accountService:createPlayerAccount(source, name, amount, '[]')
    if not account then
        if amount > 0 then self.framework.addMoney(player, 'bank', amount, 'account creation rollback') end
        return result(false, 'error')
    end

    if amount > 0 then
        local created, statementId = self:createStatement(source, identifier, name, amount, 'Initial deposit', 'deposit')
        local checked, checkingStatementId = self:createStatement(source, identifier, 'checking', amount, 'Initial deposit for ' .. name, 'withdraw')
        if not created or not checked then
            if statementId then self.statements.deleteById(statementId) end
            if checkingStatementId then self.statements.deleteById(checkingStatementId) end
            self.accounts.delete(name, identifier)
            self.framework.addMoney(player, 'bank', amount, 'account creation rollback')
            return result(false, 'error')
        end
    end
    return result(true, 'account')
end

Banking.Services.transactions = TransactionService.new({
    accounts = Banking.Repositories.accounts,
    statements = Banking.Repositories.statements,
    accountService = Banking.Services.accounts,
    framework = Banking.Framework
})
