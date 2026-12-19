/**
 * Shared code of the read-only power tools: power_trace, cable_scan and solar_status.
 *
 * They see through the viewer's own scan (the camera net for an AI, its own eyes for a cyborg), so cables under floor
 * tiles stay hidden as they are for a player. A cyborg subclasses them with the hooks of the awareness tools.
 * Not offered to the model itself, only its subtypes are.
 */
/datum/ai_api_tool/awareness/power
	/// What the model is told to do to see another place, for the errors that say nothing is in view.
	var/move_hint = "Move your eye with camera_goto"

/// Remembers which letter one brain was given for each power net it met.
/datum/ai_api_power_ids
	/// The brain these ids belong to. Weak, so a finished brain frees itself.
	var/datum/weakref/brain_ref
	/// Powernet number (as text) to its sequence number for this brain.
	var/list/sequence = list()

/// The ids handed out so far, one entry per brain. Keeps "net A" the same for a brain while its net lives.
GLOBAL_LIST_EMPTY(ai_api_power_net_ids)

/// Returns the id record of the brain, making one if it has none yet, and drops the records of brains that are gone.
/datum/ai_api_tool/awareness/power/proc/get_ids(datum/ai_api_brain/brain)
	var/datum/ai_api_power_ids/found
	for(var/datum/ai_api_power_ids/ids as anything in GLOB.ai_api_power_net_ids.Copy())
		var/datum/ai_api_brain/known = ids.brain_ref?.resolve()
		if(!known)
			GLOB.ai_api_power_net_ids -= ids
		else if(known == brain)
			found = ids
	if(found)
		return found
	found = new
	found.brain_ref = WEAKREF(brain)
	GLOB.ai_api_power_net_ids += found
	return found

/// Returns the short id of a power net for this brain, such as "A". The first net the brain meets is "A", the next "B".
/datum/ai_api_tool/awareness/power/proc/get_net_id(datum/ai_api_brain/brain, datum/powernet/net)
	var/datum/ai_api_power_ids/ids = get_ids(brain)
	var/net_key = "[net.number]"
	if(!ids.sequence[net_key])
		ids.sequence[net_key] = length(ids.sequence) + 1
	var/index = ids.sequence[net_key]
	return index <= AI_API_POWER_LETTER_COUNT ? ascii2text(AI_API_POWER_LETTER_OFFSET + index) : "[index]"

/// Returns the net's name for the model, such as "net A", or the no-net text for a null net.
/datum/ai_api_tool/awareness/power/proc/get_net_label(datum/ai_api_brain/brain, datum/powernet/net)
	if(!net)
		return AI_API_POWER_NO_NET
	return "net [get_net_id(brain, net)]"

/// Returns the power net a machine takes part in, or null. An APC sits on the net of its terminal. An SMES gives its output net; its input is on the net of its terminal.
/datum/ai_api_tool/awareness/power/proc/get_machine_net(obj/machinery/power/machine)
	if(istype(machine, /obj/machinery/power/apc))
		var/obj/machinery/power/apc/apc = machine
		return apc.terminal?.powernet
	return machine.powernet

/// Returns where a thing is relative to the center tile as "east,north" tile offsets with signs, such as "+2,-1".
/datum/ai_api_tool/awareness/power/proc/describe_offset(turf/center, atom/thing)
	var/turf/place = get_turf(thing)
	if(!center || !place)
		return "?"
	var/east = place.x - center.x
	var/north = place.y - center.y
	return "[east >= 0 ? "+" : ""][east],[north >= 0 ? "+" : ""][north]"

/// Returns the scan of what the viewer sees and the visible power machines and cables within range, nearest first, as list(scan, things).
/datum/ai_api_tool/awareness/power/proc/see_power_things(mob/living/silicon/viewer, range)
	var/datum/ai_api_scan/scan = viewer.ai_api_new_scan()
	var/list/power_things = list()
	for(var/atom/movable/thing as anything in scan.collect_all(viewer, range))
		if(istype(thing, /obj/machinery/power) || istype(thing, /obj/structure/cable))
			power_things += thing
	return list(scan, power_things)

/// Returns the machines among the things, in order.
/datum/ai_api_tool/awareness/power/proc/filter_machines(list/things)
	var/list/machines = list()
	for(var/obj/machinery/power/machine in things)
		machines += machine
	return machines

/// Returns the cables among the things, in order.
/datum/ai_api_tool/awareness/power/proc/filter_cables(list/things)
	var/list/cables = list()
	for(var/obj/structure/cable/cable in things)
		cables += cable
	return cables

/// Returns a name that is safe to put in a result: no markers or markup and not too long.
/datum/ai_api_tool/awareness/power/proc/clean_name(name)
	return copytext(ai_api_display_name(name), 1, AI_API_POWER_MAX_NAME_LENGTH)

/// Returns the direction a word names, NONE for the tile the viewer is on, or null if the word is not a direction.
/datum/ai_api_tool/awareness/power/proc/parse_direction(word)
	switch(LOWER_TEXT(word))
		if("north", "n")
			return NORTH
		if("south", "s")
			return SOUTH
		if("east", "e")
			return EAST
		if("west", "w")
			return WEST
		if(AI_API_POWER_DIRECTION_HERE)
			return NONE
	return null

/// Returns the cardinal directions a cable links to, as letters such as "NS". Omni and plain cables alike; "U" and "D" mark cables above and below.
/datum/ai_api_tool/awareness/power/proc/describe_links(obj/structure/cable/cable)
	var/list/letters = list()
	if(cable.linked_dirs & NORTH)
		letters += "N"
	if(cable.linked_dirs & SOUTH)
		letters += "S"
	if(cable.linked_dirs & EAST)
		letters += "E"
	if(cable.linked_dirs & WEST)
		letters += "W"
	if(cable.up)
		letters += "U"
	if(cable.down)
		letters += "D"
	return length(letters) ? letters.Join("") : "-"

/// Returns the colour of a cable as the model should read it.
/datum/ai_api_tool/awareness/power/proc/describe_cable_colour(obj/structure/cable/cable)
	return cable.omni ? "omni" : cable.cable_color

/// Returns the opening sentences of a result: where the viewer is and what the offsets mean.
/datum/ai_api_tool/awareness/power/proc/describe_header(mob/living/silicon/viewer)
	return "[location_prefix] [get_eye_area_name(viewer)]. Offsets are tiles east,north from where you look from."

/// Returns TRUE if a cable ending on this turf is meant to: a grille here (alone or under a window) shocks through the cable on its tile.
/proc/ai_api_cable_end_expected(turf/place)
	return !!(locate(/obj/structure/grille) in place)
