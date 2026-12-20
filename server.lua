local inventories = {}
local groundDrops = {}
local dropCounter = 0

local function getPlayerInv(src)
    if not inventories[src] then
        inventories[src] = {}
    end
    return inventories[src]
end

local function buildInvList(inv)
    local list = {}
    local weight = 0.0

    for name, count in pairs(inv) do
        if count and count > 0 then
            local meta = InvCfg.Items[name] or { label = name, weight = 0.5, icon = '📦' }
            list[#list + 1] = {
                name = name,
                label = meta.label,
                count = count,
                weight = meta.weight,
                icon = meta.icon
            }
            weight = weight + (meta.weight * count)
        end
    end

    table.sort(list, function(a, b) return a.label < b.label end)
    return list, math.floor(weight * 10 + 0.5) / 10
end

local function nearbyDrops(coords)
    local out = {}
    for id, d in pairs(groundDrops) do
        if #(coords - d.coords) <= InvCfg.DropRadius then
            local meta = InvCfg.Items[d.name] or { label = d.name, weight = 0.5, icon = '📦' }
            out[#out + 1] = {
                id = id,
                name = d.name,
                label = meta.label,
                count = d.count,
                weight = meta.weight,
                icon = meta.icon
            }
        end
    end
    table.sort(out, function(a, b) return a.label < b.label end)
    return out
end

local function syncPlayer(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return end
    local coords = GetEntityCoords(ped)
    local items, weight = buildInvList(getPlayerInv(src))
    local ground = nearbyDrops(coords)

    TriggerClientEvent('elvo-inventory:sync', src, items, weight, ground)
end

-- public exports so other scripts / frameworks can manage real player items
exports('AddItem', function(src, itemName, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end
    local inv = getPlayerInv(src)
    inv[itemName] = (inv[itemName] or 0) + amount
    syncPlayer(src)
    return true
end)

exports('RemoveItem', function(src, itemName, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end
    local inv = getPlayerInv(src)
    local cur = inv[itemName] or 0
    if cur < amount then return false end
    local left = cur - amount
    inv[itemName] = left > 0 and left or nil
    syncPlayer(src)
    return true
end)

RegisterNetEvent('elvo-inventory:open', function()
    syncPlayer(source)
end)

RegisterNetEvent('elvo-inventory:drop', function(itemName, amount)
    local src = source
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return end

    local inv = getPlayerInv(src)
    local cur = inv[itemName] or 0
    if cur <= 0 then return end
    if amount > cur then amount = cur end

    local left = cur - amount
    inv[itemName] = left > 0 and left or nil

    local ped = GetPlayerPed(src)
    local coords = GetEntityCoords(ped)

    dropCounter = dropCounter + 1
    groundDrops[dropCounter] = {
        name = itemName,
        count = amount,
        coords = coords
    }

    syncPlayer(src)
end)

RegisterNetEvent('elvo-inventory:pickup', function(dropId)
    local src = source
    local drop = groundDrops[dropId]
    if not drop then return end

    local ped = GetPlayerPed(src)
    local coords = GetEntityCoords(ped)
    if #(coords - drop.coords) > (InvCfg.DropRadius + 1.0) then return end

    local inv = getPlayerInv(src)
    inv[drop.name] = (inv[drop.name] or 0) + drop.count
    groundDrops[dropId] = nil

    syncPlayer(src)
end)

AddEventHandler('playerDropped', function()
    inventories[source] = nil
end)
