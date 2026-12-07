-- Inventory facade. ox_inventory is preferred when available; otherwise the
-- selected framework provider supplies its native inventory implementation.
Banking = Banking or {}
Banking.Framework = Banking.Framework or {}
Banking.InventoryProvider = Banking.InventoryProvider or {}
local Framework = Banking.Framework
local Provider = Banking.InventoryProvider

local function oxInventoryStarted()
    return GetResourceState('ox_inventory') == 'started'
end

function Framework.addItem(source, itemName, count, metadata)
    if oxInventoryStarted() then
        local ok, result = pcall(function()
            return exports.ox_inventory:AddItem(source, itemName, count, metadata)
        end)
        return ok and result == true
    end
    if Provider.addItem then return Provider.addItem(source, itemName, count, metadata) end
    return false
end

function Framework.getBankCards(source)
    if oxInventoryStarted() then
        local ok, cards = pcall(function()
            return exports.ox_inventory:Search(source, 'slots', Config.cardItem)
        end)
        if ok and type(cards) == 'table' then
            local result = {}
            for _, slot in pairs(cards) do
                local metadata = slot.metadata or slot.info or {}
                if metadata.cardNumber or metadata.cardPin then
                    result[#result + 1] = {
                        cardNumber = metadata.cardNumber and tostring(metadata.cardNumber) or nil,
                        legacyPin = metadata.cardPin and tonumber(metadata.cardPin) or nil
                    }
                end
            end
            return result
        end
    end
    return Provider.getBankCards and Provider.getBankCards(source) or {}
end
