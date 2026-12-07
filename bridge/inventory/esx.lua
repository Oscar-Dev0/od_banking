-- ESX native inventory provider (used when ox_inventory is not running).
Banking = Banking or {}
Banking.Framework = Banking.Framework or {}
Banking.InventoryProvider = Banking.InventoryProvider or {}
local Framework = Banking.Framework
local Provider = Banking.InventoryProvider
if Framework.name ~= 'esx' then return end

function Provider.addItem(source, itemName, count)
    local player = Framework.getPlayer(source)
    if not player or type(player.addInventoryItem) ~= 'function' then return false end
    player.addInventoryItem(itemName, count)
    return true
end

function Provider.getBankCards(source)
    local player = Framework.getPlayer(source)
    if not player or type(player.getInventoryItem) ~= 'function' then return {} end
    local item = player.getInventoryItem(Config.cardItem)
    if item and (tonumber(item.count) or 0) > 0 then
        -- Standard ESX inventory stores item counts only. The card table owns
        -- the card/PIN association and validates the PIN server-side.
        return { { accountOnly = true } }
    end
    return {}
end
