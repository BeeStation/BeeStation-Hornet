/**
 * Cortical borers
 *
 * A borer is a normal basic mob while loose. When it infests a human, it
 * lives inside a borer cyst organ.
 */

#define FORMAT_BORER_CHEMICALS_TEXT(charges) MAPTEXT("<div align='center' valign='middle' style='position:relative; top:0px; left:6px'><font color='#b8e06c'>[round(charges)]</font></div>")
#define FORMAT_BORER_EVOLUTION_TEXT(points) MAPTEXT("<div align='center' valign='middle' style='position:relative; top:0px; left:6px'><font color='#c792ea'>[round(points)]</font></div>")

/// Suppress digital camouflage's skin-shifting examine message for hidden borers.
/datum/element/digital_camo/borer_hiding/on_examine(datum/source, mob/user, list/examine_list)
	return

/atom/movable/screen/ling/borer_evolution
	name = "borer evolution points"
	icon_state = "power_display"
	screen_loc = ui_borerevolutiondisplay

/datum/hud/living/borer
	var/atom/movable/screen/ling/borer_evolution/evolutiondisplay

/atom/movable/screen/zone_sel/borer
	force_precise = TRUE

/datum/hud/living/borer/New(mob/living/basic/borer/owner)
	..()
	zone_select = new /atom/movable/screen/zone_sel/borer(null, src)
	zone_select.icon = ui_style2icon(owner.client?.prefs?.read_player_preference(/datum/preference/choiced/ui_style))
	zone_select.update_icon()
	static_inventory += zone_select
	lingchemdisplay = new /atom/movable/screen/ling/chems(null, src)
	lingchemdisplay.name = "borer chemical reserve"
	lingchemdisplay.invisibility = 0
	lingchemdisplay.maptext = FORMAT_BORER_CHEMICALS_TEXT(owner.chemicals)
	infodisplay += lingchemdisplay
	evolutiondisplay = new(null, src)
	evolutiondisplay.invisibility = 0
	evolutiondisplay.maptext = FORMAT_BORER_EVOLUTION_TEXT(owner.evolution_points)
	infodisplay += evolutiondisplay

/datum/antagonist/borer
	name = "Cortical Borer"
	roundend_category = "cortical borers"
	antagpanel_category = "Cortical Borer"
	ui_name = "AntagInfoBorer"
	show_to_ghosts = TRUE
	banning_key = ROLE_BORER
	required_living_playtime = 4
	leave_behaviour = ANTAGONIST_LEAVE_KEEP
	/// Full guide shown in the antagonist info panel.
	var/static/list/briefing = list(
		"You are a cortical borer!",
		"You are a \"symbiotic\" organism that thrives in the bodies of organic humanoids. You should endeavour to infest a host and ensure they stay safe at least long enough for you to reproduce - by any means necessary. You do not need to be friends; if push comes to shove, you might even take over temporarily, but you DO need your host to live.",
		"Select a bodypart on your targeting doll (or use the numpad targeting keys), then activate Infest Host and click an adjacent human to burrow into that bodypart. If you evolve Internal Migration, the selected bodypart also determines where you move inside your host.",
		"Neural Domination takes five seconds, or twenty-five seconds against a mindshield. Infestation is still possible with a mindshield. Possession drains chemicals while organic-host regeneration continues. Hosts can use Resist to begin a twelve-second mental struggle during takeover, or once your reserve falls below 35% or possession lasts over two minutes. A successful struggle, or releasing a resisting host early, prevents another takeover for 45 seconds.",
		"IPCs can shelter you, but provide no chemical regeneration, even with Efficient Glands. You slowly recover one health point every ten seconds inside a living host, or while on the ground in an atmosphere suitable for hatching eggs. These healing conditions do not stack.",
		"While inside a host, speaking normally communicates privately with them. Prefix a message with [MODE_TOKEN_CORTICAL_LINK] (w for worm) to speak over the Cortical Link to every cortical borer.",
		"The Cortical Link outlines other living borers and their living hosts in lilac when you can see them. While venting, your enhanced senses also reveal nearby creatures through walls.",
		"Build a full chemical reserve while inside a host, then leave them and use Reproduce. Laying an egg takes five seconds and consumes your entire chemical reserve. The egg must mature in an atmosphere containing both oxygen and plasma before it can hatch.",
	)
	var/static/popup_briefing = "Infest a human, keep them alive, reproduce, and survive. Select a bodypart on the targeting doll, then use Infest Host. Inside a host, normal speech is private; [MODE_TOKEN_CORTICAL_LINK] reaches the Cortical Link. Open your antagonist info button for the full guide."
	/// The borer body used for objectives and round-end reporting.
	var/datum/weakref/borer_ref
	var/borer_name = "Cortical Borer"

/datum/antagonist/borer/on_gain()
	var/mob/living/basic/borer/borer = owner.current
	if(istype(borer))
		borer_ref = WEAKREF(borer)
		borer_name = borer.real_name
	if(give_objectives)
		forge_objectives()
	return ..()

/datum/antagonist/borer/forge_objectives()
	var/datum/objective/lay_borer_egg/egg_objective = new()
	egg_objective.borer_ref = borer_ref
	add_objective(egg_objective)
	var/datum/objective/survive/borer/survive_objective = new()
	survive_objective.borer_ref = borer_ref
	add_objective(survive_objective)

/datum/antagonist/borer/roundend_report()
	var/list/report = list()
	var/mob/living/basic/borer/borer = borer_ref?.resolve()
	if(borer && borer.stat != DEAD)
		if(borer.host)
			report += "<b>[borer_name]</b> [span_greentext("survived")] inside <b>[borer.host.real_name]</b>."
		else
			report += "<b>[borer_name]</b> [span_greentext("survived")] without a host."
	else if(borer)
		report += "<b>[borer_name]</b> [span_redtext("died")]."
	else
		report += "<b>[borer_name]</b> [span_redtext("had their body destroyed")]."

	var/objectives_complete = TRUE
	if(length(objectives))
		report += printobjectives(objectives)
		for(var/datum/objective/objective in objectives)
			if(!objective.check_completion())
				objectives_complete = FALSE
				break
	if(!length(objectives) || objectives_complete)
		report += span_greentextbig("The [name] was successful!")
	else
		report += span_redtextbig("The [name] has failed!")
	return report.Join("<br>")

