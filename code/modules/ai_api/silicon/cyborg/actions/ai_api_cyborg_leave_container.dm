/**
 * Getting a cyborg out of whatever it is inside: a recharging station, a sleeper, a locker or any other machine or container.
 *
 * It does what a player's Resist does (the mob's execute_resist, which calls the container's container_resist), and
 * if the cyborg is still inside, what a player's move key does (the container's relaymove), which opens a recharging station.
 */

/// Returns the machine or container the cyborg is inside, or null if it stands on a tile.
/proc/ai_api_cyborg_container_of(mob/living/silicon/robot/borg)
	if(isturf(borg.loc))
		return null
	return borg.loc

/// Gets the cyborg out of what it is inside. Returns TRUE if it is out afterwards.
/proc/ai_api_cyborg_leave_container(mob/living/silicon/robot/borg)
	var/atom/movable/container = ai_api_cyborg_container_of(borg)
	if(!container)
		return TRUE
	INVOKE_ASYNC(borg, TYPE_PROC_REF(/mob/living, execute_resist))
	if(isturf(borg.loc))
		return TRUE
	INVOKE_ASYNC(container, TYPE_PROC_REF(/atom, relaymove), borg, borg.dir)
	return isturf(borg.loc)

/// Returns the text for the model after trying to leave: what it was inside and whether it is out.
/proc/ai_api_cyborg_describe_leaving(mob/living/silicon/robot/borg, atom/movable/container)
	var/name = strip_html_simple(container.name, AI_API_BORG_MAX_QUERY_LENGTH)
	if(isturf(borg.loc))
		return "You stepped out of the [name]."
	return "You are still inside the [name]: [ai_api_cyborg_describe_breakout(container)]Try cyborg_resist again in a few seconds, or ask your AI or someone nearby on binary to open it."

/// Returns a sentence about how long breaking out takes when the container is a closet that is shut tight, else the general reasons it may not open. Ends in a space.
/proc/ai_api_cyborg_describe_breakout(atom/movable/container)
	var/obj/structure/closet/closet = container
	if(!istype(closet) || closet.opened || (!closet.welded && !closet.locked))
		return "it will not let you out yet (it may be on cooldown, welded, locked or have its panel open). "
	return "it is [closet.welded ? "welded" : "locked"], so breaking out takes about [round(closet.breakout_time / 10)] seconds and carries on by itself while you stay put. "
