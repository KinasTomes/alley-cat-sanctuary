--!strict

local Activities = {}
local CAST_SECONDS = 2
local TAP_WINDOW = 0.18
local TAMING_SECONDS = 6
local STEP = 1 / 20
local TOTAL_STEPS = TAMING_SECONDS / STEP
local ZONE_HALF_WIDTH = 0.16
local ZONE_SPEED = 0.55

export type Fishing = { starts: number, ends: number, target: number, window: number }
export type Taming = {
    starts: number, ends: number, phase: number, frequency: number, needed: number,
    halfWidth: number, step: number, score: number, zone: number, held: boolean,
}

function Activities.fishing(starts: number, targetOffset: number): Fishing
    return { starts = starts, ends = starts + CAST_SECONDS, target = starts + targetOffset, window = TAP_WINDOW }
end

function Activities.hitFish(cast: Fishing, now: number): boolean
    return now >= cast.starts and now <= cast.ends and math.abs(now - cast.target) <= cast.window
end

function Activities.taming(
    starts: number, phase: number, difficulty: boolean | number, weight: number, extraHalfWidth: number?
): Taming
    local level = if type(difficulty) == "number" then difficulty elseif difficulty then 2 else 1
    local frequency = if level >= 5 then 0.72
        elseif level == 4 then 0.64
        elseif level == 3 then 0.55
        elseif level == 2 then 0.45
        else 0.35
    return {
        starts = starts, ends = starts + TAMING_SECONDS, phase = phase,
        frequency = frequency,
        needed = 2.4 + (weight - 1.5) / (20 - 1.5) * 0.8,
        halfWidth = ZONE_HALF_WIDTH + (extraHalfWidth or 0),
        step = 0, score = 0, zone = 0.5, held = false,
    }
end

function Activities.target(run: Taming, elapsed: number): number
    return 0.5 + 0.28 * math.sin(run.phase + elapsed * run.frequency * 2 * math.pi)
end

function Activities.advance(run: Taming, now: number)
    local targetStep = if now >= run.ends then TOTAL_STEPS else math.clamp(math.floor((now - run.starts) / STEP), 0, TOTAL_STEPS)
    while run.step < targetStep do
        run.step += 1
        run.zone = math.clamp(run.zone + (if run.held then ZONE_SPEED else -ZONE_SPEED) * STEP, 0, 1)
        if math.abs(run.zone - Activities.target(run, run.step * STEP)) <= run.halfWidth then
            run.score += 1
        end
    end
end

function Activities.progress(run: Taming): number
    return math.min(1, run.score * STEP / run.needed)
end

Activities.zoneHalfWidth = ZONE_HALF_WIDTH

return Activities
