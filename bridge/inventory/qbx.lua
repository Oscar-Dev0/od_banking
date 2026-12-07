-- Qbox inventory fallback provider. ox_inventory remains the preferred backend.
Banking = Banking or {}
Banking.Framework = Banking.Framework or {}
Banking.InventoryProvider = Banking.InventoryProvider or {}
local Framework = Banking.Framework
local Provider = Banking.InventoryProvider
if Framework.name ~= 'qbx' then return end

function Provider.addItem(source, itemName, count, metadata)
    local player = Framework.getPlayer(source)
    if not player or not player.Functions or type(player.Functions.AddItem) ~= 'function' then return false end
    return player.Functions.AddItem(itemName, count, false, metadata) ~= false
end

function Provider.getBankCards(source)
    local player = Framework.getPlayer(source)
    if not player or not player.Functions or type(player.Functions.GetItemsByName) ~= 'function' then return {} end
    local items = player.Functions.GetItemsByName(Config.cardItem) or {}
    local result = {}
    for _, item in pairs(items) do
        local info = item.info or item.metadata or {}
        if info.cardNumber or info.cardPin then
            result[#result + 1] = {
                cardNumber = info.cardNumber and tostring(info.cardNumber) or nil,
                legacyPin = info.cardPin and tonumber(info.cardPin) or nil
            }
        end
    end
    return result
end
