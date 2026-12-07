--!strict

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Sanctuary = require(script.Parent.Sanctuary)

local Rankings = {}
local limits = 10
local metrics = { "Paw Coins", "Heaviest Cat", "Breeds Discovered" }
type Entry = { user: number, name: string, value: number }

function Rankings.start(mock: boolean, prefix: string)
    local stores: { OrderedDataStore } = {}
    if not mock then
        for index in metrics do stores[index] = DataStoreService:GetOrderedDataStore(prefix .. "_Rank" .. index) end
    end
    local pending: { [number]: { number } } = {}
    local names: { [number]: string } = {}
    local cache: { { Entry } } = { {}, {}, {} }

    local function queue(player: Player, data: Sanctuary.PlayerData)
        pending[player.UserId] = { data.currencies.pawCoins, data.meta.heaviestTenths, Sanctuary.indexProgress(data).breeds }
        names[player.UserId] = player.Name
    end

    task.spawn(function()
        if mock then return end
        while true do
            task.wait(60)
            for userId, values in pending do
                pending[userId] = nil
                for index, value in values do
                    local store = stores[index]
                    local key = tostring(userId)
                    local ok = pcall(function()
                        if index == 1 then store:SetAsync(key, value) else
                            store:UpdateAsync(key, function(old) return math.max(old or 0, value) end)
                        end
                    end)
                    if not ok and not pending[userId] then pending[userId] = values end
                end
                task.wait(0.25)
            end
            for index, store in stores do
                local ok, rows = pcall(function() return store:GetSortedAsync(false, limits):GetCurrentPage() end)
                if ok then
                    local page = {}
                    for _, row in rows do
                        local userId = tonumber(row.key)
                        if userId then
                            if not names[userId] then
                                local found, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
                                if found then names[userId] = name end
                            end
                            table.insert(page, { user = userId, name = names[userId] or ("Player " .. userId), value = row.value })
                        end
                    end
                    cache[index] = page
                end
            end
        end
    end)

    return {
        queue = queue,
        get = function(metric: number)
            if not mock then return cache[metric] end
            local rows: { Entry } = {}
            for user, values in pending do
                table.insert(rows, { user = user, name = names[user], value = values[metric] })
            end
            table.sort(rows, function(a, b)
                return if a.value == b.value then a.user < b.user else a.value > b.value
            end)
            while #rows > limits do table.remove(rows) end
            return rows
        end,
        tick = function(player: Player, data: Sanctuary.PlayerData)
            if mock then queue(player, data) end
        end,
    }
end

return Rankings
