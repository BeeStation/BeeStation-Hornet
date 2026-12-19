/// Lets a cyborg give up the need it holds, or say that it could not find it, so the board re-checks it instead of sending the cyborg back.
/datum/ai_api_tool/borg_action/drop_need
	name = "cyborg_drop_need"
	description = "Give up the need you hold. not_found true says you went there and could not find it: it is re-checked, closed if gone, else hidden for a while."

/datum/ai_api_tool/borg_action/drop_need/build_input_schema()
	return make_schema(list("not_found" = list("type" = "boolean", "description" = "True if you went there and could not find it.")))

/datum/ai_api_tool/borg_action/drop_need/execute(datum/ai_api_brain/brain, list/input)
	RETURN_TYPE(/datum/ai_api_tool_result)
	var/mob/living/silicon/robot/borg = get_charged_borg(brain)
	if(istype(borg, /datum/ai_api_tool_result))
		return borg
	var/not_found = get_bool_arg(input, "not_found", FALSE)
	if(isnull(not_found))
		return error("not_found must be true or false. Usage: cyborg_drop_need, with not_found true if you could not find it.")
	var/datum/ai_api_needs_board/board = SSai_api.get_needs_board()
	var/datum/ai_api_need/need = board.get_claimed_by(brain)
	if(!need)
		return error("You hold no need. Take one from your context with cyborg_take_need.")
	if(!not_found)
		board.release(need)
		return success("Gave up [need.id]. It is open to others. Take another need from your context.")
	if(board.report_not_found(need) == "closed")
		return success("[need.id] is closed: it is gone, sealed, or reported missing twice. Take another need from your context.")
	return success("[need.id] is open again, but hidden from the list for a while. Take another need from your context.")
