// How camera_search reads and writes what it found.

/// Returns what a camera shows a person wearing and holding, as items: the visible clothing, the uniform and shoes the suit does not hide, the back item and the held items. A creature with no clothes slots has only what it holds.
/datum/ai_api_tool/awareness/camera_search/proc/get_search_gear(mob/living/carbon/person)
	var/list/items = list()
	if(ishuman(person))
		var/mob/living/carbon/human/human = person
		items += get_visible_gear(human)
		items += get_covered_gear(human)
	for(var/obj/item/held in person.held_items)
		items += held
	return items

/// Returns the uniform, shoes and back item of a person that an examine shows: a suit hides the uniform and shoes it covers.
/datum/ai_api_tool/awareness/camera_search/proc/get_covered_gear(mob/living/carbon/human/person)
	var/list/items = list()
	var/hidden = person.wear_suit ? person.wear_suit.flags_inv : NONE
	if(person.w_uniform && !(hidden & HIDEJUMPSUIT))
		items += person.w_uniform
	if(person.shoes && !(hidden & HIDESHOES))
		items += person.shoes
	if(person.back)
		items += person.back
	return items

/// Returns one line for a hit: handle, name, job if an ID shows, kind, place, whether it moves or is dead, and a note on its gear.
/datum/ai_api_tool/awareness/camera_search/proc/describe_hit(mob/living/silicon/ai/viewer, atom/movable/thing, kind)
	var/list/status = list()
	if(world.time - thing.last_move_time < AI_API_SEARCH_MOVING_WINDOW && thing.last_move)
		status += "moving"
	if(isliving(thing))
		var/mob/living/creature = thing
		if(creature.stat == DEAD)
			status += "dead"
	var/job = get_visible_job(thing)
	var/note = describe_note(thing)
	return "[handle_tag(viewer, thing)] [ai_api_display_name(thing.name)][job ? " ([job])" : ""] | [get_kind_word(thing, kind)] | [get_area_name(thing, TRUE)] [ai_api_coord_text(thing)][length(status) ? " | [status.Join(", ")]" : ""][note ? " | [note]" : ""]"

/// Returns the job on the ID a person wears in view, or null.
/datum/ai_api_tool/awareness/camera_search/proc/get_visible_job(atom/movable/thing)
	if(!ishuman(thing))
		return null
	var/mob/living/carbon/human/person = thing
	var/obj/item/card/id/id = person.wear_id?.GetID()
	return id ? ai_api_display_name(id.get_assignment()) : null

/// Returns the kind of a thing as a word: human, silicon, bot, mech or creature for those, else the kind that was searched.
/datum/ai_api_tool/awareness/camera_search/proc/get_kind_word(atom/movable/thing, search_kind)
	if(ishuman(thing))
		return AI_API_SEARCH_KIND_HUMAN
	if(issilicon(thing))
		return AI_API_SEARCH_KIND_SILICON
	if(isbot(thing))
		return AI_API_SEARCH_KIND_BOT
	if(ismecha(thing))
		return AI_API_SEARCH_KIND_MECH
	return isliving(thing) ? "creature" : search_kind

/// Returns a short note on what a person wears and holds (see describe_gear), cut to AI_API_SEARCH_NOTE_MAX_LENGTH, or null.
/datum/ai_api_tool/awareness/camera_search/proc/describe_note(atom/movable/thing)
	var/note = ismachinery(thing) ? describe_machine(thing) : describe_gear(thing)
	if(!note)
		return null
	return length(note) > AI_API_SEARCH_NOTE_MAX_LENGTH ? "[copytext(note, 1, AI_API_SEARCH_NOTE_MAX_LENGTH)]..." : note

/// Returns the pressure a canister's gauge shows, so a full one is told from an empty one.
/datum/ai_api_tool/awareness/camera_search/proc/describe_canister(obj/machinery/portable_atmospherics/canister/canister)
	return "[round(canister.air_contents.return_pressure())] kPa"

/// Returns the state of a machine as a camera or a look shows it: unpowered, broken, emagged, or a canister's pressure. Null if there is nothing to say.
/datum/ai_api_tool/awareness/camera_search/proc/describe_machine(obj/machinery/machine)
	var/list/states = list()
	if(machine.machine_stat & NOPOWER)
		states += "unpowered"
	if(machine.machine_stat & BROKEN)
		states += "broken"
	if(machine.obj_flags & EMAGGED)
		states += "emagged"
	if(istype(machine, /obj/machinery/portable_atmospherics/canister))
		states += describe_canister(machine)
	return length(states) ? states.Join(", ") : null
