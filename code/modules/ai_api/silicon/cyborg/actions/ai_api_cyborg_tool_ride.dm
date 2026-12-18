/**
 * Carrying people on the cyborg's back, with the game's own riding code.
 *
 * A person gets on a cyborg through mouse_buckle_handling(): the cyborg drags the person onto itself, as a player
 * cyborg does, or the person climbs on. The riding component throws riders off when the cyborg does the spin emote.
 */

/// Puts a person on the cyborg's back.
/datum/ai_api_tool/borg_action/carry
	name = "cyborg_carry"
	description = "Pick up a person next to you onto your back, the way a player cyborg drags someone onto itself. Only humanlike creatures with hands can ride, and only if your model allows it. Walk with cyborg_move_to, put them down with cyborg_drop_rider. Returns at once; you are told when they are on."

/datum/ai_api_tool/borg_action/carry/build_input_schema()
	return make_schema(list("target" = text_property("Name of the person next to you to put on your back.", AI_API_BORG_MAX_QUERY_LENGTH)), list("target"))

/datum/ai_api_tool/borg_action/carry/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/list/resolved = resolve_named_target(borg, input, "target", "Say who to carry.")
	if(istype(resolved, /datum/ai_api_tool_result))
		return resolved
	var/target_name = resolved[2]
	var/problem = get_carry_problem(borg, resolved[1], target_name)
	if(problem)
		return error(problem)
	borg.set_combat_mode(FALSE) // The buckle code refuses a cyborg in combat mode.
	INVOKE_ASYNC(src, PROC_REF(run_carry), borg, resolved[1], target_name)
	return success("Lifting [target_name] onto your back. You are told when they are on.")

/// Returns why the cyborg cannot carry this target, with what to do about it, or null if it can.
/datum/ai_api_tool/borg_action/carry/proc/get_carry_problem(mob/living/silicon/robot/borg, atom/target, target_name)
	var/mob/living/rider = target
	if(!istype(rider))
		return "[target_name] is not a creature, so it cannot ride on you. Use cyborg_pull to drag objects."
	if(rider in borg.buckled_mobs)
		return "[target_name] is already on your back."
	if(LAZYLEN(borg.buckled_mobs) >= borg.max_buckled_mobs)
		return "You already carry someone. Put them down with cyborg_drop_rider first."
	if(borg.model && !borg.model.allow_riding)
		return "Your model cannot carry riders. Drag them instead with cyborg_pull or cyborg_drag_to."
	if(!HAS_TRAIT(rider, TRAIT_CAN_MOUNT_CYBORGS))
		return "[target_name] cannot ride a cyborg: only humanlike creatures can. Drag them instead with cyborg_pull or cyborg_drag_to."
	if(rider.buckled)
		return "[target_name] is buckled to something else. Unbuckle them first, or drag them with cyborg_pull."
	if(rider.anchored || !borg.Adjacent(rider))
		return "[target_name] is not next to you, or cannot be moved. Walk next to them with cyborg_move_to first."
	return null

/// Puts the rider on through the real buckle code, which may wait a few seconds, then tells the cyborg how it went. Returns TRUE if they are on.
/datum/ai_api_tool/borg_action/carry/proc/run_carry(mob/living/silicon/robot/borg, mob/living/rider, target_name)
	borg.mouse_buckle_handling(rider, borg)
	var/carried = !QDELETED(borg) && !QDELETED(rider) && (rider in borg.buckled_mobs)
	if(QDELETED(borg))
		return FALSE
	if(carried)
		ai_api_cyborg_task_finished(borg, "[target_name] is on your back. Walk with cyborg_move_to; put them down with cyborg_drop_rider.")
	else
		ai_api_cyborg_task_finished(borg, "You could not lift [target_name] onto your back: they moved, were not allowed on, or lack hands to hold on. Check them with cyborg_look, or drag them with cyborg_pull.")
	return carried

/// Puts the riders down without throwing them.
/datum/ai_api_tool/borg_action/drop_rider
	name = "cyborg_drop_rider"
	description = "Gently unbuckle whoever rides on your back, leaving them on your tile. Use it to put a rescued person down."

/datum/ai_api_tool/borg_action/drop_rider/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	if(!LAZYLEN(borg.buckled_mobs))
		return success("Nobody is on your back.")
	var/list/names = list()
	for(var/mob/living/rider as anything in borg.buckled_mobs.Copy())
		if(borg.unbuckle_mob(rider))
			names += strip_html_simple(rider.name, AI_API_BORG_MAX_QUERY_LENGTH)
	if(!length(names))
		return error("You could not put your riders down: they are held on by something. Try again in a moment, or ask your AI on AI Private.")
	return success("Put [english_list(names)] down gently.")

/// Spins, which throws riders off.
/datum/ai_api_tool/borg_action/spin
	name = "cyborg_spin"
	description = "Do the spin emote. Anyone on your back is thrown off, knocked down and sent a few tiles, which can hurt them if they hit something. Use it only when your laws allow you to throw someone off; to put a rescued person down use cyborg_drop_rider." + AI_API_BORG_RIDER_LAW_REMINDER

/datum/ai_api_tool/borg_action/spin/execute(datum/ai_api_brain/brain, list/input)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/list/riders = LAZYCOPY(borg.buckled_mobs)
	borg.set_combat_mode(FALSE) // In combat mode the game throws riders off violently.
	if(!borg.emote(AI_API_BORG_SPIN_EMOTE, intentional = TRUE))
		return error("You cannot spin right now: you did an emote a moment ago, or your actuators are blocked. Try again in a few seconds.")
	if(!length(riders))
		return success("You spin. Nobody was on your back.")
	var/list/names = list()
	for(var/mob/living/rider as anything in riders)
		if(length(names) >= AI_API_BORG_MAX_NAMED_RIDERS)
			break
		names += strip_html_simple(rider.name, AI_API_BORG_MAX_QUERY_LENGTH)
	return success("You spin and throw [english_list(names)] off, knocked down.[AI_API_BORG_RIDER_LAW_REMINDER] Check on them with cyborg_look.")
