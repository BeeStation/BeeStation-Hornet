/**
 * Reads the state of a thing in a few words, for check_handles: on or off, pressure or target, open or closed,
 * bolted, powered, and for a filter its gas. Atmos devices use the words pipe_network uses; other machines use the
 * on/off field of their interface data, as interface_set_power reads it.
 */
/datum/ai_api_handle_state
	/// Describes atmos devices, the same way pipe_network does.
	var/datum/ai_api_tool/awareness/engineering/pipe_trace/network/atmos_reader

/datum/ai_api_handle_state/New()
	. = ..()
	atmos_reader = new

/datum/ai_api_handle_state/Destroy()
	QDEL_NULL(atmos_reader)
	return ..()

/// Returns the state of the thing as text for the viewer.
/datum/ai_api_handle_state/proc/describe(mob/living/silicon/viewer, atom/thing)
	if(istype(thing, /obj/machinery/atmospherics/components))
		return atmos_reader.describe_state(thing)
	if(istype(thing, /obj/machinery/door))
		return describe_door(thing)
	if(isliving(thing))
		return describe_creature(thing)
	if(ismachinery(thing))
		return describe_machine(viewer, thing)
	return "no state to read"

/// Returns the state of a door: open or closed, bolted, welded, unpowered, electrified.
/datum/ai_api_handle_state/proc/describe_door(obj/machinery/door/door)
	var/list/states = list(door.density ? "closed" : "open")
	if(door.locked)
		states += "bolted"
	if(door.welded)
		states += "welded"
	if(!door.hasPower())
		states += "NO POWER"
	var/obj/machinery/door/airlock/airlock = door
	if(istype(airlock) && airlock.isElectrified())
		states += "electrified"
	return states.Join(", ")

/// Returns whether a creature is dead, unconscious or awake.
/datum/ai_api_handle_state/proc/describe_creature(mob/living/creature)
	if(creature.stat == DEAD)
		return "dead"
	return creature.stat == CONSCIOUS ? "awake" : "unconscious"

/// Returns on or off from the machine's interface data when it has an on/off field, and whether it has power.
/datum/ai_api_handle_state/proc/describe_machine(mob/living/silicon/viewer, obj/machinery/machine)
	var/list/states = list()
	var/list/read = GLOB.ai_api_ui_bridge.read_data(viewer, machine)
	if(read)
		var/datum/ai_api_ui_pruner/pruner = new
		pruner.render(read["data"], AI_API_UI_MAX_DATA_CHARS)
		var/list/flat = pruner.flatten(pruner.last_structure)
		var/datum/ai_api_ui_changes/changes = new
		var/field = changes.find_state_field(flat)
		if(field)
			states += flat[field] == AI_API_UI_FLAT_ON ? "on" : "off"
	if(!machine.is_operational)
		states += "NO POWER"
	return length(states) ? states.Join(", ") : "no on/off state"
