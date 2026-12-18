/**
 * Ends every cyborg tool result with what the model needs to keep its bearings: whether the tool replaced the
 * running background task, and where the cyborg is now.
 *
 * The state block, which also holds the location, is only sent when an event starts a step, so within a chain
 * of tool calls the cyborg would otherwise lose track of where its moves have taken it.
 */
/datum/ai_api_brain/cyborg/run_tool(list/block)
	var/datum/ai_api_tool_result/result = ..()
	var/datum/ai_controller/ai_api_cyborg/controller = ai_api_get_cyborg_controller(pawn)
	var/replaced_note = controller?.take_replaced_note()
	if(replaced_note && !findtext(result.text, replaced_note))
		result.text = "[result.text] [replaced_note]"
	var/location = get_location_text()
	if(location)
		result.text = "[result.text]\n[location]"
	return result
