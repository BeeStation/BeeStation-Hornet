//Xenobio camera eye
/mob/camera/ai_eye/remote/xenobio
	visible_icon = TRUE
	icon = 'icons/mob/cameramob.dmi'
	icon_state = "generic_camera"
	var/allowed_area = null

/mob/camera/ai_eye/remote/xenobio/Initialize(mapload)
	var/area/myarea = get_area(loc)
	if(!(myarea.area_flags & XENOBIOLOGY_CONSOLE_DISALLOWED))
		allowed_area = myarea.name
	. = ..()

/mob/camera/ai_eye/remote/xenobio/setLoc(destination)
	var/area/new_area = get_area(destination)
	return is_valid_area(new_area) ? ..() : FALSE

/mob/camera/ai_eye/remote/xenobio/canZMove(direction, turf/source, turf/target, pre_move = TRUE)
	var/area/new_area = get_area(target)
	return is_valid_area(new_area) ? ..() : FALSE

/// Checks if the camera eye can access this area. This is actually used by Xenobio camera mob.
/mob/camera/ai_eye/remote/proc/is_valid_area(area/new_area)
	return TRUE

/mob/camera/ai_eye/remote/xenobio/is_valid_area(area/new_area)
	return new_area && !(new_area.area_flags & XENOBIOLOGY_CONSOLE_DISALLOWED) && (new_area.name == allowed_area || (new_area.area_flags & XENOBIOLOGY_COMPATIBLE))


//Xenobio control console
/obj/machinery/computer/camera_advanced/xenobio
	name = "slime management console"
	desc = "A computer used for remotely handling slimes."
	compatible_camera_networks = null // Will take the area's camera networks on Initialize()
	circuit = /obj/item/circuitboard/computer/xenobiology

	/// Weakref to the monkey recycler connected to this console.
	var/datum/weakref/connected_recycler_ref
	/// The slimes stored inside the console
	var/list/stored_slimes
	/// The single slime potion stored inside the console
	var/obj/item/slimepotion/slime/current_potion
	/// The maximum amount of slimes that fit in the machine
	var/max_slimes = 5
	/// The amount of monkey cubes inside the machine
	var/stored_monkeys = 0

	icon_screen = "slime_comp"
	icon_keyboard = "rd_key"

	light_color = LIGHT_COLOR_PINK

	reveal_camera_mob = TRUE
	camera_mob_icon_state = "xeno"

	create_camera_mob_on_computer = TRUE

/obj/machinery/computer/camera_advanced/xenobio/Initialize(mapload)
	. = ..()
	actions += new /datum/action/innate/slime_place(src)
	actions += new /datum/action/innate/slime_pick_up(src)
	actions += new /datum/action/innate/feed_slime(src)
	actions += new /datum/action/innate/monkey_recycle(src)
	actions += new /datum/action/innate/slime_scan(src)
	actions += new /datum/action/innate/feed_potion(src)
	actions += new /datum/action/innate/hotkey_help(src)

	stored_slimes = list()

/obj/machinery/computer/camera_advanced/xenobio/LateInitialize(mapload)
	. = ..()
	var/area/myarea = get_area(src)
	for(var/obj/machinery/monkey_recycler/recycler as anything in GLOB.monkey_recyclers)
		if(get_area(recycler) == myarea)
			connected_recycler_ref = WEAKREF(recycler)
			break
	compatible_camera_networks = myarea.camera_networks.Copy()

/obj/machinery/computer/camera_advanced/xenobio/Destroy()
	QDEL_NULL(current_potion)
	var/atom/drop_loc = drop_location()
	for(var/mob/living/basic/slime/stored_slime as anything in stored_slimes)
		stored_slime.forceMove(drop_loc)
	stored_slimes = null
	return ..()

/obj/machinery/computer/camera_advanced/xenobio/examine(user)
	. = ..()
	var/area/myarea = get_area(src)
	if(myarea.area_flags & XENOBIOLOGY_CONSOLE_DISALLOWED)
		. += span_warning("[get_area_name(myarea)] lacks xenobiological compatibility. The console will not work here!")