/datum/antagonist/borer/greet()
	to_chat(owner.current, span_boldnotice("You are a cortical borer!"))
	to_chat(owner.current, span_boldnotice("While inside a host, speak normally to communicate privately with them. Prefix your message with [MODE_TOKEN_CORTICAL_LINK] (w for worm) to speak over the Cortical Link to every cortical borer."))
	owner.announce_objectives()
	owner.current.client?.tgui_panel?.give_antagonist_popup("Cortical Borer", popup_briefing)

/datum/antagonist/borer/ui_static_data(mob/user)
	. = ..()
	.["briefing"] = briefing

/datum/antagonist/borer/ui_status(mob/user, datum/ui_state/state)
	if(!isobserver(user) && user.mind != owner)
		return UI_CLOSE
	return ..()

/datum/objective/lay_borer_egg
	name = "lay a borer egg"
	explanation_text = "Lay at least one egg."
	/// The borer body checked for completion.
	var/datum/weakref/borer_ref

/datum/objective/lay_borer_egg/check_completion()
	var/mob/living/basic/borer/borer = borer_ref?.resolve()
	return borer?.eggs_laid >= 1

/datum/objective/survive/borer
	/// The borer body checked for completion.
	var/datum/weakref/borer_ref

/datum/objective/survive/borer/check_completion()
	var/mob/living/basic/borer/borer = borer_ref?.resolve()
	return borer && borer.stat != DEAD

/obj/item/organ/borer_cyst
	name = "cortical cyst"
	desc = "A fibrous cyst threaded through the surrounding tissue."
	icon_state = "appendix"
	organ_flags = ORGAN_ORGANIC
	var/mob/living/basic/borer/borer
	/// Distinguishes full organ removal from losing the containing limb.
	var/removing = FALSE

/obj/item/organ/borer_cyst/proc/configure(mob/living/basic/borer/new_borer, new_zone)
	borer = new_borer
	zone = check_zone(new_zone)
	slot = ORGAN_SLOT_BORER_CYST(zone)

/obj/item/organ/borer_cyst/Insert(mob/living/carbon/receiver, special = FALSE, movement_flags)
	// Unlike replacement organs, a second cyst must never evict an existing occupant.
	if(iscarbon(receiver) && receiver.get_organ_slot(slot))
		borer?.warn_occupied_bodypart(zone)
		return FALSE
	return ..()

/obj/item/organ/borer_cyst/on_mob_insert(mob/living/carbon/organ_owner, special = FALSE, movement_flags)
	. = ..()
	borer?.bind_to_host(organ_owner, src)

/obj/item/organ/borer_cyst/Remove(mob/living/carbon/organ_owner, special = FALSE, movement_flags)
	removing = TRUE
	. = ..()
	removing = FALSE
	if(!special)
		borer?.detach(get_turf(organ_owner))

/obj/item/organ/borer_cyst/on_mob_remove(mob/living/carbon/organ_owner, special = FALSE, movement_flags)
	. = ..()
	if(!removing && borer)
		borer.on_limb_severed(bodypart_owner)

/obj/item/organ/borer_cyst/on_bodypart_remove(obj/item/bodypart/limb, movement_flags)
	. = ..()
	if(!removing && !owner)
		borer?.detach(get_turf(limb))

/mob/living/carbon/human/proc/get_cortical_borers()
	var/list/borers = list()
	for(var/obj/item/organ/borer_cyst/cyst in internal_organs)
		if(cyst.borer)
			borers += cyst.borer
	return borers

/mob/living/carbon/human/proc/get_cortical_borer(zone)
	zone = check_zone(zone)
	for(var/obj/item/organ/borer_cyst/cyst in internal_organs)
		if(cyst.zone == zone)
			return cyst.borer

/mob/living/basic/borer
	name = "Cortical Borer"
	real_name = "Cortical Borer"
	desc = "A small, unsettling parasite with far too many legs."
	icon = 'icons/mob/borer.dmi'
	icon_state = "borer"
	icon_living = "borer"
	icon_dead = "borer_dead"
	gender = NEUTER
	unique_name = TRUE
	density = FALSE
	mob_size = MOB_SIZE_TINY
	pass_flags = PASSTABLE | PASSMOB
	health = 20
	maxHealth = 20
	melee_damage = 0
	obj_damage = 0
	response_help_continuous = "pets"
	response_disarm_continuous = "brushes against"
	response_harm_continuous = "swats"
	speak_emote = list("clicks")
	hud_type = /datum/hud/living/borer
	ai_controller = /datum/ai_controller/basic_controller/simple
	fire_stack_decay_rate = -0.05
	// Exposure is handled by handle_environment() when loose and Life() when hosted.
	unsuitable_atmos_damage = 0
	unsuitable_cold_damage = 0
	unsuitable_heat_damage = 0
	/// Current host, or null while detached or in a severed limb.
	var/mob/living/carbon/human/host
	/// Organ containing the borer while hosted.
	var/obj/item/organ/borer_cyst/cyst
	var/obj/item/bodypart/severed_limb
	var/chemicals = 0
	var/max_chemicals = 100
	var/control_activation_cost = 10
	/// Chemical drain per second during host control.
	var/control_chemical_drain = 2.5
	var/eggs_laid = 0
	var/evolution_points = 0
	var/next_evolution_point = 0
	var/chemical_regen_bonus = 0
	var/list/datum/borer_secretion/available_secretions = list()
	var/list/datum/borer_evolution/available_evolutions = list()
	var/datum/borer_secretion_menu/secretion_menu
	var/datum/borer_evolution_menu/evolution_menu
	var/datum/action/innate/borer_evolution/evolution_action
	var/datum/action/innate/borer_infest/infest_action
	var/datum/action/innate/borer_stun/stun_action
	var/datum/action/innate/borer_core/hide/hide_action
	var/datum/action/innate/borer_core/secrete/secrete_action
	var/datum/action/innate/borer_core/leave/leave_action
	var/datum/action/innate/borer_core/reproduce/reproduce_action
	var/datum/action/innate/borer_core/assume_control/assume_control_action
	var/datum/action/innate/borer_core/release_control/release_control_action
	/// Whether the borer mind is controlling the host body.
	var/controlling_host = FALSE
	/// Holds the host's mind while the borer controls their body.
	var/mob/living/borer_host/host_backseat
	var/control_attempt_ends_at = 0
	var/control_attempt_duration = 0
	var/control_started_at = 0
	var/control_resist_ends_at = 0
	var/next_host_control = 0
	var/control_weak_notice_sent = FALSE
	var/datum/progressbar/control_attempt_progress
	var/datum/progressbar/control_resist_progress
	var/host_actions_suspended = FALSE
	var/hiding = FALSE
	var/camera_hidden = FALSE
	/// Each living borer contributes one outline: its host, or its own body while unhosted.
	var/datum/atom_hud/alternate_appearance/basic/cortical_link/link_outline

