Banking = Banking or {}
Banking.VERSION = '3.3.1'
-- Keep qb-banking event names for scripts that consume the legacy API.
-- The actual resource is now named od_banking and provides qb-banking in fxmanifest.
Banking.Events = {
    request = 'qb-banking:server:request',
    response = 'qb-banking:client:response',
    useCard = 'qb-banking:client:useCard'
}

Banking.Messages = Banking.Locales and Banking.Locales[Config.Locale or 'en'] or (Banking.Locales and Banking.Locales.en) or {
    success = { withdraw = 'Withdraw successful', deposit = 'Deposit successful', transfer = 'Transfer successful', account = 'Account created', rename = 'Account renamed', delete = 'Account deleted', userAdd = 'User added', userRemove = 'User removed', card = 'Card created', give = '$%s cash given', receive = '$%s cash received' },
    error = { error = 'An error occurred', access = 'Not authorized', account = 'Account not found', accounts = 'Maximum number of accounts reached', user = 'User already added', noUser = 'User not found', money = 'Not enough money', pin = 'Invalid PIN', card = 'No bank card found', amount = 'Invalid amount', toofar = 'You are too far away', name = 'Invalid account name', duplicate = 'Account name already exists', limit = 'Daily withdrawal limit reached', sameAccount = 'Choose two different accounts', unavailable = 'Banking is not ready yet', player = 'Player not found' }
}

function Banking.Translate(group, key)
    local category = Banking.Messages[group]
    return (category and category[key]) or Banking.Messages.error.error
end

function Banking.IsValidAmount(value)
    local amount = tonumber(value)
    if not amount or amount ~= amount or amount == math.huge or amount == -math.huge then return nil end
    if amount <= 0 or amount % 1 ~= 0 then return nil end
    if Config.maxTransactionAmount and amount > Config.maxTransactionAmount then return nil end
    return amount
end

function Banking.NormalizeReason(reason, fallback)
    if type(reason) ~= 'string' or reason:match('^%s*$') then return fallback end
    return reason:sub(1, 50)
end

function Banking.IsValidAccountName(name)
    if type(name) ~= 'string' then return false end
    local trimmed = name:match('^%s*(.-)%s*$')
    if trimmed ~= name then return false end
    if not trimmed or #trimmed < 3 or #trimmed > (Config.maxAccountNameLength or 30) then return false end
    if trimmed:lower() == 'checking' then return false end
    return trimmed:match('^[%w_%-]+$') ~= nil
end