/obj/machinery/computer/camera_advanced/xenobio/Entered(atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	. = ..()
	if(isslime(arrived))
		var/mob/living/basic/slime/new_slime = arrived
		new_slime.apply_status_effect(/datum/status_effect/grouped/stasis, XENOBIO_CONSOLE_TRAIT)
		stored_slimes += new_slime

/obj/machinery/computer/camera_advanced/xenobio/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == current_potion)
		current_potion = null
	if(isslime(gone))
		var/mob/living/basic/slime/leaving_slime = gone
		leaving_slime.remove_status_effect(/datum/status_effect/grouped/stasis, XENOBIO_CONSOLE_TRAIT)
		leaving_slime.handle_slime_stasis()
		stored_slimes -= leaving_slime

/obj/machinery/computer/camera_advanced/xenobio/CreateEye()
	eyeobj = new /mob/camera/ai_eye/remote/xenobio(get_turf(src))
	eyeobj.origin = src
	eyeobj.icon = camera_mob_icon
	eyeobj.icon_state = camera_mob_icon_state
	RevealCameraMob()

/obj/machinery/computer/camera_advanced/xenobio/give_eye_control(mob/user)
	if(!eyeobj)
		return
	var/area/myarea = get_area(src)
	if(!myarea)
		return
	if(myarea.area_flags & XENOBIOLOGY_CONSOLE_DISALLOWED)
		to_chat(user, span_warning("[get_area_name(myarea)] lacks xenobiological compatibility. The console will not work here!"))
		return
	if(!eyeobj.is_valid_area(get_area(eyeobj)))
		eyeobj.abstract_move(get_turf(src))
	..()

/obj/machinery/computer/camera_advanced/xenobio/GrantActions(mob/living/user)
	. = ..()
	RegisterSignal(user, COMSIG_MOB_CTRL_CLICKED, PROC_REF(user_ctrl_click))
	RegisterSignal(user, COMSIG_MOB_ALTCLICKON, PROC_REF(user_alt_click))
	RegisterSignal(user, COMSIG_CLICK_SHIFT, PROC_REF(user_shift_click))

/obj/machinery/computer/camera_advanced/xenobio/remove_eye_control(mob/living/user)
	UnregisterSignal(user, list(
		COMSIG_MOB_CTRL_CLICKED,
		COMSIG_MOB_ALTCLICKON,
		COMSIG_CLICK_SHIFT,
	))
	return ..()

/obj/machinery/computer/camera_advanced/xenobio/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	// Handles inserting a slime potion into the console, potentially swapping out an existing one.
	if(istype(tool, /obj/item/slimepotion/slime))
		if(!user.transferItemToLoc(tool, src))
			return ITEM_INTERACT_BLOCKING

		if(QDELETED(current_potion))
			to_chat(user, span_notice("You load [tool] into the console's potion slot."))
		else
			to_chat(user, span_notice("You swap out [src]'s potion out with [tool]."))
			try_put_in_hand(current_potion, user)

		current_potion = tool
		return ITEM_INTERACT_SUCCESS

	// Handles inserting a monkey cube into the console.
	if(istype(tool, /obj/item/food/monkeycube))
		stored_monkeys++
		to_chat(user, span_notice("You feed [tool] to [src]. It now has [stored_monkeys] monkey cubes stored."))
		qdel(tool)
		return ITEM_INTERACT_SUCCESS

	// Handles inserting any monkey cubes stored in the tool into the console.
	if(istype(tool, /obj/item/storage/bag) || istype(tool, /obj/item/storage/box/monkeycubes))
		var/loaded_any = FALSE
		for(var/obj/item/food/monkeycube/cube in tool.contents)
			loaded_any = TRUE
			stored_monkeys++
			qdel(cube)
		if(!loaded_any)
			return ITEM_INTERACT_BLOCKING
		to_chat(user, span_notice("You fill [src] with the monkey cubes stored in [tool]. [src] now has [stored_monkeys] monkey cubes stored."))
		return ITEM_INTERACT_SUCCESS

	return NONE

REGISTER_BUFFER_HANDLER(/obj/machinery/computer/camera_advanced/xenobio)

DEFINE_BUFFER_HANDLER(/obj/machinery/computer/camera_advanced/xenobio)
	var/datum/weakref/buffer_weakref = WEAKREF(buffer)
	if (istype(buffer, /obj/machinery/monkey_recycler) && connected_recycler_ref != buffer_weakref)
		balloon_alert(user, "linked recycler")
		connected_recycler_ref = buffer_weakref
		return COMPONENT_BUFFER_RECEIVED
	return NONE

