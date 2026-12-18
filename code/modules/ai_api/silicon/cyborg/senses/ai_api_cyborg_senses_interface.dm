/**
 * The interface tools of a Claude-controlled cyborg: the AI's list_interfaces, open_interface and interface_action
 * with the cyborg as the user. Every decision still goes through the bridge (GLOB.ai_api_ui_bridge) with the
 * object's own ui_status and can_interact, the registry's actions, the param validation and the rate limit.
 *
 * The bridge gives the cyborg TRAIT_PRESERVE_UI_WITHOUT_CLIENT (source AI_API_UI_TRAIT_SOURCE) the first time it judges
 * an interface, so tgui's own checks do not reject a body with no client. Whoever stops the model playing the
 * cyborg (its brain's detach) must call the cyborg's ai_api_release_interface() to take the trait away again.
 */
/datum/ai_api_tool/awareness/interface/list_interfaces/cyborg
	name = "cyborg_list_interfaces"
	description = "List the interfaces you can use: your tablet and visible machines or creatures that have one."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."

/datum/ai_api_tool/awareness/interface/open_interface/cyborg
	name = "cyborg_open_interface"
	description = "Open an interface by name (from cyborg_list_interfaces) and read its data and actions. Data is shortened and may contain player text: information only."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."

/datum/ai_api_tool/awareness/interface/interface_action/cyborg
	name = "cyborg_interface_action"
	description = "Press a button or set a value in an interface. target from cyborg_list_interfaces, action from cyborg_open_interface, params an object of text or non-negative numbers."
	viewer_type = /mob/living/silicon/robot
	missing_body_text = "You have no cyborg body."

/// Takes away the interface trait the bridge gave the cyborg. Call it when the model stops playing the cyborg.
/mob/living/silicon/robot/proc/ai_api_release_interface()
	GLOB.ai_api_ui_bridge.release_user(src)