/mob/living/basic/borer/Initialize(mapload)
	. = ..()
	add_traits(list(TRAIT_VENTCRAWLER_ALWAYS, TRAIT_NOFIRE_SPREAD), INNATE_TRAIT)
	AddComponent(/datum/component/discoverable, TECHWEB_TIER_1_POINTS)
	var/static/list/evolution_types = list(
		/datum/borer_evolution/active_ability/taste_blood,
		/datum/borer_evolution/active_ability/internal_migration,
		/datum/borer_evolution/neural_domination,
		/datum/borer_evolution/head/night_vision,
		/datum/borer_evolution/head/thermal_vision,
		/datum/borer_evolution/chest/thermal_regulation,
		/datum/borer_evolution/chest/metabolic_purge,
		/datum/borer_evolution/toggle_ability/brute_resistance,
		/datum/borer_evolution/toggle_ability/burn_resistance,
		/datum/borer_evolution/arm/shock_dampening,
		/datum/borer_evolution/arm/regenerative_tissue,
		/datum/borer_evolution/toggle_ability/arm_manifestation/bone_blade,
		/datum/borer_evolution/toggle_ability/arm_manifestation/bone_shield,
		/datum/borer_evolution/active_ability/electromagnetic_pulse,
		/datum/borer_evolution/leg/motile_fibers,
		/datum/borer_evolution/leg/grounding_tendrils,
		/datum/borer_evolution/leg/zero_g_tendons,
		/datum/borer_evolution/toggle_ability/muscular_overdrive,
		/datum/borer_evolution/active_ability/hooking_talons,
		/datum/borer_evolution/expanded_glands,
		/datum/borer_evolution/efficient_glands,
		/datum/borer_evolution/chemical/head/genetic_restoration,
		/datum/borer_evolution/chemical/head/neurochemical_control,
		/datum/borer_evolution/chemical/chest/respiratory_radiation_care,
		/datum/borer_evolution/chemical/chest/metabolic_disruption,
		/datum/borer_evolution/chemical/chest/advanced_critical_care,
	)
	var/static/list/secretion_types = list(
		/datum/borer_secretion/bicaridine, /datum/borer_secretion/kelotane,
		/datum/borer_secretion/charcoal, /datum/borer_secretion/epinephrine,
		/datum/borer_secretion/head/mannitol, /datum/borer_secretion/head/oculine,
		/datum/borer_secretion/head/inacusiate, /datum/borer_secretion/chest/blood,
		/datum/borer_secretion/chest/dexalin, /datum/borer_secretion/chest/leporazine,
		/datum/borer_secretion/chest/nutriment, /datum/borer_secretion/arm/iron,
		/datum/borer_secretion/leg/ephedrine, /datum/borer_secretion/head/mutadone,
		/datum/borer_secretion/head/rezadone, /datum/borer_secretion/head/morphine,
		/datum/borer_secretion/head/space_drugs, /datum/borer_secretion/head/nicotine,
		/datum/borer_secretion/head/ethanol, /datum/borer_secretion/head/synaptizine,
		/datum/borer_secretion/chest/dexalinp, /datum/borer_secretion/chest/potass_iodide,
		/datum/borer_secretion/chest/capsaicin, /datum/borer_secretion/chest/frostoil,
		/datum/borer_secretion/chest/lipolicide, /datum/borer_secretion/chest/omnizine,
		/datum/borer_secretion/chest/stabilizing_nanites, /datum/borer_secretion/chest/atropine,
	)
	for(var/evolution_type in evolution_types)
		available_evolutions += new evolution_type
	for(var/secretion_type in secretion_types)
		available_secretions += new secretion_type
	secretion_menu = new(src)
	evolution_menu = new(src)
	evolution_action = new(evolution_menu)
	infest_action = new
	stun_action = new
	hide_action = new(src)
	secrete_action = new(src)
	leave_action = new(src)
	reproduce_action = new(src)
	assume_control_action = new(src)
	release_control_action = new(src)
	update_borer_actions()
	update_cortical_link()

/mob/living/basic/borer/mind_initialize()
	. = ..()
	if(mind && !mind.has_antag_datum(/datum/antagonist/borer))
		mind.add_antag_datum(/datum/antagonist/borer)

