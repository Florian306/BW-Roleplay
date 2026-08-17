-- ============================================================================
-- PHYSICAL CARD DETECTION (Client-Side)
-- ============================================================================

---Get all physical cards from player's inventory
---@return table cards List of physical cards with metadata
function Banking.Client.GetPhysicalCards()
    if not Banking.HasOxInventory then
        return {}
    end
    
    local cards = {}
    local inventory = exports.ox_inventory:GetPlayerItems()
    
    if not inventory then return cards end
    
    local cardItems = {
        ['card_standard'] = true,
        ['card_gold'] = true,
        ['card_platinum'] = true
    }
    
    for _, item in pairs(inventory) do
        if item and cardItems[item.name] then
            if item.metadata and item.metadata.cardNumber then
                table.insert(cards, {
                    cardNumber = item.metadata.cardNumber,
                    type = item.metadata.type or 'standard',
                    slot = item.slot
                })
            end
        end
    end
    
    return cards
end

---Authenticate with physical card
---@param cardNumber string
---@param pin string
---@param isAtm boolean
---@return table response
function Banking.Client.AuthenticatePhysicalCard(cardNumber, pin, isAtm)
    local response = lib.callback.await('banking:server:authenticatePhysicalCard', false, {
        cardNumber = cardNumber,
        pin = pin,
        isAtm = isAtm or false
    })
    
    return response or {success = false, error = 'no_response'}
end
