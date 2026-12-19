/**
 * Resists, as a player cyborg's Resist button does: climbs out of a sleeper, locker, crate, disposal bin, body bag or
 * any other machine or container it is inside, by the container's own container_resist or, where that is how it opens, relaymove.
 */
/datum/ai_api_tool/borg_action/resist
	name = "cyborg_resist"
	description = "Resist: struggle out of whatever holds you (sleeper, locker, crate, bin, bag, machine). Says if you got out or how long it takes."

/datum/ai_api_tool/borg_action/resist/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_ready_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/atom/movable/container = ai_api_cyborg_container_of(borg)
	if(!container)
		return success("You are not inside anything: you stand at [describe_location(borg)].")
	ai_api_cyborg_leave_container(borg)
	return success(ai_api_cyborg_describe_leaving(borg, container))
