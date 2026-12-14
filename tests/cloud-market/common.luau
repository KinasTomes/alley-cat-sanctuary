local S=require(root.Sanctuary)
local prefix="MarketCloud_20261214_1543"
local store=require(root.MarketStore).new(false,prefix)
local ds=game:GetService("DataStoreService"):GetDataStore(prefix.."_Profiles")
local function save(key,d) ds:UpdateAsync(key,function() return d end) end
