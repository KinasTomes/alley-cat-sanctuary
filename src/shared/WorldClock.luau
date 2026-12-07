--!strict

local WorldClock = {}

export type Weather = "Sunny" | "Rain" | "Snow" | "Fog"

local DAY_SECONDS = 12 * 60
local NIGHT_SECONDS = 8 * 60

function WorldClock.clockTime(elapsed: number): number
    local position = math.max(0, elapsed) % (DAY_SECONDS + NIGHT_SECONDS)
    if position < DAY_SECONDS then
        return 6 + position * 12 / DAY_SECONDS
    end
    return (18 + (position - DAY_SECONDS) * 12 / NIGHT_SECONDS) % 24
end

function WorldClock.phase(elapsed: number): "Day" | "Night"
    local hour = WorldClock.clockTime(elapsed)
    return if hour >= 6 and hour < 18 then "Day" else "Night"
end

function WorldClock.rollWeather(roll: number): Weather
    if roll <= 55 then
        return "Sunny"
    elseif roll <= 80 then
        return "Rain"
    elseif roll <= 95 then
        return "Snow"
    end
    return "Fog"
end

function WorldClock.weatherMood(weather: Weather): number
    return if weather == "Sunny" then 10 else 0
end

function WorldClock.merchantOpen(now: number): boolean
    return now % 3600 < 600
end

function WorldClock.eventFor(roll: number): string
    return if roll == 1 then "FishTruckSpill" else "BloodMoon"
end

return WorldClock