/mob/living/basic/borer/Life(delta_time = SSMOBS_DT, times_fired)
	. = ..()
	update_camera_hiding()
	update_cortical_link()
	if(. && host && !has_status_effect(/datum/status_effect/grouped/stasis))
		bodytemperature = host.coretemperature
		clear_alert(ALERT_NOT_ENOUGH_OXYGEN)
		handle_temperature_damage(delta_time)
	regenerate_health(delta_time)
	if(!host || stat == DEAD)
		return
	if(host.stat == DEAD && controlling_host)
		release_host_control()
	if(host.stat == DEAD)
		clear_host_control_state()
		if(!host_actions_suspended)
			host_actions_suspended = TRUE
			for(var/datum/borer_evolution/evolution as anything in available_evolutions)
				if(evolution.purchased)
					evolution.on_host_death(src)
			update_borer_actions()
		return
	if(host_actions_suspended)
		host_actions_suspended = FALSE
		update_borer_actions()
	if(host.stat != DEAD)
		var/chemical_change = delta_time * get_chemical_regeneration()
		if(controlling_host)
			chemical_change -= delta_time * control_chemical_drain
		adjust_chemicals(chemical_change)
		if(controlling_host && chemicals <= 0)
			to_chat(host, span_warning("Your chemical reserve is exhausted. Your control slips!"))
			release_host_control()
			return
		for(var/datum/borer_evolution/evolution as anything in available_evolutions)
			if(evolution.purchased && evolution.is_active(src))
				evolution.on_life(src, delta_time)
		process_host_control()
		if(world.time >= next_evolution_point)
			adjust_evolution_points(1)
			next_evolution_point = world.time + 2 MINUTES

/mob/living/basic/borer/proc/get_chemical_regeneration()
	if(!host || host.stat == DEAD || isipc(host))
		return 0
	return 1 + chemical_regen_bonus

/mob/living/basic/borer/proc/regenerate_health(delta_time)
	if(stat == DEAD || health >= maxHealth || delta_time <= 0)
		return
	if(host)
		if(host.stat == DEAD)
			return
	else if(!borer_hatching_atmosphere(loc))
		return
	adjust_health(-0.1 * delta_time)

/mob/living/basic/borer/Destroy()
	update_cortical_link()
	if(controlling_host)
		release_host_control()
	clear_host_control_state()
	if(host)
		UnregisterSignal(host, list(COMSIG_QDELETING, COMSIG_LIVING_RESIST))
	if(camera_hidden)
		RemoveElement(/datum/element/digital_camo/borer_hiding)
		camera_hidden = FALSE
	deactivate_evolutions(host)
	QDEL_NULL(release_control_action)
	QDEL_NULL(assume_control_action)
	QDEL_NULL(reproduce_action)
	QDEL_NULL(leave_action)
	QDEL_NULL(secrete_action)
	QDEL_NULL(hide_action)
	QDEL_NULL(infest_action)
	QDEL_NULL(stun_action)
	QDEL_NULL(evolution_action)
	QDEL_NULL(evolution_menu)
	QDEL_NULL(secretion_menu)
	QDEL_LIST(available_evolutions)
	QDEL_LIST(available_secretions)
	if(cyst?.borer == src)
		cyst.borer = null
	return ..()

/mob/living/basic/borer/death(gibbed)
	set_hiding(FALSE, TRUE)
	if(controlling_host)
		release_host_control()
	clear_host_control_state()
	deactivate_evolutions(host)
	. = ..()
	update_pipe_vision()
	update_cortical_link()

/mob/living/basic/borer/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	update_camera_hiding()
	update_cortical_link()

/// Applies vision traits and remote sight handling that the basic mob leaves to subtypes.
/mob/living/basic/borer/update_sight()
	lighting_alpha = initial(lighting_alpha)
	if(!client)
		return
	if(stat == DEAD)
		sight = SEE_TURFS | SEE_MOBS | SEE_OBJS
		see_in_dark = NIGHTVISION_FOV_RANGE
		see_invisible = SEE_INVISIBLE_OBSERVER
		return

	see_invisible = initial(see_invisible)
	see_in_dark = initial(see_in_dark)
	sight = initial(sight)
	if(HAS_TRAIT(src, TRAIT_THERMAL_VISION))
		sight |= SEE_MOBS
		lighting_alpha = min(lighting_alpha, LIGHTING_PLANE_ALPHA_MOSTLY_VISIBLE)
	if(HAS_TRAIT(src, TRAIT_XRAY_VISION))
		sight |= SEE_TURFS | SEE_MOBS | SEE_OBJS
		see_in_dark = max(see_in_dark, NIGHTVISION_FOV_RANGE)
	if(HAS_TRAIT(src, TRAIT_NIGHT_VISION))
		lighting_alpha = min(lighting_alpha, LIGHTING_PLANE_ALPHA_MOSTLY_VISIBLE)
		see_in_dark = max(see_in_dark, NIGHTVISION_FOV_RANGE)
		if(HAS_TRAIT_FROM(src, TRAIT_NIGHT_VISION, VENTCRAWLING_TRAIT))
			lighting_alpha = min(lighting_alpha, LIGHTING_PLANE_ALPHA_MOSTLY_INVISIBLE)
	var/atom/eye = client.eye
	if(eye != src && eye?.update_remote_sight(src))
		return
	return ..()

/mob/living/basic/borer/get_stat_tab_status()
	var/list/tab_data = ..()
	tab_data["Health"] = GENERATE_STAT_TEXT("[round((health / maxHealth) * 100)]%")
	return tab_data

/mob/living/basic/borer/update_resting()
	if(resting)
		ADD_TRAIT(src, TRAIT_IMMOBILIZED, RESTING_TRAIT)
	else
		REMOVE_TRAIT(src, TRAIT_IMMOBILIZED, RESTING_TRAIT)
	return ..()

