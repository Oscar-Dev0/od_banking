CreateThread(function()
    local schemaOk, schemaError = pcall(function()
        return Banking.Database.ensure()
    end)
    if not schemaOk then
        print(('^1[od_banking] Automatic database setup failed: %s^0'):format(tostring(schemaError)))
        print('^1[od_banking] Banking was not initialized. Check oxmysql permissions/database connection and fix the schema error before retrying.^0')
        return
    end

    local ok, accountsOrError = pcall(function()
        Banking.Repositories.accounts.loadAll()
        Banking.Repositories.statements.loadAll()
        return MySQL.query.await('SELECT id FROM bank_accounts') or {}
    end)
    if not ok then
        print(('^1[od_banking] Failed to load database state: %s^0'):format(tostring(accountsOrError)))
        return
    end

    Banking.State.ready = true
    print(('^2[od_banking] Banking core %s ready (%s accounts).^0')
        :format(Banking.VERSION, tostring(#accountsOrError)))

    local jobConfig = Config.JobAccounts or {}
    if jobConfig.Enabled ~= false and jobConfig.SyncOnStart ~= false then
        local syncOk, success, summary = pcall(function()
            return Banking.Services.jobAccounts:sync()
        end)
        if not syncOk or not success then
            print(('^1[od_banking] Automatic job-account synchronization failed: %s^0')
                :format(tostring(syncOk and summary or success)))
        else
            print(('^2[od_banking] Job accounts synchronized: %d created, %d existing, %d skipped, %d conflicts (%d jobs discovered).^0')
                :format(summary.created, summary.existing, summary.skipped, summary.conflicts, summary.discovered))
        end
    end
end)

local function canManageJobAccounts(source)
    if source == 0 then return true end
    local jobConfig = Config.JobAccounts or {}
    local permission = jobConfig.AcePermission or 'qb-banking.syncjobs'
    if IsPlayerAceAllowed(source, permission) then return true end
    if jobConfig.AllowGroupAdmin ~= false then
        return IsPlayerAceAllowed(source, 'group.admin') or IsPlayerAceAllowed(source, 'group.god')
    end
    return false
end

RegisterCommand((Config.JobAccounts and Config.JobAccounts.SyncCommand) or 'banking_syncjobs', function(source)
    if not canManageJobAccounts(source) then
        Banking.Framework.notify(source, 'You do not have permission to synchronize job bank accounts.', 'error')
        return
    end

    local ok, success, summary = pcall(function()
        return Banking.Services.jobAccounts:sync()
    end)
    if not ok or not success then
        local reason = tostring(ok and summary or success)
        print(('^1[od_banking] Job-account synchronization failed: %s^0'):format(reason))
        if source > 0 then Banking.Framework.notify(source, 'Job-account synchronization failed. Check the server console.', 'error') end
        return
    end

    local message = ('Job accounts: %d created, %d already existed, %d skipped, %d conflicts.')
        :format(summary.created, summary.existing, summary.skipped, summary.conflicts)
    print(('^2[od_banking] %s^0'):format(message))
    if source > 0 then Banking.Framework.notify(source, message, 'success') end
end, false)

RegisterCommand('givecash', function(source, args)
    local targetId, amount = tonumber(args[1]), Banking.IsValidAmount(args[2])
    if source == 0 then
        print('[od_banking] /givecash must be used by an in-game player.')
        return
    end
    if not targetId or not amount then
        Banking.Framework.notify(source, Banking.Translate('error', 'amount'), 'error')
        return
    end
    local sender = Banking.Framework.getPlayer(source)
    local target = Banking.Framework.getPlayer(targetId)
    if not sender or not target then
        Banking.Framework.notify(source, Banking.Translate('error', 'player'), 'error')
        return
    end
    local senderPed, targetPed = GetPlayerPed(source), GetPlayerPed(targetId)
    if senderPed == 0 or targetPed == 0 or #(GetEntityCoords(senderPed) - GetEntityCoords(targetPed)) > 5.0 then
        Banking.Framework.notify(source, Banking.Translate('error', 'toofar'), 'error')
        return
    end
    if Banking.Framework.getMoney(sender, 'cash') < amount then
        Banking.Framework.notify(source, Banking.Translate('error', 'money'), 'error')
        return
    end
    if not Banking.Framework.removeMoney(sender, 'cash', amount, 'cash transfer') then return end
    if not Banking.Framework.addMoney(target, 'cash', amount, 'cash transfer') then
        Banking.Framework.addMoney(sender, 'cash', amount, 'cash transfer rollback')
        return
    end
    Banking.Framework.notify(source, string.format(Banking.Translate('success', 'give'), amount), 'success')
    Banking.Framework.notify(targetId, string.format(Banking.Translate('success', 'receive'), amount), 'success')
end, false)
