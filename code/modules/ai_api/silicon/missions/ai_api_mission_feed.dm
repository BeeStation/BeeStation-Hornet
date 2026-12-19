// The position feed: while the cameras show the target, the cyborgs of the mission are told where it is.

/// Tells each cyborg where the target is, if the cameras show it. Out of view, nothing is sent.
/datum/ai_api_mission/proc/send_feed(mob/living/victim)
	var/turf/spot = get_turf(victim)
	if(!spot || !is_target_in_view(victim, spot))
		return
	for(var/datum/ai_api_mission_member/member as anything in members)
		member.send_position(target_label, spot)

/// Returns TRUE if a working camera shows the AI the target's tile. Overridden by tests, whose floor has no camera.
/datum/ai_api_mission/proc/is_target_in_view(mob/living/victim, turf/spot)
	return victim.alpha > 0 && ai_api_turf_covered(spot)

/// Sends the cyborg the position if it is time and the target moved far enough or changed area since the last one.
/datum/ai_api_mission_member/proc/send_position(label, turf/spot)
	var/mob/living/silicon/robot/borg = get_cyborg()
	if(!borg?.ai_api_brain || !get_job()?.is_open())
		return
	if(last_sent_at && world.time - last_sent_at < AI_API_MISSION_FEED_GAP)
		return
	var/turf/last_spot = last_sent_turf?.resolve()
	var/area/last_area = last_sent_area?.resolve()
	var/area/spot_area = get_area(spot)
	if(last_spot && last_area == spot_area && last_spot.z == spot.z && get_dist(last_spot, spot) <= AI_API_MISSION_FEED_MIN_MOVE)
		return
	var/area_name = strip_html_simple(spot_area.name, AI_API_SILICON_MAX_NAME_LENGTH)
	var/distance_text = borg.z == spot.z ? ", [get_dist(borg, spot)] tiles from you" : ", on another level"
	borg.ai_api_brain.queue_event(AI_API_EVENT_MISSION_TARGET, "Mission target [label] [last_spot ? "now at" : "sighted at"] [ai_api_coord_text(spot)] in [area_name][distance_text][last_spot ? ", moving" : ""]. Go there with cyborg_move_to and engage when you see them.")
	last_sent_at = world.time
	last_sent_turf = WEAKREF(spot)
	last_sent_area = WEAKREF(spot_area)
