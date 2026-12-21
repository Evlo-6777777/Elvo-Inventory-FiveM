local inventories = {}
local groundDrops = {}
local dropCounter = 0
local locks = {}
local lastAction = {}

local function getIdentifier(src)
    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        if id:sub(1, 8) == 'license:' then
            return id
        end
    end
    return nil
end

local function isRateLimited(src)
    local cd = InvCfg.RequestCooldown or 0
    if cd <= 0 then return false end

    local now = GetGameTimer()
    local prev = lastAction[src] or 0
    if (now - prev) < cd then
        return true
    end

    lastAction[src] = now
    return false
end

local function lockPlayer(src)
    if locks[src] then return false end
    locks[src] = true
    return true
end

local function unlockPlayer(src)
    locks[src] = nil
end

local function getItemMeta(name)
    if type(name) ~= 'string' then return nil end
    return InvCfg.Items[name]
end

local function calcWeight(inv)
    local total = 0.0
    for name, count in pairs(inv) do
        local meta = getItemMeta(name)
        if meta and count > 0 then
            total = total + (meta.weight * count)
        end
    end
    return math.floor(total * 10 + 0.5) / 10
end

local function loadPlayerInv(src)
    if inventories[src] then
        return inventories[src]
    end

    local identifier = getIdentifier(src)
    local inv = {}

    if identifier then
        local rows = MySQL.query.await(
            'SELECT inventory FROM elvo_inventories WHERE identifier = ? LIMIT 1',
            { identifier }
        )

        if rows and rows[1] and rows[1].inventory then
            local ok, decoded = pcall(json.decode, rows[1].inventory)
            if ok and type(decoded) == 'table' then
                for name, count in pairs(decoded) do
                    local meta = getItemMeta(name)
                    local n = math.floor(tonumber(count) or 0)
                    if meta and n > 0 then
                        local cap = meta.maxStack or 999
                        inv[name] = math.min(n, cap)
                    end
                end
            end
        end
    end

    inventories[src] = inv
    return inv
end

local function savePlayerInv(src)
    local inv = inventories[src]
    if not inv then return end

    local identifier = getIdentifier(src)
    if not identifier then return end

    local encoded = json.encode(inv)
    MySQL.query.await(
        'INSERT INTO elvo_inventories (identifier, inventory) VALUES (?, ?) ON DUPLICATE KEY UPDATE inventory = VALUES(inventory)',
        { identifier, encoded }
    )
end

local function buildInvList(inv)
    local list = {}
    for name, count in pairs(inv) do
        local meta = getItemMeta(name)
        if meta and count > 0 then
            list[#list + 1] = {
                name = name,
                label = meta.label,
                count = count,
                weight = meta.weight,
                icon = meta.icon
            }
        end
    end

    table.sort(list, function(a, b) return a.label < b.label end)
    return list, calcWeight(inv)
end

local function getNearbyDrops(coords)
    local out = {}
    for id, d in pairs(groundDrops) do
        if #(coords - d.coords) <= InvCfg.DropRadius then
            local meta = getItemMeta(d.name)
            if meta then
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
    end

    table.sort(out, function(a, b) return a.label < b.label end)
    return out
end

local function getPlayerCoordsSafe(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        return nil
    end
    return GetEntityCoords(ped)
end

local function syncPlayer(src)
    local coords = getPlayerCoordsSafe(src)
    if not coords then return end

    local inv = loadPlayerInv(src)
    local items, weight = buildInvList(inv)
    local ground = getNearbyDrops(coords)

    TriggerClientEvent('elvo-inventory:sync', src, items, weight, ground)
end

local function canAddItem(inv, itemName, amount)
    local meta = getItemMeta(itemName)
    if not meta then return false end

    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end

    local cur = inv[itemName] or 0
    local cap = meta.maxStack or 999
    if (cur + amount) > cap then return false end

    local newWeight = calcWeight(inv) + (meta.weight * amount)
    if newWeight > (InvCfg.MaxWeight + 0.001) then return false end

    return true
end

exports('AddItem', function(src, itemName, amount)
    src = tonumber(src)
    if not src or not GetPlayerName(src) then return false end
    if not getItemMeta(itemName) then return false end

    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end
    if not lockPlayer(src) then return false end

    local inv = loadPlayerInv(src)
    local ok = false

    if canAddItem(inv, itemName, amount) then
        inv[itemName] = (inv[itemName] or 0) + amount
        savePlayerInv(src)
        syncPlayer(src)
        ok = true
    end

    unlockPlayer(src)
    return ok
end)

exports('RemoveItem', function(src, itemName, amount)
    src = tonumber(src)
    if not src or not GetPlayerName(src) then return false end
    if not getItemMeta(itemName) then return false end

    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end
    if not lockPlayer(src) then return false end

    local inv = loadPlayerInv(src)
    local cur = inv[itemName] or 0
    local ok = false

    if cur >= amount then
        local left = cur - amount
        inv[itemName] = left > 0 and left or nil
        savePlayerInv(src)
        syncPlayer(src)
        ok = true
    end

    unlockPlayer(src)
    return ok
end)

RegisterNetEvent('elvo-inventory:open', function()
    local src = source
    if isRateLimited(src) then return end
    syncPlayer(src)
end)

RegisterNetEvent('elvo-inventory:drop', function(itemName, amount)
    local src = source
    if not InvCfg.AllowDrop then return end
    if isRateLimited(src) then return end
    if not getItemMeta(itemName) then return end

    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 or amount > (InvCfg.MaxDropAmount or 500) then return end
    if not lockPlayer(src) then return end

    local coords = getPlayerCoordsSafe(src)
    local inv = loadPlayerInv(src)
    local cur = inv[itemName] or 0

    if coords and cur >= amount then
        local left = cur - amount
        inv[itemName] = left > 0 and left or nil

        dropCounter = dropCounter + 1
        groundDrops[dropCounter] = {
            name = itemName,
            count = amount,
            coords = coords
        }

        savePlayerInv(src)
        syncPlayer(src)
    end

    unlockPlayer(src)
end)

RegisterNetEvent('elvo-inventory:pickup', function(dropId)
    local src = source
    if isRateLimited(src) then return end

    dropId = math.floor(tonumber(dropId) or 0)
    if dropId <= 0 then return end
    if not lockPlayer(src) then return end

    local drop = groundDrops[dropId]
    local coords = getPlayerCoordsSafe(src)

    if drop and coords and #(coords - drop.coords) <= InvCfg.PickupRadius then
        local inv = loadPlayerInv(src)
        if canAddItem(inv, drop.name, drop.count) then
            inv[drop.name] = (inv[drop.name] or 0) + drop.count
            groundDrops[dropId] = nil
            savePlayerInv(src)
            syncPlayer(src)
        elseif InvCfg.Debug then
            print(('[elvo-inventory] pickup blocked for %s (%s x%d)'):format(src, drop.name, drop.count))
        end
    end

    unlockPlayer(src)
end)

CreateThread(function()
    local interval = InvCfg.SaveInterval or 120000
    while true do
        Wait(interval)
        for src in pairs(inventories) do
            savePlayerInv(src)
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    savePlayerInv(src)
    inventories[src] = nil
    locks[src] = nil
    lastAction[src] = nil
end)
