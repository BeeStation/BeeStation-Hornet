/// Status words of a supermatter_checklist step.
#define AI_API_SM_DONE "DONE"
#define AI_API_SM_MISSING "MISSING"
#define AI_API_SM_WARNING "WARNING"
/// A step that must not be done yet because something before it is not working.
#define AI_API_SM_WAIT "WAIT"
/// Marks the first step that is MISSING.
#define AI_API_SM_NEXT "NEXT"
/// Most turfs of the crystal's room that the checklist walks through to find the chamber's vents.
#define AI_API_SM_MAX_CHAMBER_TURFS 150
/// Range around the crystal searched for vents when the chamber walk finds none.
#define AI_API_SM_FALLBACK_RANGE 6
/// Range around the crystal within which engine machines are looked for and pipe networks followed.
#define AI_API_SM_ENGINE_RANGE 22
/// Most pipe networks followed from the chamber's vents.
#define AI_API_SM_MAX_NETWORKS 60
/// Most machines named in one line of the checklist. The rest are counted.
#define AI_API_SM_MAX_LISTED 5
/// Loop pump target pressure range (kPa) that counts as sensible. Below it no gas moves, above it the chamber overfills.
#define AI_API_SM_PUMP_MIN_PRESSURE 50
#define AI_API_SM_PUMP_MAX_PRESSURE 1500
/// Target pressure (kPa) of the pumps that inject canister gas into the loop: they must run at the pump maximum.
#define AI_API_SM_INJECT_PRESSURE MAX_OUTPUT_PRESSURE
/// Moles of nitrogen in the loop's own pipes that count as enough coolant, so a drained canister is fine.
#define AI_API_SM_LOOP_N2_MIN 200
/// Most fix lines printed under one step, so the key lines survive a long report.
#define AI_API_SM_MAX_FIXES 3
/// Pressure range (kPa) of the chamber that counts as healthy once the engine runs.
#define AI_API_SM_CHAMBER_MAX_PRESSURE 2500
/// Hottest a thermomachine's target may be (K) and still count as cooling.
#define AI_API_SM_COOLING_TARGET_MAX 273.15
/// Share of the crystal's temperature limit (0 to 1) above which the temperature is a warning.
#define AI_API_SM_TEMP_WARN_SHARE 0.8
/// Internal power above which the checklist warns, and the lowest integrity that is still a plain DONE.
#define AI_API_SM_POWER_WARN 4000
#define AI_API_SM_INTEGRITY_OK 95
/// Share of a gas (0 to 1) in the chamber that counts as present.
#define AI_API_SM_GAS_PRESENT 0.01
/// Most pipe networks pipe_network describes at once, and the most hops it follows from the target.
#define AI_API_NET_MAX_NETWORKS 12
#define AI_API_NET_MAX_HOPS 4
#define AI_API_NET_DEFAULT_HOPS 3
/// Lines of pipe_network output per page.
#define AI_API_NET_PAGE_LINES 40
/// How often a supermatter checklist watch runs the checklist again.
#define AI_API_SM_WATCH_INTERVAL (10 SECONDS)
/// How long a supermatter checklist watch lasts.
#define AI_API_SM_WATCH_DURATION (20 MINUTES)
/// Most changed steps one watch event names.
#define AI_API_SM_WATCH_MAX_LISTED 5
/// Added to the checklist result when a watch starts.
#define AI_API_SM_WATCH_STARTED_TEXT "Watching; you'll get an event when a step changes, no need to re-check."
