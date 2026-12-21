SUBSYSTEM_DEF(augury)
	name = "Augury"
	ss_flags = SS_NO_INIT
	runlevels = RUNLEVEL_GAME | RUNLEVEL_POSTGAME

	var/list/watchers = list()
	var/list/doombringers = list()

	var/list/observers_given_action = list()

/datum/controller/subsystem/augury/stat_entry(msg)
	msg = "Watchers:[length(watchers)]|Doombringers:[length(doombringers)]"
	return ..()

/datum/controller/subsystem/augury/proc/register_doom(atom/new_doom, severity)
	doombringers[new_doom] = severity
	RegisterSignal(new_doom, COMSIG_QDELETING, PROC_REF(unregister_doom))

/datum/controller/subsystem/augury/proc/unregister_doom(atom/old_doom)
	SIGNAL_HANDLER
	UnregisterSignal(old_doom, COMSIG_QDELETING)
	doombringers -= old_doom

/datum/controller/subsystem/augury/fire()
	if(!length(doombringers))
		for(var/mob/dead/observer/observer as anything in observers_given_action)
			for(var/datum/action/innate/augury/action in observer.actions)
				// the action's qdel will remove them from observers_given_action
				qdel(action)
		return

	var/biggest_doom
	var/biggest_threat
	for(var/doombringer, threat in doombringers)
		if(isnull(biggest_threat) || biggest_threat < threat)
			biggest_doom = doombringer
			biggest_threat = threat

	for(var/mob/dead/observer/observer in GLOB.player_list - observers_given_action)
		var/datum/action/innate/augury/action = new()
		action.Grant(observer)

	for(var/mob/dead/observer/watcher as anything in watchers)
		if(watcher.orbiting?.parent != biggest_doom)
			watcher.check_orbitable(biggest_doom)

/datum/action/innate/augury
	name = "Auto Follow Debris"
	button_icon = 'icons/obj/meteor.dmi'
	button_icon_state = "flaming"

/datum/action/innate/augury/Grant(mob/grant_to)
	if(grant_to && !isobserver(grant_to))
		CRASH("Augury action given to a non observer!")
	. = ..()
	if(owner)
		SSaugury.observers_given_action += owner

/datum/action/innate/augury/Remove(mob/remove_from)
	if(remove_from == owner)
		SSaugury.observers_given_action -= owner
		SSaugury.watchers -= owner
	return ..()

/datum/action/innate/augury/Activate()
	SSaugury.watchers += owner
	to_chat(owner, span_notice("You are now auto-following debris."))
	active = TRUE

/datum/action/innate/augury/Deactivate()
	SSaugury.watchers -= owner
	to_chat(owner, span_notice("You are no longer auto-following debris."))
	active = FALSE
