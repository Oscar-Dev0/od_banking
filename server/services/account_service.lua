Banking.Services = Banking.Services or {}

local AccountService = {}
AccountService.__index = AccountService

function AccountService.new(dependencies)
    return setmetatable({
        repository = dependencies.accounts,
        framework = dependencies.framework,
        jobAccounts = dependencies.jobAccounts,
        state = Banking.State
    }, AccountService)
end

function AccountService:ensureFrameworkAccounts(playerData)
    local job = playerData.job or {}
    local gang = playerData.gang or {}

    if Config.JobAccounts and Config.JobAccounts.Enabled ~= false and job.name and job.name ~= 'unemployed' and job.name ~= 'none' then
        self.jobAccounts:ensureJobAccount(job.name, Config.JobAccounts.InitialBalance or 0)
    end
    if gang.name and gang.name ~= 'unemployed' and gang.name ~= 'none' and not self.repository.get(gang.name) then
        self.repository.create(nil, gang.name, 0, 'gang', '[]')
    end
end

function AccountService:getVisibleAccounts(identifier, playerData, player)
    self:ensureFrameworkAccounts(playerData)
    local visible, statements = {}, {}

    visible[#visible + 1] = {
        account_name = 'checking',
        account_type = 'checking',
        account_balance = self.framework.getMoney(player, 'bank')
    }
    statements.checking = Banking.GetStatements(identifier, 'checking')

    for name, account in pairs(self.state.accounts) do
        if Banking.CanAccessAccount(playerData, identifier, account) then
            visible[#visible + 1] = account
            statements[name] = Banking.GetStatements(identifier, name)
        end
    end

    return visible, statements
end

function AccountService:createPlayerAccount(source, name, balance, users)
    local player, identifier = Banking.GetPlayer(source)
    if not player or not identifier then return false end
    if not Banking.IsValidAccountName(name) or self.repository.get(name) then return false end
    return self.repository.create(identifier, name, balance, 'shared', users or '[]')
end

function AccountService:createJobAccount(name, balance)
    if self.repository.get(name) then return false end
    return self.repository.create(nil, name, tonumber(balance) or 0, 'job', '[]')
end

function AccountService:createGangAccount(name, balance)
    if self.repository.get(name) then return false end
    return self.repository.create(nil, name, tonumber(balance) or 0, 'gang', '[]')
end

function AccountService:getAccount(name)
    return self.repository.get(name)
end

function AccountService:getBalance(name)
    local account = self.repository.get(name)
    return account and (tonumber(account.account_balance) or 0) or 0
end

function AccountService:getJobBalance(name)
    if type(name) ~= 'string' or not Banking.IsValidAccountName(name) then return nil, 'invalid_job_name' end
    if not self.state.ready then return nil, 'banking_not_ready' end

    local existing = self.repository.refresh(name)
    if existing then
        if existing.account_type ~= 'job' then return nil, 'account_name_conflict' end
        return tonumber(existing.account_balance) or 0
    end

    if not Config.JobAccounts or Config.JobAccounts.Enabled == false then
        return nil, 'job_accounts_disabled'
    end

    local jobs, jobsError = self.jobAccounts.framework.getJobs()
    if type(jobs) ~= 'table' then return nil, jobsError or 'framework_jobs_unavailable' end

    local registered = false
    for key, definition in pairs(jobs) do
        if key == name or (type(definition) == 'table' and definition.name == name) then
            registered = true
            break
        end
    end
    if not registered then return nil, 'job_not_found' end

    local ok, reason, account = self.jobAccounts:ensureJobAccount(name, Config.JobAccounts.InitialBalance or 0)
    if not ok then return nil, reason end
    return tonumber(account and account.account_balance) or 0
end

function AccountService:rename(source, oldName, newName)
    local _, identifier = Banking.GetPlayer(source)
    local account = self.repository.get(oldName)
    if not identifier or not Banking.CanManageAccount(account, identifier) then return false, 'access' end
    if not Banking.IsValidAccountName(newName) then return false, 'name' end
    if oldName ~= newName and self.repository.get(newName) then return false, 'duplicate' end
    return self.repository.rename(oldName, newName, identifier), 'rename'
end

function AccountService:delete(source, name)
    local _, identifier = Banking.GetPlayer(source)
    local account = self.repository.get(name)
    if not identifier or not Banking.CanManageAccount(account, identifier) then return false, 'access' end
    return self.repository.delete(name, identifier), 'delete'
end

function AccountService:addUser(source, name, userIdentifier)
    local _, identifier = Banking.GetPlayer(source)
    local account = self.repository.get(name)
    if not identifier or not Banking.CanManageAccount(account, identifier) then return false, 'access' end
    if type(userIdentifier) ~= 'string' or #userIdentifier < 3 or #userIdentifier > 80 then return false, 'noUser' end

    local users = Banking.GetAccountUsers(account)
    for _, current in ipairs(users) do
        if current == userIdentifier then return false, 'user' end
    end
    users[#users + 1] = userIdentifier
    return self.repository.updateUsers(name, identifier, json.encode(users)), 'userAdd'
end

function AccountService:removeUser(source, name, userIdentifier)
    local _, identifier = Banking.GetPlayer(source)
    local account = self.repository.get(name)
    if not identifier or not Banking.CanManageAccount(account, identifier) then return false, 'access' end

    local users, found = Banking.GetAccountUsers(account), false
    for index = #users, 1, -1 do
        if users[index] == userIdentifier then
            table.remove(users, index)
            found = true
            break
        end
    end
    if not found then return false, 'noUser' end
    return self.repository.updateUsers(name, identifier, json.encode(users)), 'userRemove'
end

Banking.Services.accounts = AccountService.new({
    accounts = Banking.Repositories.accounts,
    framework = Banking.Framework,
    jobAccounts = Banking.Services.jobAccounts
})