/mob/living/basic/borer/get_combat_bodyzone(atom/target = null, precise = FALSE, zone_context = BODYZONE_CONTEXT_COMBAT)
	return precise ? (zone_selected || BODY_ZONE_CHEST) : check_zone(zone_selected)

/// Preserves loose borers' air and temperature checks while sheltering hosted borers from ambient exposure.
/mob/living/basic/borer/handle_environment(datum/gas_mixture/environment, delta_time, times_fired)
	if(host)
		return

	if(isturf(loc))
		var/temp_delta = get_temperature(environment) - bodytemperature
		if(temp_delta > 5)
			adjust_bodytemperature(min(temp_delta * delta_time / 10, temp_delta))
		else if(temp_delta < -5 && !on_fire)
			adjust_bodytemperature(max(temp_delta * delta_time / 10, temp_delta))

	var/turf/open/tile = loc
	var/being_choked = pulledby && pulledby.grab_state >= GRAB_KILL
	var/low_oxygen = isopenturf(tile) && (!tile.air || (tile.air.moles[/datum/gas/oxygen] || 0) < 5)
	if(being_choked || low_oxygen)
		adjust_health(delta_time)
		throw_alert(ALERT_NOT_ENOUGH_OXYGEN, /atom/movable/screen/alert/not_enough_oxy)
	else
		clear_alert(ALERT_NOT_ENOUGH_OXYGEN)
	handle_temperature_damage(delta_time)

/mob/living/basic/borer/proc/handle_temperature_damage(delta_time)
	if(bodytemperature < minimum_survivable_temperature)
		adjust_health(delta_time)
		throw_alert(ALERT_TEMPERATURE, /atom/movable/screen/alert/cold, 1)
	else if(bodytemperature > maximum_survivable_temperature)
		adjust_health(delta_time)
		throw_alert(ALERT_TEMPERATURE, /atom/movable/screen/alert/hot, 1)
	else
		clear_alert(ALERT_TEMPERATURE)

/mob/living/basic/borer/on_fire_stack(delta_time, datum/status_effect/fire_handler/fire_stacks/fire_handler)
	// Loose borers take heat damage through ambient temperature.
	return

/// Borers sense nearby creatures through vibrations in the pipes.
/mob/living/basic/borer/update_pipe_vision(full_refresh = FALSE)
	. = ..()
	var/static/list/vent_senses = list(TRAIT_THERMAL_VISION, TRAIT_NIGHT_VISION)
	if(stat != DEAD && HAS_TRAIT(src, TRAIT_MOVE_VENTCRAWLING) && istype(loc, /obj/machinery/atmospherics) && (movement_type & VENTCRAWLING))
		add_traits(vent_senses, VENTCRAWLING_TRAIT)
	else
		remove_traits(vent_senses, VENTCRAWLING_TRAIT)
	update_sight()

/// Updates the borer's hiding layer.
/mob/living/basic/borer/proc/set_hiding(new_hiding, silent = FALSE)
	new_hiding = !!new_hiding
	if(new_hiding && (host || cyst || severed_limb || stat != CONSCIOUS))
		return FALSE
	if(hiding == new_hiding)
		return TRUE
	hiding = new_hiding
	layer = hiding ? ABOVE_NORMAL_TURF_LAYER : initial(layer)
	update_camera_hiding()
	if(!silent)
		to_chat(src, span_notice(hiding ? "You are now hiding." : "You have stopped hiding."))
	return TRUE

/// Updates silicon concealment while hiding under a table.
/mob/living/basic/borer/proc/update_camera_hiding()
	var/should_hide_from_cameras = FALSE
	if(hiding && isturf(loc))
		var/obj/structure/table/covering_table = locate() in loc
		should_hide_from_cameras = !!covering_table
	if(should_hide_from_cameras == camera_hidden)
		return
	camera_hidden = should_hide_from_cameras
	if(camera_hidden)
		AddElement(/datum/element/digital_camo/borer_hiding)
	else
		RemoveElement(/datum/element/digital_camo/borer_hiding)

/mob/living/basic/borer/proc/bind_to_host(mob/living/carbon/new_host, obj/item/organ/borer_cyst/new_cyst)
	if(!ishuman(new_host))
		return FALSE
	if(host)
		UnregisterSignal(host, list(COMSIG_QDELETING, COMSIG_LIVING_RESIST))
	if(!controlling_host)
		clear_host_control_state()
	host = new_host
	cyst = new_cyst
	severed_limb = null
	RegisterSignal(host, COMSIG_QDELETING, PROC_REF(on_host_qdeleting))
	RegisterSignal(host, COMSIG_LIVING_RESIST, PROC_REF(on_host_resist))
	host_actions_suspended = FALSE
	if(!next_evolution_point)
		next_evolution_point = world.time + 2 MINUTES
	// Keep the borer in the host to preserve its camera location.
	forceMove(host)
	set_mob_eye_to(host)
	activate_evolutions()
	update_borer_actions()
	to_chat(src, span_notice("You settle into [host]'s [parse_zone(cyst.zone)]."))
	if(isipc(host))
		to_chat(src, span_warning("Your synthetic host can shelter you, but cannot replenish your chemical reserve."))
	return TRUE

/mob/living/basic/borer/proc/on_limb_severed(obj/item/bodypart/limb)
	if(controlling_host)
		release_host_control()
	clear_host_control_state()
	severed_limb = limb
	host_actions_suspended = FALSE
	deactivate_evolutions(host)
	UnregisterSignal(host, list(COMSIG_QDELETING, COMSIG_LIVING_RESIST))
	host = null
	forceMove(limb)
	// Follow the limb container when it moves.
	set_mob_eye_to(MOB_EYE_SELF)
	update_borer_actions()
	to_chat(src, span_warning("Your host's limb has been severed. You remain hidden in it until it is reattached or surgically opened."))

