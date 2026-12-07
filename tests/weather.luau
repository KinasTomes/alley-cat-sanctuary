--!strict

local WorldClock = require("../src/shared/WorldClock")
local Sanctuary = require("../src/server/Sanctuary")

assert(WorldClock.clockTime(0) == 6 and WorldClock.phase(0) == "Day")
assert(WorldClock.phase(719) == "Day")
assert(WorldClock.clockTime(720) == 18 and WorldClock.phase(720) == "Night")
assert(WorldClock.clockTime(960) == 0 and WorldClock.phase(960) == "Night")
assert(WorldClock.phase(1199) == "Night")
assert(WorldClock.clockTime(1200) == 6 and WorldClock.phase(1200) == "Day")
assert(WorldClock.clockTime(2400) == 6)
print("PASS day lasts 12 minutes, night 8 minutes and the clock wraps")

local counts: { [string]: number } = { Sunny = 0, Rain = 0, Snow = 0, Fog = 0 }
for roll = 1, 100 do
    local weather = WorldClock.rollWeather(roll)
    counts[weather] += 1
    assert(WorldClock.weatherMood(weather) == (if weather == "Sunny" then 10 else 0))
end
assert(counts.Sunny == 55 and counts.Rain == 25 and counts.Snow == 15 and counts.Fog == 5)
print("PASS weather chances and Sunny Mood")

local data = Sanctuary.newProfile()
Sanctuary.adoptCat(data, { uid = "tabby", breedId = "Tabby", weight = 4, locked = false, caughtAt = 0 }, 0)
data.sanctuary.foodSeconds = 30
Sanctuary.advanceIncome(data, 30, WorldClock.weatherMood("Sunny"))
assert(data.currencies.pawCoins == 5 and data.meta.coinRemainderUnits == 600000 and data.sanctuary.foodSeconds == 0)
Sanctuary.advanceIncome(data, 60, WorldClock.weatherMood("Rain"))
assert(data.currencies.pawCoins == 10 and data.meta.coinRemainderUnits == 600000 and data.sanctuary.foodSeconds == 0)
print("PASS income preserves fractional coins when weather changes and food runs out")
