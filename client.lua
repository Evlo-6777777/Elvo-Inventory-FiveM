local isOpen = false

local function closeInv()
    if not isOpen then return end
    isOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

local function toggleInv()
    if isOpen then
        closeInv()
    else
        isOpen = true
        SetNuiFocus(true, true)
        TriggerServerEvent('elvo-inventory:open')
    end
end

RegisterCommand('elvo_inventory', function()
    toggleInv()
end, false)

RegisterKeyMapping('elvo_inventory', 'Open Elvo Inventory', 'keyboard', InvCfg.OpenKey)

RegisterNetEvent('elvo-inventory:sync', function(items, weight, ground)
    if not isOpen then return end
    SendNUIMessage({
        action = 'open',
        data = {
            items = items or {},
            weight = weight or 0,
            maxWeight = InvCfg.MaxWeight,
            ground = ground or {},
            defaultAmount = InvCfg.DefaultDropAmount
        }
    })
end)

RegisterNUICallback('close', function(_, cb)
    closeInv()
    cb('ok')
end)

RegisterNUICallback('drop', function(data, cb)
    if type(data) == 'table' and type(data.name) == 'string' then
        local amt = math.floor(tonumber(data.amount) or 0)
        if amt > 0 then
            TriggerServerEvent('elvo-inventory:drop', data.name, amt)
        end
    end
    cb('ok')
end)

RegisterNUICallback('pickup', function(data, cb)
    if type(data) == 'table' then
        local id = math.floor(tonumber(data.id) or 0)
        if id > 0 then
            TriggerServerEvent('elvo-inventory:pickup', id)
        end
    end
    cb('ok')
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if isOpen then
        SetNuiFocus(false, false)
    end
end)