/mob/living/basic/borer/proc/detach(atom/drop_location)
	if(controlling_host)
		release_host_control()
	clear_host_control_state()
	var/mob/living/carbon/human/old_host = host
	var/obj/item/organ/borer_cyst/old_cyst = cyst
	if(old_host)
		UnregisterSignal(old_host, list(COMSIG_QDELETING, COMSIG_LIVING_RESIST))
	host = null
	host_actions_suspended = FALSE
	deactivate_evolutions(old_host)
	cyst = null
	severed_limb = null
	if(old_cyst?.borer == src)
		old_cyst.borer = null
	if(old_cyst)
		if(old_cyst.owner)
			old_cyst.Remove(old_cyst.owner, special = TRUE)
		QDEL_IN(old_cyst, 0)
	forceMove(drop_location || get_turf(old_host) || get_turf(old_cyst))
	set_mob_eye_to(MOB_EYE_SELF)
	update_borer_actions()
	if(old_host)
		old_host.visible_message(span_warning("Something wriggles free from [old_host]'s flesh!"), span_userdanger("A cortical borer tears free from your flesh!"))

/mob/living/basic/borer/proc/on_host_qdeleting(mob/living/carbon/human/deleted_host)
	SIGNAL_HANDLER
	if(deleted_host != host)
		return
	detach(get_turf(deleted_host))

/mob/living/basic/borer/proc/infest_human(mob/living/carbon/human/target, target_zone)
	if(host || !target || target.stat == DEAD)
		return FALSE
	target_zone = check_zone(target_zone)
	if(target.get_cortical_borer(target_zone))
		warn_occupied_bodypart(target_zone)
		return FALSE
	if(!target.can_inject(src, target_zone, INJECT_TRY_SHOW_ERROR_MESSAGE))
		return FALSE
	var/obj/item/organ/borer_cyst/new_cyst = new
	new_cyst.configure(src, target_zone)
	if(!new_cyst.Insert(target))
		qdel(new_cyst)
		return FALSE
	target.visible_message(span_warning("[src] burrows into [target]'s [parse_zone(target_zone)]!"), span_userdanger("Something painfully burrows into your [parse_zone(target_zone)]!"))
	playsound(target, 'sound/effects/splat.ogg', 40, TRUE)
	target.Knockdown(1 SECONDS)
	return TRUE

/mob/living/basic/borer/proc/warn_occupied_bodypart(zone)
	to_chat(src, span_warning("We try to burrow into the [parse_zone(zone)], but it is already occupied by one of our kind!"))

/mob/living/basic/borer/proc/release_host_control()
	if(!controlling_host || !host)
		controlling_host = FALSE
		clear_host_control_state()
		update_borer_actions()
		return FALSE
	if(!transfer_host_control())
		return FALSE
	update_borer_actions()
	to_chat(src, span_notice("You release control of your host."))
	to_chat(host, span_notice("You regain control of your body."))
	return TRUE

/mob/living/basic/borer/proc/take_host_control()
	if(!can_take_host_control(feedback = TRUE))
		return FALSE
	adjust_chemicals(-control_activation_cost)
	if(!transfer_host_control())
		adjust_chemicals(control_activation_cost)
		return FALSE
	update_borer_actions()
	to_chat(host, span_userdanger("You seize control of your host's body. Your chemical reserve begins to drain."))
	to_chat(host_backseat, span_userdanger("Your cortical borer has seized control of your body! You can fight back with Resist while its control is weak."))
	return TRUE

/// Moves the host into a passive backseat instead of the borer's body.
/mob/living/basic/borer/proc/transfer_host_control()
	if(!host)
		return FALSE
	if(controlling_host)
		if(!host.mind || !host_backseat?.mind)
			return FALSE
		var/datum/mind/borer_mind = host.mind
		var/datum/mind/host_mind = host_backseat.mind
		clear_host_control_state()
		borer_mind.transfer_to(src)
		host_mind.transfer_to(host)
		controlling_host = FALSE
		QDEL_NULL(host_backseat)
		return TRUE
	if(!mind || !host.mind)
		return FALSE
	// Vacate each destination before transferring the other mind and its UIs.
	var/datum/mind/borer_body_mind = mind
	var/datum/mind/host_body_mind = host.mind
	control_attempt_ends_at = 0
	control_attempt_duration = 0
	QDEL_NULL(control_attempt_progress)
	QDEL_NULL(control_resist_progress)
	host_backseat = new(host)
	RegisterSignal(host_backseat, COMSIG_LIVING_RESIST, PROC_REF(on_host_resist))
	host_body_mind.transfer_to(host_backseat)
	borer_body_mind.transfer_to(host)
	controlling_host = TRUE
	control_started_at = world.time
	control_weak_notice_sent = FALSE
	update_control_resistance_progress()
	return TRUE

/mob/living/basic/borer/proc/has_evolution(evolution_type)
	for(var/datum/borer_evolution/evolution as anything in available_evolutions)
		if(istype(evolution, evolution_type))
			return evolution.purchased
	return FALSE

/mob/living/basic/borer/proc/has_active_evolution(evolution_type)
	for(var/datum/borer_evolution/evolution as anything in available_evolutions)
		if(istype(evolution, evolution_type))
			return evolution.purchased && evolution.is_active(src)
	return FALSE

/mob/living/basic/borer/proc/purchase_evolution(evolution_type)
	for(var/datum/borer_evolution/evolution as anything in available_evolutions)
		if(!istype(evolution, evolution_type))
			continue
		if(!evolution.can_purchase(src))
			return FALSE
		adjust_evolution_points(-evolution.cost)
		evolution.on_purchase(src)
		update_borer_actions()
		to_chat(src, span_notice("You evolve [evolution.name]."))
		return TRUE
	return FALSE

/mob/living/basic/borer/proc/adjust_chemicals(amount)
	if(!isnum(amount))
		return
	chemicals = clamp(chemicals + amount, 0, max_chemicals)
	update_chemical_hud()

