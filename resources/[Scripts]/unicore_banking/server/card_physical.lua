
-- ============================================================================
-- PHYSICAL CARD AUTHENTICATION (ATM-Only)
-- ============================================================================

---Check if player has physical card in inventory
---@param source number
---@param cardNumber string
---@return boolean
function Banking.Server.HasPhysicalCard(source, cardNumber)
    if not Banking.HasOxInventory then
        return false
    end
    
    local inventory = exports.ox_inventory:GetInventoryItems(source)
    if not inventory then return false end
    
    local cardItems = {
        ['card_standard'] = true,
        ['card_gold'] = true,
        ['card_platinum'] = true
    }
    
    for _, item in pairs(inventory) do
        if item and cardItems[item.name] then
            if item.metadata and item.metadata.cardNumber == cardNumber then
                return true
            end
        end
    end
    
    return false
end

---Authenticate with physical card (ATM-only)
---@param source number
---@param cardNumber string
---@param pin string
---@param isAtm boolean
---@return boolean success
---@return table|string cardData or error
function Banking.Server.AuthenticatePhysicalCard(source, cardNumber, pin, isAtm)
    -- Config check
    if not Config.Cards.PhysicalCardAccess.enabled then
        return false, 'feature_disabled'
    end
    
    -- ATM-only check
    if Config.Cards.PhysicalCardAccess.atmOnly and not isAtm then
        return false, 'atm_only'
    end
    
    -- Require physical card in inventory
    if Config.Cards.PhysicalCardAccess.requirePhysicalCard then
        local hasCard = Banking.Server.HasPhysicalCard(source, cardNumber)
        if not hasCard then
            return false, 'card_not_in_inventory'
        end
    end
    
    -- Verify PIN
    local success, cardData = Banking.Server.VerifyCardPIN(cardNumber, pin)
    if not success then
        return false, cardData -- error message
    end
    
    -- Add physical card flag
    cardData.isPhysicalCard = true
    
    return true, cardData
end
