--!strict
-- Listing records are authoritative. The ordered store is only a discovery index.
local Stores = game:GetService("DataStoreService")
local Sanctuary = require(script.Parent.Sanctuary)
type Listing = Sanctuary.Listing
local MarketStore = {}

function MarketStore.new(mock: boolean, prefix: string)
    local rows = if mock then nil else Stores:GetDataStore(prefix.."_Market")
    local index = if mock then nil else Stores:GetOrderedDataStore(prefix.."_Listings")
    local memory: {[string]: Listing} = {}
    local indexed: {[string]: boolean} = {}
    local cache: {[string]: {row: Listing, untilTime: number}} = {}
    local nextCleanup = 0
    local function read(id: string): Listing?
        if rows then return rows:GetAsync(id) end
        return memory[id]
    end

    local function decide(id: string, listing: Listing?, order: Sanctuary.Purchase?, cancel: number?): Listing
        local function update(old: Listing?): Listing
            local row = assert(old or listing, "Listing record missing")
            return Sanctuary.marketDecision(row, os.time(), order, cancel)
        end
        local row: Listing
        if rows then
            row = rows:UpdateAsync(id, update)
        else
            row = update(memory[id])
            memory[id] = row
        end
        if row.status ~= "Open" then
            cache[id] = nil
            indexed[id] = nil
            if index then
                task.spawn(function()
                    -- An unremoved entry also ages out of the expiry query.
                    pcall(function() index:RemoveAsync(id) end)
                end)
            end
        end
        return row
    end

    local function sync(listing: Listing, cancel: boolean): Listing
        local id = listing.id
        local row = read(id)
        if not row or cancel or (row.status == "Open" and row.expires <= os.time()) then
            row = decide(id, listing, nil, if cancel then listing.seller else nil)
        end
        if index and row.status == "Open" and not indexed[id] then
            index:SetAsync(id, row.expires)
            indexed[id] = true
        end
        if row.status ~= "Open" then indexed[id] = nil end
        return row
    end

    local function page(previous: DataStorePages?): ({Listing}, DataStorePages?)
        local result: {Listing} = {}
        local function add(row: Listing?)
            if row and row.status == "Open" and row.expires > os.time() then table.insert(result,row) end
        end
        if not index then
            for _,row in memory do add(row) end
            return result,nil
        end
        local pages = previous or index:GetSortedAsync(false,12,os.time()+1)
        if previous then pages:AdvanceToNextPageAsync() end
        local now = os.clock()
        if now >= nextCleanup then
            for id,hit in cache do if hit.untilTime <= now then cache[id] = nil end end
            nextCleanup = now+30
        end
        for _,entry in pages:GetCurrentPage() do
            local hit = cache[entry.key]
            local row = if hit and hit.untilTime>now then hit.row else read(entry.key)
            if row and row.status=="Open" and (not hit or hit.untilTime<=now) then
                cache[entry.key] = {row=row,untilTime=now+10}
            end
            add(row)
        end
        return result, if pages.IsFinished then nil else pages
    end

    return {
        sync = sync, page = page,
        purchase = function(order: Sanctuary.Purchase)
            return decide(order.id,nil,order,nil)
        end,
    }
end

return MarketStore