/// Validates whether the target turf can be interacted with.
/obj/machinery/computer/camera_advanced/xenobio/proc/validate_turf(mob/living/user, turf/open/target_turf)
	if(!GLOB.cameranet.checkTurfVis(target_turf))
		target_turf.balloon_alert(user, "outside of view!")
		return FALSE

	var/area/turfarea = get_area(target_turf)
	var/mob/camera/ai_eye/remote/xenobio/remote_eye = user.remote_control
	if(turfarea.name != remote_eye.allowed_area && !(turfarea.area_flags & XENOBIOLOGY_COMPATIBLE))
		target_turf.balloon_alert(user, "invalid area!")
		return FALSE

	return TRUE

///Places every slime in storage on target turf
/obj/machinery/computer/camera_advanced/xenobio/proc/slime_place(turf/open/target_turf)
	for(var/mob/living/basic/slime/stored_slime as anything in stored_slimes)
		stored_slime.forceMove(target_turf)
		stored_slime.visible_message(span_notice("[stored_slime] warps in!"))

///Places every slime not controlled by a player into the internal storage, respecting its limits
///Returns TRUE to signal it hitting the limit, in case its being called from a loop and we want it to stop
/obj/machinery/computer/camera_advanced/xenobio/proc/slime_pickup(mob/living/user, mob/living/basic/slime/target_slime)
	if(target_slime in stored_slimes)
		// It's possible for this proc to be called on a slime that's already being picked up,
		// so we need to check whether we already have to avoid duplicate entries.
		return FALSE
	if(stored_slimes.len >= max_slimes)
		to_chat(user, span_warning("Slime storage is full."))
		return TRUE
	if(target_slime.ckey)
		to_chat(user, span_warning("The slime wiggled free!"))
		return FALSE
	if(target_slime.buckled)
		target_slime.stop_feeding(silent = TRUE)
	target_slime.visible_message(span_notice("[target_slime] vanishes in a flash of light!"))
	target_slime.forceMove(src)

	return FALSE

///Places one monkey, if possible
/obj/machinery/computer/camera_advanced/xenobio/proc/feed_slime(mob/living/user, turf/open/target_turf)
	if(stored_monkeys < 1)
		to_chat(user, span_warning("[src] needs to have at least 1 monkey stored. Currently has [stored_monkeys] monkeys stored."))
		return

	var/mob/living/carbon/monkey/food = new(target_turf, TRUE, user)
	if (QDELETED(food))
		return

	food.apply_status_effect(/datum/status_effect/slime_food, user)
	stored_monkeys--
	stored_monkeys = round(stored_monkeys, 0.1) //Prevents rounding errors
	to_chat(user, span_notice("[src] now has [stored_monkeys] monkeys stored."))

/// Check whether we can recycle monkeys at all. Optionally, displays a balloon alert over a target atom for feedback.
/obj/machinery/computer/camera_advanced/xenobio/proc/can_recycle_monkeys(mob/living/user, atom/target_atom)
	PRIVATE_PROC(TRUE)
	var/obj/machinery/monkey_recycler/connected_recycler = connected_recycler_ref?.resolve()
	if(isnull(connected_recycler))
		to_chat(user, span_warning("There is no connected monkey recycler. Use a multitool to link one."))
		if(target_atom)
			target_atom.balloon_alert(user, "no recycler linked!")
		return FALSE
	return TRUE

/// Check whether we can recycle the target monkey. Optionally takes in a user to display errors to.
/obj/machinery/computer/camera_advanced/xenobio/proc/can_recycle_target_monkey(mob/living/carbon/monkey/target_monkey, mob/living/user)
	PRIVATE_PROC(TRUE)
	if(!ismonkey(target_monkey))
		if(user)
			target_monkey.balloon_alert(user, "not a monkey!")
		return FALSE
	if(target_monkey.stat != DEAD)
		if(user)
			target_monkey.balloon_alert(user, "not dead!")
		return FALSE
	return TRUE

/// Attempts to recycle any monkeys on the targeted turf.
/obj/machinery/computer/camera_advanced/xenobio/proc/try_recycle_monkeys_on_turf(mob/living/user, turf/target_turf)
	if(!can_recycle_monkeys(user, target_turf))
		return FALSE

	var/monkey_found = FALSE
	for(var/mob/living/carbon/monkey/target_monkey in target_turf)
		if(!can_recycle_target_monkey(target_monkey))
			continue
		recycle_monkey(target_monkey, user)
		monkey_found = TRUE
	if(monkey_found)
		to_chat(user, span_notice("[src] now has [stored_monkeys] monkey cubes stored."))
	return monkey_found

