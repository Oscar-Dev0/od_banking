Banking = Banking or {}
Banking.Repositories = Banking.Repositories or {}

local Repository = {}

local function getSecret()
    -- Configure a dedicated secret in server.cfg and keep it stable across restarts.
    -- The license key is a server-side fallback for installations that do not set one.
    return GetConvar('qb-banking:cardPinSecret', GetConvar('od_banking:cardPinSecret', GetConvar('sv_licenseKey', 'od_banking')))
end

function Repository.create(identifier, cardNumber, pin)
    if not identifier or not cardNumber or not pin then return false end
    local secret = getSecret()
    local id = MySQL.insert.await([[
        INSERT INTO bank_cards (citizenid, card_number, pin_hash)
        VALUES (?, ?, SHA2(CONCAT(?, ?, ?), 256))
    ]], { identifier, tostring(cardNumber), tostring(pin), tostring(cardNumber), secret })
    return id ~= nil
end

function Repository.verify(identifier, cardNumber, pin)
    if not identifier or not cardNumber or not pin then return false end
    local row = MySQL.single.await([[
        SELECT id
        FROM bank_cards
        WHERE citizenid = ?
          AND card_number = ?
          AND pin_hash = SHA2(CONCAT(?, ?, ?), 256)
        LIMIT 1
    ]], { identifier, tostring(cardNumber), tostring(pin), tostring(cardNumber), getSecret() })
    return row ~= nil
end

function Repository.verifyAny(identifier, pin)
    if not identifier or not pin then return false end
    local row = MySQL.single.await([[
        SELECT id
        FROM bank_cards
        WHERE citizenid = ?
          AND pin_hash = SHA2(CONCAT(?, card_number, ?), 256)
        LIMIT 1
    ]], { identifier, tostring(pin), getSecret() })
    return row ~= nil
end

function Repository.delete(cardNumber)
    if not cardNumber then return false end
    local affected = MySQL.update.await('DELETE FROM bank_cards WHERE card_number = ?', { tostring(cardNumber) })
    return (tonumber(affected) or 0) > 0
end

Banking.Repositories.cards = Repository
