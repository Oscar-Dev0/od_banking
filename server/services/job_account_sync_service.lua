Banking = Banking or {}
Banking.Services = Banking.Services or {}

local JobAccountSyncService = {}
JobAccountSyncService.__index = JobAccountSyncService

function JobAccountSyncService.new(dependencies)
    return setmetatable({
        framework = dependencies.framework,
        repository = dependencies.accounts
    }, JobAccountSyncService)
end

local function buildExcludedSet(config)
    local excluded = {}
    for key, value in pairs(config.ExcludedJobs or {}) do
        local name
        if type(key) == 'number' then
            name = value
        elseif value then
            name = key
        end
        if type(name) == 'string' then
            excluded[name:lower()] = true
        end
    end
    return excluded
end

local function normalizeJobNames(jobs)
    local names = {}
    for key, definition in pairs(jobs) do
        local name
        if type(key) == 'string' then
            -- Framework registries are normally keyed by the canonical job name.
            name = key
        elseif type(definition) == 'table' then
            -- Also accept array-style registries that store the name in each row.
            name = definition.name
        end

        if type(name) == 'string' and name ~= '' then
            names[name] = true
        end
    end

    local result = {}
    for name in pairs(names) do
        result[#result + 1] = name
    end
    table.sort(result)
    return result
end

function JobAccountSyncService:ensureJobAccount(jobName, initialBalance)
    if type(jobName) ~= 'string' or not Banking.IsValidAccountName(jobName) then
        return false, 'invalid_job_name'
    end

    local current = self.repository.get(jobName)
    if current then
        if current.account_type == 'job' then
            return true, false, current
        end
        return false, 'account_name_conflict', current
    end

    local balance = tonumber(initialBalance)
    if not balance or balance < 0 or balance ~= balance then balance = 0 end
    balance = math.floor(math.min(balance, 2147483647))

    local account, created = self.repository.ensureFrameworkAccount(jobName, balance, 'job')
    if not account then
        return false, 'database_error'
    end
    if account.account_type ~= 'job' then
        return false, 'account_name_conflict', account
    end

    return true, created, account
end

function JobAccountSyncService:sync()
    local config = Config.JobAccounts or {}
    if config.Enabled == false then
        return true, { disabled = true, discovered = 0, created = 0, existing = 0, skipped = 0, conflicts = 0 }
    end

    local jobs, frameworkError = self.framework.getJobs()
    if type(jobs) ~= 'table' then
        return false, frameworkError or 'framework_jobs_unavailable'
    end

    local excluded = buildExcludedSet(config)
    local names = normalizeJobNames(jobs)
    local summary = {
        discovered = #names,
        created = 0,
        existing = 0,
        skipped = 0,
        conflicts = 0
    }

    local includeUnemployed = config.IncludeUnemployed == true
    local initialBalance = config.InitialBalance or 0

    for _, jobName in ipairs(names) do
        local lowerName = jobName:lower()
        local isUnemployed = lowerName == 'unemployed'
        if (isUnemployed and not includeUnemployed) or (excluded[lowerName] and not (isUnemployed and includeUnemployed)) then
            summary.skipped = summary.skipped + 1
        elseif not Banking.IsValidAccountName(jobName) then
            summary.skipped = summary.skipped + 1
            print(('^3[od_banking] Skipping invalid framework job name: %s^0'):format(jobName))
        else
            local ok, created, accountOrReason = self:ensureJobAccount(jobName, initialBalance)
            if ok then
                if created then
                    summary.created = summary.created + 1
                else
                    summary.existing = summary.existing + 1
                end
            elseif created == 'account_name_conflict' then
                summary.conflicts = summary.conflicts + 1
                print(('^3[od_banking] Job account "%s" was not created: account name already belongs to type "%s".^0')
                    :format(jobName, tostring(accountOrReason and accountOrReason.account_type or 'unknown')))
            else
                summary.skipped = summary.skipped + 1
                print(('^1[od_banking] Could not create job account "%s": %s^0')
                    :format(jobName, tostring(created or accountOrReason or 'unknown error')))
            end
        end
    end

    return true, summary
end

Banking.Services.jobAccounts = JobAccountSyncService.new({
    framework = Banking.Framework,
    accounts = Banking.Repositories.accounts
})