/// Attempts to recycle the targeted human.
/obj/machinery/computer/camera_advanced/xenobio/proc/try_recycle_target_monkey(mob/living/user, mob/living/carbon/monkey/target_monkey, silence_errors = FALSE)
	if(!can_recycle_target_monkey(target_monkey, user))
		return FALSE
	if(!can_recycle_monkeys(user, target_monkey))
		return FALSE
	recycle_monkey(target_monkey, user)
	to_chat(user, span_notice("[src] now has [stored_monkeys] monkey cubes stored."))
	return TRUE

/// Recycles a given monkey.
/obj/machinery/computer/camera_advanced/xenobio/proc/recycle_monkey(mob/living/carbon/monkey/target_monkey, mob/living/user)
	var/obj/machinery/monkey_recycler/connected_recycler = connected_recycler_ref?.resolve()
	if(isnull(connected_recycler))
		return

	target_monkey.visible_message(span_notice("[target_monkey] vanishes as [target_monkey.p_theyre()] reclaimed for recycling!"))
	connected_recycler.use_power(500 WATT)
	stored_monkeys += connected_recycler.cube_production
	stored_monkeys = round(stored_monkeys, 0.1) //Prevents rounding errors
	qdel(target_monkey)

/datum/action/innate/slime_place
	name = "Place Slimes"
	button_icon = 'icons/hud/actions/actions_silicon.dmi'
	button_icon_state = "slime_down"

/datum/action/innate/slime_place/on_activate()
	if(!master || !isliving(owner))
		return
	var/mob/living/living_owner = owner
	var/turf/eye_turf = get_turf(living_owner.remote_control)
	var/obj/machinery/computer/camera_advanced/xenobio/xeno_console = master

	if(!xeno_console.validate_turf(owner, eye_turf))
		return

	xeno_console.slime_place(eye_turf)

/datum/action/innate/slime_pick_up
	name = "Pick up Slime"
	button_icon = 'icons/hud/actions/actions_silicon.dmi'
	button_icon_state = "slime_up"

/datum/action/innate/slime_pick_up/on_activate()
	if(!master || !isliving(owner))
		return
	var/mob/living/living_owner = owner
	var/turf/eye_turf = get_turf(living_owner.remote_control)
	var/obj/machinery/computer/camera_advanced/xenobio/xeno_console = master

	if(!xeno_console.validate_turf(living_owner, eye_turf))
		return

	for(var/mob/living/basic/slime/target_slime in eye_turf)
		if(xeno_console.slime_pickup(living_owner, target_slime)) ///Returns true if we hit our slime pickup limit
			break

/datum/action/innate/feed_slime
	name = "Feed Slimes"
	button_icon = 'icons/hud/actions/actions_silicon.dmi'
	button_icon_state = "monkey_down"

/datum/action/innate/feed_slime/on_activate()
	if(!master || !isliving(owner))
		return
	var/mob/living/living_owner = owner
	var/turf/eye_turf = get_turf(living_owner.remote_control)
	var/obj/machinery/computer/camera_advanced/xenobio/xeno_console = master

	if(!xeno_console.validate_turf(living_owner, eye_turf))
		return

	xeno_console.feed_slime(living_owner, eye_turf)

/datum/action/innate/monkey_recycle
	name = "Recycle Monkeys"
	button_icon = 'icons/hud/actions/actions_silicon.dmi'
	button_icon_state = "monkey_up"

/datum/action/innate/monkey_recycle/on_activate(mob/user, atom/target)
	if(!master || !isliving(owner))
		return
	var/mob/living/living_owner = owner
	var/turf/eye_turf = get_turf(living_owner.remote_control)
	var/obj/machinery/computer/camera_advanced/xenobio/xeno_console = master

	if(!xeno_console.validate_turf(living_owner, eye_turf))
		return

	xeno_console.try_recycle_monkeys_on_turf(living_owner, eye_turf)

/datum/action/innate/slime_scan
	name = "Scan Slime"
	button_icon = 'icons/hud/actions/actions_silicon.dmi'
	button_icon_state = "slime_scan"

