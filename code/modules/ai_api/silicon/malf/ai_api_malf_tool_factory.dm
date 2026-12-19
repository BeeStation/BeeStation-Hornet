// Placing the Robotic Factory with malf_use_ability. Needs a confirmation because it ends shunting for good.

/// Places the factory on the tile "x,y" the eye sees. Needs confirm, because the game removes shunting for good.
/datum/ai_api_tool/malf/use_ability/proc/use_factory(mob/living/silicon/ai/ai, datum/action/innate/ai/place_transformer/ability, target_text, confirm)
	var/turf/eye_turf = get_turf(ai.eyeobj)
	var/turf/middle = eye_turf ? ai_api_parse_coords(target_text, eye_turf.z) : null
	if(!middle)
		return error("[ability.name] needs \"target\": the centre tile \"x,y\" on your eye's level, with three clear floor tiles in a row from west to east, all on camera.")
	var/problem = ai_api_get_factory_problem(ai, middle)
	if(problem)
		return error(problem)
	if(!confirm)
		return error("Placing the factory ends your ability to shunt into APCs for good. Call again with \"confirm\": true to place it at [middle.x],[middle.y].")
	var/obj/machinery/transformer/ai_api/factory = new(middle)
	factory.master_ai = ai.parent || ai
	playsound(middle, 'sound/effects/phasein.ogg', 100, TRUE)
	ai.can_shunt = FALSE
	ability.adjust_uses(-1)
	ai.log_message("placed a Robotic Factory at [AREACOORD(middle)]", LOG_GAME)
	return success("Robotic Factory placed at [middle.x],[middle.y]. Drag a lying human onto the tile east of it ([middle.x + 1],[middle.y]): they pass west through it and come out a cyborg of yours after a few seconds. It needs 60 s between uses. You can no longer shunt.")
