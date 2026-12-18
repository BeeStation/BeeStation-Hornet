name: supermatter_monitoring
description: How to watch a running supermatter: which tools and radio messages to use, what each reading means and the limits to react to. Read after the engine is started and whenever a crystal alarm sounds.
---
# Watching the supermatter

Numbers and thresholds are explained in `supermatter_basics`. Responses are in `supermatter_emergency`.

## What you can read
- `supermatter_status`: integrity, power (EER), temperature, gases. Call it to check; do not guess from old values.
- `atmos_scan(target)`: gas, pressure and temperature of one device. Useful targets: the `supermatter engine chamber gas sensor` (every map has one in the chamber), the `Gas to Filter` pump, the freezers and the nitrogen canisters.
- `pipe_trace(target)`: what a pump, valve or filter connects to, when you doubt the loop.
- Radio you hear: the crystal itself speaks. "Danger! Crystal hyperstructure integrity faltering" (Engineering) is damage rising. "Crystalline hyperstructure returning to safe operating parameters" is healing. "CRYSTAL DELAMINATION IMMINENT" on Common is integrity 25% or lower. A countdown with seconds is the end.
- Delamination type warnings: "Critical coolant mass reached" (too much gas, singularity), "Charge inertia chain reaction in progress" (too much power, tesla).
- `look` and `examine` through a camera of the crystal: the light turns **red** when oxygen, plasma or similar heat-power gases dominate, and **cyan** while a tesla delamination is selected. A glowing "causality field" means the final countdown is running.
- Alarms: `station_status` shows Atmosphere, Fire and Power alarms. A hot or breached chamber may raise them.

## Reading the numbers
| Reading | Healthy | Act when |
|---|---|---|
| Integrity | 100% and steady | falling, or under 95% |
| Temperature | well under the crystal's temperature limit (313 K plus gas resistance) | above 80% of the limit, or above the limit |
| Power (EER) | roughly under 3000 and flat | above 5000 (damage, tesla), or climbing fast |
| Moles in the chamber | far under 1800 absorbed | near 1800 (singularity risk) |
| Gas mix | mostly nitrogen | any plasma, tritium, water vapor, CO2 or a lot of oxygen |
Integrity dropping with temperature over the limit means heat. Integrity dropping with power over 5000 means too much power. A drop with a space tile touching the crystal means a breach. A drop with nothing else wrong means something is hitting it: check the camera for people shooting or throwing things.
`supermatter_status` also tells you the state: inactive (no power yet), normal, notify (gas over 80% of the temperature limit), warning, danger, emergency, delaminating.

## How often
1. Right after a start, or any change to pumps, freezers or emitters: check every minute or two for the first 10 minutes.
2. Then check about every 5 minutes while the engine is running, and whenever the crystal speaks or a power or atmosphere alarm appears. Use `set_reminder` so you do not forget.
3. Compare the new reading with the last one. A trend matters more than a single value: write the previous integrity, temperature and power in your notes.

## What to do with a reading
1. All good: nothing to do. Do not spam the radio.
2. Temperature over 80% of the limit, or power creeping up: tell Engineering on the radio (`:e`) with the numbers, and read `supermatter_emergency` for the cooling steps.
3. Integrity under 95% or the crystal has spoken: go to `supermatter_emergency` now.
4. If nobody answers the radio and you cannot fix it yourself, send a cyborg (see `supermatter_emergency`).