/mob/living/basic/borer/proc/update_chemical_hud()
	var/atom/movable/screen/ling/chems/display = hud_used?.lingchemdisplay
	if(!display)
		return
	display.maptext = FORMAT_BORER_CHEMICALS_TEXT(chemicals)
	if(controlling_host && host?.client)
		host.client.screen |= display

/mob/living/basic/borer/proc/adjust_evolution_points(amount)
	if(!isnum(amount))
		return
	evolution_points = max(0, evolution_points + amount)
	update_evolution_hud()

/mob/living/basic/borer/proc/update_evolution_hud()
	var/datum/hud/living/borer/borer_hud = hud_used
	var/atom/movable/screen/ling/borer_evolution/display = borer_hud?.evolutiondisplay
	if(!display)
		return
	display.maptext = FORMAT_BORER_EVOLUTION_TEXT(evolution_points)
	if(controlling_host && host?.client)
		host.client.screen |= display

/mob/living/basic/borer/proc/activate_evolutions()
	for(var/datum/borer_evolution/evolution as anything in available_evolutions)
		if(evolution.purchased && evolution.is_active(src))
			evolution.on_attached(src, host)

/mob/living/basic/borer/proc/deactivate_evolutions(mob/living/carbon/human/old_host)
	if(!old_host)
		return
	for(var/datum/borer_evolution/evolution as anything in available_evolutions)
		if(evolution.purchased && evolution.is_active_in_zone(cyst?.zone))
			evolution.on_detached(src, old_host)

/// Refreshes actions for the borer's current state.
/mob/living/basic/borer/proc/update_borer_actions()
	var/fully_detached = !host && !cyst && !severed_limb
	if(!fully_detached && hiding)
		set_hiding(FALSE, TRUE)
	var/list/datum/action/core_actions = list(
		evolution_action,
		infest_action,
		stun_action,
		hide_action,
		secrete_action,
		leave_action,
		reproduce_action,
		assume_control_action,
		release_control_action,
	)
	for(var/datum/action/core_action as anything in core_actions)
		if(core_action?.owner)
			core_action.Remove(core_action.owner)

	// The borer player uses the host body during domination.
	if(controlling_host && host)
		release_control_action.Grant(host)
	else
		evolution_action.Grant(src)
		if(host)
			secrete_action.Grant(src)
			leave_action.Grant(src)
			if(cyst?.zone == BODY_ZONE_HEAD && has_evolution(/datum/borer_evolution/neural_domination))
				assume_control_action.Grant(src)
		else if(cyst || severed_limb)
			leave_action.Grant(src)
		else
			infest_action.Grant(src)
			stun_action.Grant(src)
			hide_action.Grant(src)
			reproduce_action.Grant(src)

	for(var/datum/borer_evolution/evolution as anything in available_evolutions)
		evolution.update_action_visibility(src)
	update_chemical_hud()
	update_evolution_hud()

/mob/living/basic/borer/say(message, bubble_type, list/spans = list(), sanitize = TRUE, datum/language/language, ignore_spam = FALSE, forced, filterproof = FALSE, message_range = 7, datum/saymode/saymode, list/message_mods = list())
	if(stat == DEAD || !host)
		return ..()
	var/trimmed_message = trim(message)
	if(!trimmed_message)
		return
	var/list/parsed_mods = list()
	get_message_mods(trimmed_message, parsed_mods)
	if(SSradio.get_available_say_mode(src, parsed_mods[RADIO_KEY]))
		return ..()
	if(sanitize)
		message = trim(copytext_char(sanitize(message), 1, MAX_MESSAGE_LEN))
	if(!message)
		return
	if(!try_speak(message, ignore_spam, forced, filterproof))
		return
	to_chat(host, span_borerhost("<b>A voice in your mind:</b> \"[message]\""))
	for(var/mob/living/basic/borer/other_borer in host.get_cortical_borers())
		if(other_borer != src)
			to_chat(other_borer, span_borerhost("<b>[real_name]</b> speaks within [host]: \"[message]\""))
	to_chat(src, span_borerhost("You speak within [host]: \"[message]\""))
	log_directed_talk(src, host, message, LOG_SAY, "borer host speech")
	send_to_observers(span_notice("<b>[real_name]</b> speaks within <b>[host.real_name]</b>: \"[message]\""), src)
	return TRUE

/mob/living/basic/borer/proc/cortical_link_talk(message, list/message_mods = list())
	var/list/borer_recipients = list()
	for(var/mob/living/basic/borer/other_borer in GLOB.mob_living_list)
		borer_recipients += other_borer
	var/rendered_link = span_corticallink("<b>Cortical Link:</b> [real_name] says, \"[message]\"")
	log_sayverb_talk(message, message_mods, tag = "cortical link")
	relay_to_list_and_observers(rendered_link, borer_recipients, src)

/mob/living/basic/borer/proc/leave_host()
	if(controlling_host)
		return
	if(!cyst)
		return
	detach(get_turf(host) || get_turf(severed_limb))

/mob/living/basic/borer/proc/secrete_chemicals()
	if(controlling_host || stat != CONSCIOUS)
		return
	if(!host || host.stat == DEAD || !host.reagents)
		to_chat(src, span_warning("You need a living host to secrete chemicals."))
		return
	secretion_menu?.ui_interact(src)

