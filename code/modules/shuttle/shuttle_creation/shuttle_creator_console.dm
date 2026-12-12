//============The internal camera console used for designating the area=============
/obj/machinery/computer/camera_advanced/shuttle_creator
	name = "internal shuttle creator console"
	desc = "You should not have access to this, please report this as a bug"
	smoothing_flags = NONE
	smoothing_groups = null
	canSmoothWith = null
	compatible_camera_networks = list()
	use_power = NO_POWER_USE
	smoothing_flags = NONE
	smoothing_groups = null
	canSmoothWith = null

	var/obj/item/shuttle_creator/owner_rsd
	var/datum/action/innate/shuttle_creator/airlock/airlock_action
	var/datum/action/innate/shuttle_creator/modify/modify_action

/obj/machinery/computer/camera_advanced/shuttle_creator/Initialize(mapload)
	. = ..()
	actions += new /datum/action/innate/shuttle_creator/designate_area(src)
	actions += new /datum/action/innate/shuttle_creator/designate_turf(src)
	actions += new /datum/action/innate/shuttle_creator/clear_turf(src)
	actions += new /datum/action/innate/shuttle_creator/reset(src)

	airlock_action = new(src)
	modify_action = new(src)
	actions += airlock_action
	actions += modify_action

/obj/machinery/computer/camera_advanced/shuttle_creator/check_eye(mob/user)
	if(user.incapacitated)
		user.unset_machine()

/obj/machinery/computer/camera_advanced/shuttle_creator/CreateEye()
	eyeobj = new /mob/camera/ai_eye/remote/shuttle_creation(get_turf(owner_rsd))
	eyeobj.origin = src
	eyeobj.use_static = FALSE

/obj/machinery/computer/camera_advanced/shuttle_creator/can_interact(mob/user)
	if(!isliving(user))
		return FALSE
	var/mob/living/L = user
	if(L.incapacitated)
		return FALSE
	return TRUE

/obj/machinery/computer/camera_advanced/shuttle_creator/GrantActions(mob/living/user)
	eyeobj.invisibility = SEE_INVISIBLE_LIVING

	// this sucks. i'm sorry.
	if(owner_rsd.linkedShuttleId)
		actions -= airlock_action
	else
		actions -= modify_action
	. = ..()
	if(owner_rsd.linkedShuttleId)
		actions += airlock_action
	else
		actions += modify_action

/obj/machinery/computer/camera_advanced/shuttle_creator/remove_eye_control(mob/living/user)
	. = ..()
	owner_rsd.overlay_holder.remove_client()
	eyeobj.invisibility = INVISIBILITY_MAXIMUM
	if(user.client)
		user.client.images -= eyeobj.user_image

/obj/machinery/computer/camera_advanced/shuttle_creator/attack_hand(mob/user, list/modifiers)
	if(!is_operational) //you cant use broken machine you chumbis
		return
	if(current_user)
		to_chat(user, "The console is already in use!")
		return
	var/mob/living/L = user
	if(!can_use(user))
		return
	if(!eyeobj)
		CreateEye()
	if(!eyeobj.eye_initialized)
		var/camera_location = get_turf(owner_rsd)
		if(camera_location)
			eyeobj.eye_initialized = TRUE
			give_eye_control(L)
			eyeobj.setLoc(camera_location)
			var/mob/camera/ai_eye/remote/shuttle_creation/shuttle_eye = eyeobj
			shuttle_eye.source_turf = get_turf(user)
		else
			user.unset_machine()
	else
		var/camera_location = get_turf(owner_rsd)
		var/mob/camera/ai_eye/remote/shuttle_creation/eye = eyeobj
		give_eye_control(L)
		if(camera_location)
			eye.source_turf = camera_location
			eyeobj.setLoc(camera_location)
		else
			eyeobj.setLoc(get_turf(eyeobj))
