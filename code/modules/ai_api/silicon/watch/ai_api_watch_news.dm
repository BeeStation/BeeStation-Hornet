// Security level changes and emergency shuttle news already reach the AI as announcements, and arrive on their own: no watch is needed.
// This gives a cyborg the same news, which the announcement relay only gave to AIs.

/// Queues an announcement about the security level or the emergency shuttle. Other announcements are not the cyborg's business.
/datum/ai_api_brain/cyborg/proc/hear_station_news(title, text)
	if(!pawn || !can_act() || !length("[text]"))
		return
	if(!findtext(title, "Security level") && !findtext(title, "Emergency Shuttle") && !findtext(text, "has docked with the station"))
		return
	var/event_text = "<announcement title=\"[escape_untrusted_text(title, AI_API_SILICON_MAX_ANNOUNCE_TITLE_LENGTH)]\">[escape_untrusted_text(text, AI_API_SILICON_MAX_HEARD_LENGTH)]</announcement>"
	queue_limited_alert("announcement", normalize_alert_text("[title][text]"), AI_API_EVENT_ANNOUNCEMENT, event_text)
