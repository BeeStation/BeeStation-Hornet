///How much power it costs to deconstruct an item.
#define DESTRUCTIVE_ANALYZER_POWER_USAGE (BASE_MACHINE_IDLE_CONSUMPTION * 2.5)

/**
 * ## Destructive Analyzer
 * It is used to destroy hand-held objects and advance technological research.
 */
/obj/machinery/rnd/destructive_analyzer
	name = "destructive analyzer"
	desc = "Learn science by destroying things!"
	icon_state = "d_analyzer"
	base_icon_state = "d_analyzer"
	circuit = /obj/item/circuitboard/machine/destructive_analyzer

/obj/machinery/rnd/destructive_analyzer/add_context_self(datum/screentip_context/context, mob/user)
	if(loaded_item)
		context.add_alt_click_action("Remove Item")
	else if(!isnull(context.held_item))
		context.add_left_click_action("Insert Item")

/obj/machinery/rnd/destructive_analyzer/attackby(obj/item/attacking_item, mob/living/user, list/modifiers)
	if(user.combat_mode)
		return ..()
	if(!is_insertion_ready(user))
		return ..()
	if(!user.transferItemToLoc(attacking_item, src))
		to_chat(user, span_warning("\The [attacking_item] is stuck to your hand, you cannot put it in the [name]!"))
		return TRUE
	busy = TRUE
	loaded_item = attacking_item
	to_chat(user, span_notice("You add the [attacking_item] to the [name]!"))
	z_flick("[base_icon_state]_la", src)
	addtimer(CALLBACK(src, PROC_REF(finish_loading)), 1 SECONDS)
	return TRUE

/obj/machinery/rnd/destructive_analyzer/click_alt(mob/user)
	unload_item()
	return CLICK_ACTION_SUCCESS

/obj/machinery/rnd/destructive_analyzer/update_icon_state()
	icon_state = "[base_icon_state][loaded_item ? "_l" : null]"
	return ..()

/obj/machinery/rnd/destructive_analyzer/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "DestructiveAnalyzer")
		ui.open()

/obj/machinery/rnd/destructive_analyzer/ui_data(mob/user)
	var/list/data = list()
	data["server_connected"] = !!stored_research
	data["node_data"] = list()
	if(loaded_item)
		data["item_icon"] = icon2base64(getFlatIcon(image(icon = loaded_item.icon, icon_state = loaded_item.icon_state), no_anim = TRUE))
		data["indestructible"] = !(loaded_item.resistance_flags & INDESTRUCTIBLE)
		data["loaded_item"] = loaded_item
		data["already_deconstructed"] = !!stored_research.deconstructed_items?[loaded_item.type]
		data["recoverable_points"] = techweb_point_display_generic(SSresearch.techweb_point_items[loaded_item.type])

		var/list/boostable_nodes = SSresearch.techweb_unlock_items[loaded_item.type]
		for(var/node_path in boostable_nodes)
			var/datum/techweb_node/unlockable_node = SSresearch.techweb_nodes[node_path]
			data["node_data"] += list(list(
				"node_name" = unlockable_node.display_name,
				"node_path" = node_path,
				"node_hidden" = !!stored_research.hidden_nodes?[node_path],
			))
	else
		data["loaded_item"] = null
	return data

/obj/machinery/rnd/destructive_analyzer/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("eject_item")
			if(busy)
				balloon_alert(ui.user, "already busy!")
				return TRUE
			if(loaded_item)
				unload_item()
				return TRUE
		if("deconstruct")
			var/node_path = text2path(params["deconstruct_path"])
			if(!try_deconstruct_loaded_item(node_path))
				say("Destructive analysis failed!")
			return TRUE

//This allows people to put syndicate screwdrivers in the machine. Secondary act still passes.
/obj/machinery/rnd/destructive_analyzer/screwdriver_act(mob/living/user, obj/item/tool)
	return FALSE

///Drops the loaded item where it can and nulls it.
/obj/machinery/rnd/destructive_analyzer/proc/unload_item()
	if(!loaded_item)
		return FALSE
	playsound(loc, 'sound/machines/terminal/terminal_insert_disc.ogg', 30, FALSE)
	loaded_item.forceMove(drop_location())
	loaded_item = null
	update_appearance(UPDATE_ICON)
	return TRUE

///Called in a timer callback after loading something into it, this handles resetting the 'busy' state back to its initial state
///So the machine can be used.
/obj/machinery/rnd/destructive_analyzer/proc/finish_loading()
	update_appearance(UPDATE_ICON)
	reset_busy()

/**
 * Destroys an item by going through all its contents (including itself) and calling destroy_item_individual
 * Arguments:
 *
 * * gain_research_points - Whether deconstructing each individual item should check for research points to boost.
 */
/obj/machinery/rnd/destructive_analyzer/proc/destroy_item(gain_research_points = FALSE)
	if(QDELETED(loaded_item) || QDELETED(src))
		return FALSE
	z_flick("[base_icon_state]_process", src)
	busy = TRUE
	addtimer(CALLBACK(src, PROC_REF(reset_busy)), 2.4 SECONDS)
	use_power(DESTRUCTIVE_ANALYZER_POWER_USAGE)
	var/list/all_contents = loaded_item.GetAllContents()
	for(var/innerthing in all_contents)
		destroy_item_individual(innerthing, gain_research_points)

	loaded_item = null
	update_appearance(UPDATE_ICON)
	return TRUE

/**
 * Destroys the individual provided item
 *
 * Arguments:
 * * thing - The thing being destroyed. Generally an object, but it can be a mob too, such as intellicards and pAIs.
 * * gain_research_points - Whether deconstructing this should give research points to the stored techweb, if applicable.
 */
/obj/machinery/rnd/destructive_analyzer/proc/destroy_item_individual(obj/item/thing, gain_research_points = FALSE)
	if(isliving(thing))
		var/mob/living/mob_thing = thing
		if(mob_thing.stat != DEAD)
			mob_thing.investigate_log("has been killed by a destructive analyzer.", INVESTIGATE_DEATHS)
		mob_thing.death()
	var/list/points = SSresearch.techweb_point_items[thing.type]
	if(length(points) && !stored_research.deconstructed_items[thing.type])
		stored_research.deconstructed_items[thing.type] = TRUE
		stored_research.adjust_multiple_points(points)
	qdel(thing)

/**
 * Attempts to destroy the loaded item using a provided techweb node path.
 * If no node path is provided, we will deconstruct for points instead
 *
 * Arguments:
 * * node_path - The techweb node that we're meant to unlock if applicable.
 */
/obj/machinery/rnd/destructive_analyzer/proc/try_deconstruct_loaded_item(node_path)
	if(!istype(loaded_item))
		return FALSE

	if(isnull(node_path))
		return destroy_item(gain_research_points = TRUE)

	if(!stored_research.hidden_nodes[node_path])
		return FALSE

	var/item_type = loaded_item.type
	// no href exploits for you
	if(!(node_path in SSresearch.techweb_unlock_items[item_type]))
		return FALSE

	if(!destroy_item())
		return FALSE
	SSblackbox.record_feedback("nested tally", "item_deconstructed", 1, list("[node_path]", "[item_type]"))
	stored_research.unhide_node(SSresearch.techweb_nodes[node_path])
	return TRUE

#undef DESTRUCTIVE_ANALYZER_POWER_USAGE
