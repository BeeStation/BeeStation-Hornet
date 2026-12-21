/obj/machinery/computer/camera_advanced/abductor
	name = "Human Observation Console"
	icon = 'icons/obj/abductor.dmi'
	icon_state = "camera"
	base_icon_state = null

	lock_override = CAMERA_LOCK_STATION
	smoothing_flags = NONE
	smoothing_groups = null
	canSmoothWith = null
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | ACID_PROOF

	reveal_camera_mob = TRUE
	compatible_camera_networks = list(CAMERA_NETWORK_STATION)
	camera_mob_icon_state = "abductor_camera"

	// Set in 'console.dm'
	var/obj/machinery/abductor/console/console
	var/team_number = 0
	/// We can't create our actions until after LateInitialize
	/// So we instead do it on the first call to GrantActions
	var/actions_created = FALSE

/obj/machinery/computer/camera_advanced/abductor/Destroy()
	if(console)
		console.camera = null
		console = null
	return..()

/obj/machinery/computer/camera_advanced/abductor/GrantActions(mob/living/carbon/user)
	if(!actions_created)
		actions_created = TRUE
		actions += new /datum/action/innate/teleport_in(console.pad)
		actions += new /datum/action/innate/teleport_out(console)
		actions += new /datum/action/innate/teleport_self(console.pad)
		actions += new /datum/action/innate/vest_mode_swap(console)
		actions += new /datum/action/innate/vest_disguise_swap(console)
		actions += new /datum/action/innate/set_droppoint(console)
	return ..()

/obj/machinery/computer/camera_advanced/abductor/proc/IsScientist(mob/living/carbon/human/H)
	return HAS_TRAIT(H, TRAIT_ABDUCTOR_SCIENTIST_TRAINING)

/datum/action/innate/teleport_in
	name = "Send To"
	button_icon = 'icons/hud/actions/actions_minor_antag.dmi'
	button_icon_state = "beam_down"
	///Is the amount of time required between uses
	var/abductor_pad_cooldown = 8 SECONDS
	///Is used to compare to world.time in order to determine if the action should early return
	var/use_delay

/datum/action/innate/teleport_in/Activate()
	if(!target || !iscarbon(owner))
		return
	if(world.time < use_delay)
		to_chat(owner, span_warning("You must wait [DisplayTimeText(use_delay - world.time)] to use the [target] again!"))
		return
	var/mob/living/carbon/human/C = owner
	var/mob/camera/ai_eye/remote/remote_eye = C.remote_control
	var/obj/machinery/abductor/pad/P = target
	var/turf/target_loc = get_turf(remote_eye)

	if(istype(get_area(target_loc), /area/station/ai_monitored))
		to_chat(owner, span_warning("Due to significant interference, this area cannot be warped to!"))
		return

	var/specimin_nearby = FALSE
	var/agent_nearby = FALSE
	for(var/mob/living/carbon/human/specimin in view(5, target_loc))
		//They are an abductor agent, we can always go near them
		if (isabductor(specimin))
			agent_nearby = TRUE
			break
		var/obj/item/organ/heart/gland/temp = locate() in specimin.internal_organs
		//Not a specimin
		if(istype(temp))
			continue
		//No heart, not considered a specimin
		if (!specimin.get_organ_slot(ORGAN_SLOT_HEART))
			continue
		//Technically a specimin, however we should avoid meta tactics
		if (!specimin.client)
			continue
		specimin_nearby = TRUE

	if (specimin_nearby && !agent_nearby)
		to_chat(owner, span_warning("You cannot warp to this location, an unprocessed specimen might spot you, tampering with the experiment!"))
		return

	use_delay = (world.time + abductor_pad_cooldown)

	if(GLOB.cameranet.checkTurfVis(remote_eye.loc))
		P.PadToLoc(remote_eye.loc)

/datum/action/innate/teleport_out
	name = "Retrieve"
	button_icon = 'icons/hud/actions/actions_minor_antag.dmi'
	button_icon_state = "beam_up"

/datum/action/innate/teleport_out/Activate()
	if(!target || !iscarbon(owner))
		return
	var/obj/machinery/abductor/console/console = target

	console.TeleporterRetrieve()

/datum/action/innate/teleport_self
	name = "Send Self"
	button_icon = 'icons/hud/actions/actions_minor_antag.dmi'
	button_icon_state = "beam_down"
	var/teleport_self_cooldown = 9 SECONDS
	var/use_delay

/datum/action/innate/teleport_self/Activate()
	if(!target || !iscarbon(owner))
		return
	if(world.time < use_delay)
		to_chat(owner, span_warning("You can only teleport to one place at a time!"))
		return
	var/mob/living/carbon/human/C = owner
	var/mob/camera/ai_eye/remote/remote_eye = C.remote_control
	var/obj/machinery/abductor/pad/P = target
	var/turf/target_loc = get_turf(remote_eye)

	if(istype(get_area(target_loc), /area/station/ai_monitored))
		to_chat(owner, span_warning("Due to significant interference, this area cannot be warped to!"))
		return

	var/specimin_nearby = FALSE
	var/agent_nearby = FALSE
	for(var/mob/living/carbon/human/specimin in view(5, target_loc))
		//They are an abductor agent, we can always go near them
		if (isabductor(specimin))
			agent_nearby = TRUE
			break
		var/obj/item/organ/heart/gland/temp = locate() in specimin.internal_organs
		//Not a specimin
		if(istype(temp))
			continue
		//No heart, not considered a specimin
		if (!specimin.get_organ_slot(ORGAN_SLOT_HEART))
			continue
		//Technically a specimin, however we should avoid meta tactics
		if (!specimin.client)
			continue
		specimin_nearby = TRUE

	if (specimin_nearby && !agent_nearby)
		to_chat(owner, span_warning("You cannot warp to this location, an unprocessed specimen might spot you, tampering with the experiment!"))
		return

	use_delay = (world.time + teleport_self_cooldown)

	if(GLOB.cameranet.checkTurfVis(remote_eye.loc))
		P.MobToLoc(remote_eye.loc,C)

/datum/action/innate/vest_mode_swap
	name = "Switch Vest Mode"
	button_icon = 'icons/hud/actions/actions_minor_antag.dmi'
	button_icon_state = "vest_mode"

/datum/action/innate/vest_disguise_swap/Activate()
	if(!target || !iscarbon(owner))
		return
	var/obj/machinery/abductor/console/console = target
	console.FlipVest()


/datum/action/innate/vest_disguise_swap
	name = "Switch Vest Disguise"
	button_icon = 'icons/hud/actions/actions_minor_antag.dmi'
	button_icon_state = "vest_disguise"

/datum/action/innate/vest_disguise_swap/Activate()
	if(!target || !iscarbon(owner))
		return
	var/obj/machinery/abductor/console/console = target
	console.SelectDisguise(remote=1)

/datum/action/innate/set_droppoint
	name = "Set Experiment Release Point"
	button_icon = 'icons/hud/actions/actions_minor_antag.dmi'
	button_icon_state = "set_drop"

/datum/action/innate/set_droppoint/Activate()
	if(!target || !iscarbon(owner))
		return

	var/mob/living/carbon/human/C = owner
	var/mob/camera/ai_eye/remote/remote_eye = C.remote_control

	var/obj/machinery/abductor/console/console = target
	console.SetDroppoint(remote_eye.loc,owner)
