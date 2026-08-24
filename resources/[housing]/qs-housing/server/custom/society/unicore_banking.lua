if Config.Society ~= 'unicore_banking' then
    return
end

function AddMoneyToSociety(src, societyName, societyPaid)
    Debug('Society system, id: ' .. tostring(src) .. ', society name: ' .. tostring(societyName) .. ', Paid: ' .. tostring(societyPaid))
    exports['unicore_banking']:AddMoney(societyName, 'society', societyPaid)
end