/mob/living/basic/borer/proc/secrete_chemical(secretion_type, dose)
	if(controlling_host || stat != CONSCIOUS || !host?.reagents || host.stat == DEAD)
		return
	var/static/list/valid_doses = list(5, 10, 15)
	if(!(dose in valid_doses))
		return
	for(var/datum/borer_secretion/secretion as anything in available_secretions)
		if(secretion.type != secretion_type || !secretion.can_secrete(src))
			continue
		var/actual_dose = min(dose, host.reagents.maximum_volume - host.reagents.total_volume)
		if(actual_dose <= CHEMICAL_QUANTISATION_LEVEL)
			to_chat(src, span_warning("Your host cannot hold any more chemicals."))
			return FALSE
		var/chemical_cost = secretion.chemical_cost * actual_dose / secretion.dose_size
		if(chemicals < chemical_cost)
			to_chat(src, span_warning("You need [chemical_cost] chemicals in reserve to produce [actual_dose] units of [secretion.name]."))
			return
		if(!host.reagents.add_reagent(secretion.reagent_type, actual_dose))
			to_chat(src, span_warning("You cannot release any more chemicals into [host]."))
			return
		adjust_chemicals(-chemical_cost)
		to_chat(src, span_notice("You release [actual_dose] units of [secretion.name] into [host]."))
		return TRUE

/mob/living/basic/borer/proc/reproduce()
	if(controlling_host)
		return
	if(host || cyst)
		to_chat(src, span_warning("You must leave your host before producing an egg."))
		return
	if(chemicals < max_chemicals)
		to_chat(src, span_warning("You need a full chemical reserve to reproduce."))
		return
	if(!do_after(src, 5 SECONDS, src))
		return
	adjust_chemicals(-chemicals)
	var/turf/egg_turf = get_turf(host) || get_turf(src)
	new /obj/item/food/borer_egg(egg_turf)
	eggs_laid++
	visible_message(span_warning("[src] expels a small, gelatinous egg!"))

#undef FORMAT_BORER_CHEMICALS_TEXT
#undef FORMAT_BORER_EVOLUTION_TEXT

/mob/living/borer_host
	name = "suppressed consciousness"
	real_name = "suppressed consciousness"

CREATION_TEST_IGNORE_SUBTYPES(/mob/living/borer_host)

/mob/living/borer_host/Initialize(mapload)
	. = ..()
	if(ishuman(loc))
		var/mob/living/carbon/human/body = loc
		name = body.real_name
		real_name = body.real_name
		set_mob_eye_to(body)

/mob/living/borer_host/try_speak(message, ignore_spam, forced, filterproof)
	SHOULD_CALL_PARENT(FALSE)
	to_chat(src, span_warning("You cannot speak while the cortical borer controls your body!"))
	return FALSE

/mob/living/borer_host/emote(act, type_override = NONE, message = null, intentional = FALSE, force_silence = FALSE, forced = FALSE)
	return FALSE

/obj/item/food/borer_egg
	name = "borer egg"
	desc = "A small, gelatinous egg. It twitches faintly."
	icon = 'icons/obj/borer.dmi'
	icon_state = "egg_growing"
	food_reagents = list(/datum/reagent/consumable/nutriment = 4)
	foodtypes = MEAT | RAW
	preserved_food = TRUE
	var/grown = FALSE
	var/hatching = FALSE

/obj/item/food/borer_egg/Initialize(mapload)
	. = ..()
	addtimer(CALLBACK(src, PROC_REF(ripen)), rand(2 MINUTES, 2 MINUTES + 30 SECONDS))

/obj/item/food/borer_egg/proc/ripen()
	if(QDELETED(src))
		return
	grown = TRUE
	icon_state = "egg_grown"
	desc = "A swollen, gelatinous egg. It looks ready to hatch."
	START_PROCESSING(SSobj, src)

/obj/item/food/borer_egg/process(delta_time)
	if(!hatching && can_hatch())
		hatch()

/proc/borer_hatching_atmosphere(atom/location)
	if(!isturf(location))
		return FALSE
	var/turf/egg_turf = location
	var/datum/gas_mixture/air = egg_turf.return_air()
	return air?.has_gas(/datum/gas/plasma, 0.1) && air.has_gas(/datum/gas/oxygen, 0.1)

/obj/item/food/borer_egg/proc/can_hatch()
	return grown && borer_hatching_atmosphere(loc)

/obj/item/food/borer_egg/proc/hatch()
	if(hatching || !grown)
		return
	hatching = TRUE
	icon_state = "egg_hatching"
	STOP_PROCESSING(SSobj, src)
	visible_message(span_notice("[src] pulsates and quivers!"))
	request_borer()

/obj/item/food/borer_egg/proc/request_borer()
	set waitfor = FALSE
	var/datum/poll_config/config = new(
		check_jobban = ROLE_BORER,
		poll_time = 10 SECONDS,
		jump_target = src,
		role_name_text = "a cortical borer",
		alert_pic = src,
		amount_to_pick = 1,
	)
	var/mob/dead/observer/candidate = SSpolling.poll_ghosts_for_target(config, src)
	if(QDELETED(src))
		return
	if(!candidate)
		hatching = FALSE
		icon_state = "egg_grown"
		visible_message(span_notice("[src] falls still after failing to hatch."))
		addtimer(CALLBACK(src, PROC_REF(retry_hatching)), 5 MINUTES)
		return
	var/turf/egg_turf = get_turf(src)
	var/mob/living/basic/borer/new_borer = new(egg_turf)
	new_borer.key = candidate.key
	visible_message(span_notice("[src] bursts open, releasing [new_borer]!"))
	qdel(src)

/obj/item/food/borer_egg/proc/retry_hatching()
	if(QDELETED(src))
		return
	START_PROCESSING(SSobj, src)

/obj/item/food/borer_egg/attack_ghost(mob/user)
	. = ..()
	if(hatching)
		to_chat(user, span_notice("[src] is already attempting to hatch."))
		return
	if(!grown)
		to_chat(user, span_warning("[src] has not finished maturing."))
		return
	if(!isturf(loc))
		to_chat(user, span_warning("[src] must be resting on the ground to hatch."))
		return
	if(!can_hatch())
		to_chat(user, span_warning("[src] needs an atmosphere containing both oxygen and plasma to hatch."))
		return
	hatch()