/datum/action/innate/slime_scan/on_activate()
	if(!master || !isliving(owner))
		return
	var/mob/living/living_owner = owner
	var/turf/eye_turf = get_turf(living_owner.remote_control)
	var/obj/machinery/computer/camera_advanced/xenobio/xeno_console = master

	if(!xeno_console.validate_turf(living_owner, eye_turf))
		return

	for(var/mob/living/basic/slime/scanned_slime in eye_turf)
		slime_scan(scanned_slime, living_owner)

/datum/action/innate/feed_potion
	name = "Apply Potion"
	button_icon = 'icons/hud/actions/actions_silicon.dmi'
	button_icon_state = "slime_potion"

/datum/action/innate/feed_potion/on_activate()
	if(!master || !isliving(owner))
		return

	var/mob/living/living_owner = owner
	var/turf/eye_turf = get_turf(living_owner.remote_control)
	var/obj/machinery/computer/camera_advanced/xenobio/xeno_console = master

	if(!xeno_console.validate_turf(owner, eye_turf))
		return

	if(QDELETED(xeno_console.current_potion))
		to_chat(owner, span_warning("No potion loaded."))
		return

	for(var/mob/living/basic/slime/potioned_slime in eye_turf)
		xeno_console.current_potion.interact_with_atom(potioned_slime, living_owner)
		break

/datum/action/innate/hotkey_help
	name = "Hotkey Help"
	button_icon = 'icons/hud/actions/actions_silicon.dmi'
	button_icon_state = "hotkey_help"

/datum/action/innate/hotkey_help/on_activate()
	if(!master || !isliving(owner))
		return

	var/static/assembled_text
	if(!assembled_text)
		var/list/render_list = list(
			"<b>Click shortcuts:</b>",
			"&bull; Shift-click a slime to pick it up, or the floor to drop all held slimes.",
			"&bull; Ctrl-click a slime to scan it.",
			"&bull; Alt-click a slime to feed it a potion.",
			"&bull; Ctrl-click a dead monkey to recycle it, or the floor to place a new monkey.",
		)
		assembled_text = examine_block(jointext(render_list, "\n"))

	to_chat(owner, assembled_text)

/// Feeds a stored potion to a slime
/obj/machinery/computer/camera_advanced/xenobio/proc/user_alt_click(mob/living/user, atom/target)
	SIGNAL_HANDLER

	if(!isslime(target))
		return NONE

	var/turf/slime_turf = get_turf(target)
	if(!validate_turf(user, slime_turf))
		return COMSIG_MOB_CANCEL_CLICKON

	if(QDELETED(current_potion))
		to_chat(user, span_warning("No potion loaded."))
		return COMSIG_MOB_CANCEL_CLICKON

	INVOKE_ASYNC(current_potion, TYPE_PROC_REF(/obj/item/slimepotion/slime, interact_with_atom), target, user)
	return COMSIG_MOB_CANCEL_CLICKON

/// Handles console user shift-clicking
/obj/machinery/computer/camera_advanced/xenobio/proc/user_shift_click(mob/living/user, atom/target)
	SIGNAL_HANDLER

	// Picks up a slime, and places them in the internal storage.
	if(isslime(target))
		if(validate_turf(user, get_turf(target)))
			slime_pickup(user, target)
		return COMSIG_MOB_CANCEL_CLICKON

	// Places all slimes from the internal storage.
	if(isopenturf(target))
		if(validate_turf(user, target))
			slime_place(target)
		return COMSIG_MOB_CANCEL_CLICKON
	return NONE

/// Handles console user ctrl-clicking, forwards to other procs based on target type.
/obj/machinery/computer/camera_advanced/xenobio/proc/user_ctrl_click(mob/living/user, atom/target)
	SIGNAL_HANDLER

	// Attempts to recycle all monkeys on the turf, otherwise places a monkey from the internal storage.
	if(isopenturf(target))
		// Attempt to recycle any monkeys on the turf first.
		if(validate_turf(user, target) && !try_recycle_monkeys_on_turf(user, target))
			feed_slime(user, target)
		return COMSIG_MOB_CANCEL_CLICKON

	// Picks up a dead monkey for recycling.
	if(ismonkey(target))
		if(validate_turf(user, get_turf(target)))
			try_recycle_target_monkey(user, target)
		return COMSIG_MOB_CANCEL_CLICKON

	// Scans the target slime.
	if(isslime(target))
		if(validate_turf(user, get_turf(target)))
			slime_scan(target, user)
		return COMSIG_MOB_CANCEL_CLICKON
	return NONE
