"""Print a SanctuaryRelease value for Creator Hub. Never contacts Roblox."""
import argparse
import datetime as dt
import json
from pathlib import Path
import re

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("when", help="YYYY-MM-DD HH:MM in Vietnam (UTC+7), or off")
parser.add_argument("--event", choices=["BloodMoon", "FishTruckSpill"])
parser.add_argument("--minutes", type=int, default=5)
parser.add_argument("--min-place-version", type=int, help="Only for a tested, already published place revision")
args = parser.parse_args()
if args.when == "off":
    print("off")
    raise SystemExit()
zone = dt.timezone(dt.timedelta(hours=7))
when = dt.datetime.strptime(args.when, "%Y-%m-%d %H:%M").replace(tzinfo=zone)
if when <= dt.datetime.now(zone):
    parser.error("Choose a future time in UTC+7")
source = (Path(__file__).resolve().parents[1] / "src/server/ReleasePlan.luau").read_text()
version = re.search(r'version="([^"]+)"', source)[1]
plan = dict(version=version, at=int(when.timestamp()))
if args.event:
    if not 1 <= args.minutes <= 1440:
        parser.error("Event duration must be 1 to 1440 minutes")
    plan.update(event=args.event, duration=args.minutes * 60)
if args.min_place_version is not None:
    if args.min_place_version <= 0:
        parser.error("Expected a positive place revision")
    plan["minPlaceVersion"] = args.min_place_version
print(json.dumps(plan, separators=(",", ":")))
