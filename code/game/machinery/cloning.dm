//Cloning revival method.
//The pod handles the actual cloning while the computer manages the clone profiles

//Potential replacement for genetics revives or something I dunno (?)

/// Clones in clonepods start with 150 cloneloss damage and 150 brainloss damage, thats just logical
#define CLONE_INITIAL_DAMAGE 150
#define MINIMUM_HEAL_LEVEL 40
#define CLONING_POD_TRAITS list(TRAIT_STABLEHEART, TRAIT_STABLELIVER, TRAIT_EMOTEMUTE, TRAIT_MUTE, TRAIT_NOBREATH, TRAIT_NOCRITDAMAGE)

/obj/machinery/clonepod
	name = "cloning pod"
	desc = "An electronically-lockable pod for growing organic tissue."
	density = TRUE
	icon = 'icons/obj/machines/cloning.dmi'
	icon_state = "pod_0"
	base_icon_state = "pod"
	req_access = list(ACCESS_CLONING) //FOR PREMATURE UNLOCKING.
	verb_say = "states"
	circuit = /obj/item/circuitboard/machine/clonepod
	interaction_flags_click = ALLOW_SILICON_REACH
	processing_flags = START_PROCESSING_MANUALLY
	fair_market_price = 5 // He nodded, because he knew I was right. Then he swiped his credit card to pay me for arresting him.

	var/heal_level //The clone is released once its health reaches this level.
	var/obj/machinery/computer/cloning/connected //So we remember the connected clone machine.
	var/mess = FALSE //Need to clean out it if it's full of exploded clone.
	var/speed_coeff
	var/efficiency

	var/fleshamnt = 1 //Amount of synthflesh needed per cloning cycle, is divided by efficiency

	var/datum/mind/clonemind
	var/grab_ghost_when = CLONER_MATURE_CLONE

	var/internal_radio = TRUE
	var/obj/item/radio/radio
	var/radio_key = /obj/item/encryptionkey/headset_med
	var/radio_channel = RADIO_CHANNEL_MEDICAL

	var/obj/effect/countdown/clonepod/countdown

	var/list/unattached_flesh = list()
	/// The amount of elements in unattached_flesh when it was re-populated
	var/flesh_number = 0
	var/datum/bank_account/current_insurance
	var/experimental_pod = FALSE //experimental cloner will have true. TRUE allows you to clone a weird brain after scanning it.
	/// The sound loop that can be heard when processing.
	var/datum/looping_sound/cryo_cell/soundloop

/obj/machinery/clonepod/Initialize(mapload)
	create_reagents(100, REFILLABLE)
	. = ..()
	countdown = new(src)
	soundloop = new(src)
	if(internal_radio)
		radio = new(src)
		radio.keyslot = new radio_key
		radio.subspace_transmission = TRUE
		radio.canhear_range = 0
		radio.recalculateChannels()

/obj/machinery/clonepod/Destroy()
	if(occupant)
		// Random comment: this is a bad situation since breaking the pod ejects the occupant
		log_cloning("[key_name(occupant)] ejected from [src] at [AREACOORD(src)] due to Destroy().")
	eject_clone()
	QDEL_NULL(radio)
	QDEL_NULL(countdown)
	connected?.detach_clonepod(src)
	QDEL_LIST(unattached_flesh)
	QDEL_NULL(soundloop)
	return ..()

/obj/machinery/clonepod/update_icon_state()
	. = ..()
	if(panel_open)
		icon_state = "[base_icon_state]_0_maintenance"
	else if(mess)
		icon_state = "[base_icon_state]_g"
	else if(occupant)
		icon_state = "[base_icon_state]_1"
	else
		icon_state = "[base_icon_state]_0"

/obj/machinery/clonepod/RefreshParts()
	. = ..()
	speed_coeff = 0
	efficiency = 0
	reagents.maximum_volume = 0
	fleshamnt = 1
	for(var/obj/item/reagent_containers/cup/G in component_parts)
		reagents.maximum_volume += G.volume
		G.reagents.trans_to(src, G.reagents.total_volume)
	for(var/datum/stock_part/scanning_module/S in component_parts)
		efficiency += S.tier
		fleshamnt = 1 / max(efficiency - 1, 1)
	for(var/datum/stock_part/manipulator/manipulator in component_parts)
		speed_coeff += manipulator.tier
	heal_level = clamp((efficiency * 15) + 10, MINIMUM_HEAL_LEVEL, 100)

/obj/machinery/clonepod/add_context_self(datum/screentip_context/context, mob/user)
	. = ..()
	context.add_alt_click_action("Dump reagents")

/obj/machinery/clonepod/click_alt(mob/user)
	if (tgui_alert(user, "Are you sure you want to empty the cloning pod?", "Empty Reagent Storage", list("Yes", "No")) != "Yes")
		return CLICK_ACTION_BLOCKING
	to_chat(user, span_notice("You empty \the [src]'s release valve onto the floor."))

	var/turf/our_turf = get_turf(src)

	playsound(our_turf, 'sound/effects/slosh.ogg', 25, TRUE)
	var/mutable_appearance/splash_animation = mutable_appearance('icons/effects/effects.dmi', "splash_floor")
	splash_animation.color = mix_color_from_reagents(reagents.reagent_list)
	our_turf.flick_overlay_view(splash_animation, 1 SECONDS)

	reagents.expose(our_turf, TOUCH)
	reagents.clear_reagents()
	return CLICK_ACTION_SUCCESS

/obj/machinery/clonepod/examine(mob/user)
	. = ..()
	var/mob/living/living_occupant = occupant
	if(mess)
		. += span_warning("It's filled with blood and viscera. You swear you can see it moving...")
	if(is_operational && istype(living_occupant) && living_occupant.stat != DEAD)
		. += span_notice("Current clone cycle is [round(get_completion())]% complete.")

	if(in_range(user, src) || isobserver(user))
		. += span_notice("The status display reads: Cloning speed at <b>[speed_coeff*50]%</b>. Predicted amount of cellular damage: <b>[100-heal_level]%</b>")
		. += span_notice("Storing up to <b>[reagents.maximum_volume]cm<sup>3</sup></b> of synthflesh.")
		. += span_notice("Synthflesh consumption at <b>[round(fleshamnt * 90)]cm<sup>3</sup></b> per clone.")
		. += span_notice("The reagent display reads: [round(reagents.total_volume, 1)] / [reagents.maximum_volume] cm<sup>3</sup>")
		if(efficiency > 5)
			. += span_notice("[src] has been upgraded to support autoprocessing and apply beneficial mutations.")

//Clonepod

/obj/machinery/clonepod/return_air()
	var/datum/gas_mixture/nitrogen_atmosphere = new
	nitrogen_atmosphere.set_gas(/datum/gas/nitrogen, 104)
	nitrogen_atmosphere.temperature = T20C
	return nitrogen_atmosphere

/obj/machinery/clonepod/proc/get_completion()
	if(isliving(occupant))
		var/mob/living/living_occupant = occupant
		return (100 * ((living_occupant.health + 100) / (heal_level + 100)))
	return 0

//Start growing a human clone in the pod!
/obj/machinery/clonepod/proc/growclone(CLONING_STRICT_ARGS(clonename, unique_identity, unique_enzymes, mutation_index, given_mind, last_death, datum/species/mrace, list/features, factions, datum/bank_account/insurance, list/traumas, body_only, experimental, gender, age, datum/blood_type/blood_type))
	if(!reagents.has_reagent(/datum/reagent/medicine/synthflesh, fleshamnt))
		connected?.temp = "Cannot start cloning: Not enough synthflesh."
		return ERROR_NO_SYNTHFLESH
	if(panel_open)
		return ERROR_PANEL_OPENED
	if(mess || occupant)
		return ERROR_MESS_OR_ATTEMPTING
	if(experimental && !experimental_pod)
		return ERROR_MISSING_EXPERIMENTAL_POD
	if(!is_operational)
		return ERROR_NOT_OPERATIONAL

	if(!body_only && (!experimental || !experimental_pod))
		clonemind = given_mind
		if(!istype(clonemind))	//not a mind
			return ERROR_NOT_MIND
		if(last_death < 0) //presaved clone is not clonable
			return ERROR_PRESAVED_CLONE
		if(abs(clonemind.last_death - last_death) > 5) //You can't clone old ones. 5 seconds grace because a sync-failure can happen.
			return ERROR_OUTDATED_CLONE
		if(!QDELETED(clonemind.current))
			if(clonemind.current.stat != DEAD)	//mind is associated with a non-dead body
				return ERROR_ALREADY_ALIVE
			if(clonemind.current.suiciding) // Mind is associated with a body that is suiciding.
				return ERROR_COMMITED_SUICIDE
		if(!clonemind.active)
			// get_ghost() will fail if they're unable to reenter their body
			var/mob/dead/observer/G = clonemind.get_ghost()
			if(!G)
				return ERROR_SOUL_DEPARTED
			if(G.suiciding) // The ghost came from a body that is suiciding.
				return ERROR_SUICIDED_BODY
		current_insurance = insurance

	var/mob/living/carbon/human/new_clone = new(src)

	clonename ||= "clone ([rand(1,999)])" //to prevent null names
	new_clone.real_name = clonename
	new_clone.gender = sanitize_gender(gender, plural = TRUE, neuter = TRUE, default = new_clone.gender)
	if(age)
		new_clone.age = age

	new_clone.hardset_dna(unique_identity, mutation_index, clonename, blood_type, mrace, features)
	if(unique_enzymes)
		new_clone.dna.unique_enzymes = unique_enzymes

	if(!HAS_TRAIT(new_clone, TRAIT_GENELESS))//dont apply mutations if the species is Mutation proof.
		if(efficiency > 2)
			new_clone.dna.remove_mutation_group(GLOB.not_good_mutations | GLOB.bad_mutations)
			if(efficiency > 5 && prob(20))
				new_clone.easy_random_mutate(POSITIVE)
		else if(prob(50))
			new_clone.easy_random_mutate(NEGATIVE | MINOR_NEGATIVE)

	// Prevents an extreme edge case where clones could speak if they said something at exactly the right moment.
	// 5 seconds is just a number that I chose.
	new_clone.adjust_silence(5 SECONDS)

	// Get the clone body ready
	set_occupant(new_clone)
	update_appearance(UPDATE_ICON_STATE)
	maim_clone(new_clone)
	new_clone.Unconscious(8 SECONDS)

	// Transfer/generate consciousness
	var/result = CLONING_SUCCESS
	if(!body_only && (!experimental || !experimental_pod)) //everything should be perfect to none
		clonemind.transfer_to(new_clone)
	else if(experimental || !body_only)
		current_insurance = insurance
		offer_to_ghost(new_clone)
		result = CLONING_SUCCESS_EXPERIMENTAL

	if(new_clone.mind)
		if(grab_ghost_when == CLONER_FRESH_CLONE)
			new_clone.grab_ghost()
			to_chat(new_clone, span_notice("<b>Consciousness slowly creeps over you as your body regenerates.</b><br><i>So this is what cloning feels like?</i>"))

		if(grab_ghost_when == CLONER_MATURE_CLONE)
			new_clone.ghostize(TRUE) //Only does anything if they were still in their old body and not already a ghost
			to_chat(new_clone.get_ghost(TRUE), span_notice("Your body is beginning to regenerate in a cloning pod. You will become conscious when it is complete."))

	new_clone.faction |= factions
	for(var/datum/brain_trauma/brain_trauma as anything in traumas)
		var/datum/brain_trauma/cloned_trauma = brain_trauma.on_clone()
		if(cloned_trauma)
			new_clone.gain_trauma(cloned_trauma, brain_trauma.resilience)

	new_clone.set_cloned_appearance()
	new_clone.set_suicide(FALSE)

	return result

/obj/machinery/clonepod/proc/offer_to_ghost(mob/living/carbon/H)
	set waitfor = FALSE
	var/datum/poll_config/config = new(
		check_jobban = ROLE_EXPERIMENTAL_CLONE,
		poll_time = 30 SECONDS,
		jump_target = src,
		role_name_text = "[H.real_name]'s experimental clone?",
		alert_pic = src,
		amount_to_pick = 1,
	)
	var/mob/dead/observer/candidate = SSpolling.poll_ghosts_for_target(config, H)
	if(candidate)
		H.key = candidate.key

		log_game("[key_name(candidate)] became [H.real_name]'s experimental clone.")
		message_admins("[key_name_admin(candidate)] became [H.real_name]'s experimental clone.")
		to_chat(H, span_warning("You will instantly die if you do 'ghost'. Please stand by until the cloning is done."))

//Grow clones to maturity then kick them out.  FREELOADERS
/obj/machinery/clonepod/process()
	var/mob/living/living_occupant = occupant

	// Check if we have enough synthflesh
	if(!reagents.has_reagent(/datum/reagent/medicine/synthflesh, fleshamnt))
		eject_clone()
		log_cloning("[key_name(living_occupant)] ejected from [src] at [AREACOORD(src)] due to insufficient material.")
		connected?.temp = "Clone Ejected: Not enough material."
		radio?.talk_into(src, "The cloning of [living_occupant.real_name] has been ended prematurely due to insufficient material.", radio_channel)
		return

	// Steal their money
	if(SSeconomy.full_ancap && fair_market_price && seller_department)
		if(!current_insurance)
			eject_clone()
			log_cloning("[key_name(living_occupant)] ejected from [src] at [AREACOORD(src)] due to invalid bank account.")
			connected?.temp = "Clone Ejected: No bank account."
			radio?.talk_into(src, "The cloning of [living_occupant.real_name] has been terminated due to no bank account to draw payment from.", radio_channel)
			return
		if(!current_insurance.adjust_money(-fair_market_price))
			eject_clone()
			log_cloning("[key_name(living_occupant)] ejected from [src] at [AREACOORD(src)] due to insufficient funds.")
			connected?.temp = "Clone Ejected: Out of Money."
			radio?.talk_into(src, "The cloning of [living_occupant.real_name] has been ended prematurely due to being unable to pay.", radio_channel)
			return

		var/list/dept_list = SSeconomy.get_dept_id_by_bitflag(seller_department)
		if(length(dept_list))
			var/money_per_department = round(fair_market_price / length(dept_list))
			for(var/datum/bank_account/department/department_to_pay in dept_list)
				department_to_pay.adjust_money(money_per_department)

	// Autoeject corpses and suiciding dudes
	if(living_occupant.stat == DEAD || living_occupant.suiciding)
		connected?.temp = "Clone Rejected: Deceased."
		radio?.talk_into(src, "The cloning of [living_occupant.real_name] has been aborted due to unrecoverable tissue failure.", radio_channel)
		eject_clone()
		log_cloning("[key_name(living_occupant)] ejected from [src] at [AREACOORD(src)] after suiciding.")
		return

	// Not quite finished yet.
	else if(living_occupant.getCloneLoss() > (100 - heal_level))
		living_occupant.Unconscious(8 SECONDS)

		var/dmg_mult = CONFIG_GET(number/damage_multiplier)
		living_occupant.adjustCloneLoss((speed_coeff / 2) * -dmg_mult, forced = TRUE)

		reagents.remove_reagent(/datum/reagent/medicine/synthflesh, fleshamnt)

		var/progress = CLONE_INITIAL_DAMAGE - living_occupant.getCloneLoss() + (100 - MINIMUM_HEAL_LEVEL)
		var/milestone = CLONE_INITIAL_DAMAGE / flesh_number
		var/installed = flesh_number - unattached_flesh.len
		if((progress / milestone) >= installed)
			// attach some flesh
			var/obj/item/I = pick_n_take(unattached_flesh)
			if(isorgan(I))
				var/obj/item/organ/O = I
				O.organ_flags &= ~ORGAN_FROZEN
				O.Insert(living_occupant)
			else if(isbodypart(I))
				var/obj/item/bodypart/BP = I
				BP.try_attach_limb(living_occupant)

		use_power(5000 * speed_coeff) //This might need tweaking.
		return

	connected?.temp = "Cloning Process Complete."
	radio?.talk_into(src, "The cloning cycle of [living_occupant.real_name] is complete.", radio_channel)

	// Sometimes organs/limbs are missing if the cloner is upgraded to high levels
	for(var/i in unattached_flesh)
		if(isorgan(i))
			var/obj/item/organ/O = i
			O.organ_flags &= ~ORGAN_FROZEN
			O.Insert(living_occupant)
		else if(isbodypart(i))
			var/obj/item/bodypart/BP = i
			BP.try_attach_limb(living_occupant)

	log_cloning("[key_name(living_occupant)] completed cloning cycle in [src] at [AREACOORD(src)].")
	eject_clone()

/obj/machinery/clonepod/on_set_is_operational(old_value)
	if(!occupant)
		return
	if(is_operational)
		begin_processing()
		return

	connected?.temp = "Clone Ejected: Loss of power."
	log_cloning("[key_name(occupant)] ejected from [src] at [AREACOORD(src)] due to power loss.")
	eject_clone()
	end_processing()

/obj/machinery/clonepod/set_occupant(atom/movable/new_occupant)
	if(new_occupant)
		if(is_operational)
			begin_processing()
			countdown.start()
			soundloop.start()
			new_occupant.add_traits(CLONING_POD_TRAITS, CLONING_POD_TRAIT)
	else // setting to null
		end_processing()
		countdown.stop()
		soundloop.stop()
		occupant.remove_traits(CLONING_POD_TRAITS, CLONING_POD_TRAIT)
	return ..()

REGISTER_BUFFER_HANDLER(/obj/machinery/clonepod)

DEFINE_BUFFER_HANDLER(/obj/machinery/clonepod)
	if(istype(buffer, /obj/machinery/computer/cloning))
		if(get_area(buffer) != get_area(src))
			to_chat(user, "<font color = #666633>-% Cannot link machines across power zones. %-</font color>")
			return NONE
		to_chat(user, "<font color = #666633>-% Successfully linked [buffer] with [src]. %-</font color>")
		var/obj/machinery/computer/cloning/comp = buffer
		connected?.detach_clonepod(src)
		comp.attach_clonepod(src)
		return COMPONENT_BUFFER_RECEIVED
	else if (TRY_STORE_IN_BUFFER(buffer_parent, src))
		to_chat(user, "<font color = #666633>-% Successfully stored [src] in buffer. %-</font color>")
		return COMPONENT_BUFFER_RECEIVED

	return NONE

/obj/machinery/clonepod/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!tool.GetID())
		return NONE
	if(!check_access(tool))
		to_chat(user, span_danger("Access Denied."))
		return ITEM_INTERACT_BLOCKING
	if(!occupant && !mess)
		to_chat(user, span_danger("Error: Pod has no occupant."))
		return ITEM_INTERACT_BLOCKING

	if(isliving(occupant))
		var/mob/living/living_occupant = occupant
		connected?.temp = "Emergency Ejection"
		radio?.talk_into(src, "An emergency ejection of [living_occupant.real_name] has occurred. Survival not guaranteed.", radio_channel)
		to_chat(user, span_notice("You force an emergency ejection."))
		log_cloning("[key_name(user)] manually ejected [key_name(living_occupant)] from [src] at [AREACOORD(src)].")
		log_combat(user, living_occupant, "ejected", tool, "from [src]", important = FALSE)
	add_fingerprint(user)
	eject_clone()
	return ITEM_INTERACT_SUCCESS

/obj/machinery/clonepod/screwdriver_act(mob/living/user, obj/item/tool)
	if(!occupant && !mess && default_deconstruction_screwdriver(user, "[base_icon_state]_0_maintenance", "[base_icon_state]_0", tool))
		return ITEM_INTERACT_SUCCESS
	return ITEM_INTERACT_BLOCKING

/obj/machinery/clonepod/crowbar_act(mob/living/user, obj/item/tool)
	if(default_deconstruction_crowbar(tool))
		return ITEM_INTERACT_SUCCESS
	return ITEM_INTERACT_BLOCKING

/obj/machinery/clonepod/should_emag(mob/user)
	return !!occupant

/obj/machinery/clonepod/on_emag(mob/user)
	..()
	to_chat(user, span_warning("You corrupt the genetic compiler."))
	malfunction()
	add_fingerprint(user)
	log_cloning("[key_name(user)] emagged [src] at [AREACOORD(src)], causing it to malfunction.")
	log_combat(user, src, "emagged", null, occupant ? "[occupant] inside, killing them via malfunction." : null, important = FALSE)

/obj/machinery/clonepod/proc/eject_clone()
	var/atom/drop_loc = drop_location()

	if(mess) //Clean that mess and dump those gibs!
		for(var/obj/item/flesh in unattached_flesh)
			flesh.forceMove(drop_loc)
			if(isorgan(flesh))
				var/obj/item/organ/dropped_organ = flesh
				dropped_organ.organ_flags &= ~ORGAN_FROZEN
		unattached_flesh.Cut()
		mess = FALSE
		new /obj/effect/gibspawner/generic(drop_loc, occupant)
		visible_message(
			message = span_danger("[src] dumps the eviscerated organs on the floor!"),
			blind_message = span_hear("You hear a splat."),
		)
		update_appearance(UPDATE_ICON_STATE)
		return

	if(!occupant)
		return

	var/mob/living/living_occupant = occupant

	if(HAS_TRAIT(living_occupant, TRAIT_NOCLONELOSS))
		var/cl_loss = living_occupant.getCloneLoss()
		living_occupant.adjustBruteLoss(cl_loss, updating_health = FALSE)
		living_occupant.setCloneLoss(0, forced = TRUE)

	current_insurance = null

	if(grab_ghost_when == CLONER_MATURE_CLONE)
		living_occupant.grab_ghost()
		to_chat(occupant, span_notice("<b>There is a bright flash!</b><br><i>You feel like a new being.</i>"))
		var/postclonemessage = CONFIG_GET(string/policy_postclonetext)
		if(postclonemessage)
			to_chat(occupant, postclonemessage)
		living_occupant.flash_act()

	occupant.forceMove(drop_loc)
	update_appearance(UPDATE_ICON_STATE)
	living_occupant.domutcheck() //Waiting until they're out before possible monkeyizing.
	QDEL_LIST(unattached_flesh)
	playsound(src, 'goon/sounds/machines/sleeper_close.ogg', 50, TRUE)
	clonemind = null

/obj/machinery/clonepod/proc/malfunction()
	var/mob/living/living_occupant = occupant
	if(!living_occupant)
		return

	connected?.temp = "Critical Error!"
	radio?.talk_into(src, "Critical error! Please contact a Thinktronic Systems technician, as your warranty may be affected.", radio_channel)
	mess = TRUE
	update_appearance(UPDATE_ICON_STATE)
	// Remove every bit that's grown back so far to drop later, also destroys bits that haven't grown yet
	maim_clone(living_occupant)
	if(clonemind && living_occupant.mind != clonemind)
		clonemind.transfer_to(living_occupant)
	living_occupant.grab_ghost() // We really just want to make you suffer.
	flash_color(living_occupant, flash_color="#960000", flash_time = 5 SECONDS)
	to_chat(living_occupant, span_warning("<b>Agony blazes across your consciousness as your body is torn apart.</b><br><i>Is this what dying is like? Yes it is.</i>"))
	playsound(src, 'sound/machines/warning-buzzer.ogg', 50)
	SEND_SOUND(living_occupant, sound('sound/hallucinations/veryfar_noise.ogg',0,1,50))
	log_cloning("[key_name(living_occupant)] destroyed within [src] at [AREACOORD(src)] due to malfunction.")
	QDEL_IN(living_occupant, 4 SECONDS)

/obj/machinery/clonepod/relaymove(mob/user)
	container_resist(user)

/obj/machinery/clonepod/container_resist(mob/living/user)
	if(user.stat == CONSCIOUS)
		eject_clone()

/obj/machinery/clonepod/emp_act(severity)
	. = ..()
	if (. & EMP_PROTECT_SELF)
		return

	if(!occupant || !prob(100 / (severity * efficiency)))
		return
	var/mob/living/living_occupant = occupant
	connected?.temp = Gibberish("EMP-caused Accidental Ejection")
	radio?.talk_into(src, Gibberish("Exposure to electromagnetic fields has caused the ejection of [living_occupant.real_name] prematurely."), radio_channel)
	eject_clone()
	log_cloning("[key_name(living_occupant)] ejected from [src] at [AREACOORD(src)] due to EMP pulse.")

/obj/machinery/clonepod/ex_act(severity, target)
	..()
	if(!QDELETED(src) && occupant)
		log_cloning("[key_name(occupant)] ejected from [src] at [AREACOORD(src)] due to explosion.")
		eject_clone()

/obj/machinery/clonepod/deconstruct(disassembled = TRUE)
	for(var/obj/item/reagent_containers/cup/G in component_parts)
		reagents.trans_to(G, G.reagents.maximum_volume)
	if(occupant)
		var/mob/living/living_occupant = occupant
		eject_clone()
		log_cloning("[key_name(living_occupant)] ejected from [src] at [AREACOORD(src)] due to deconstruction.")
	..()

/**
 * Rips all of the limbs and organs out of a clone and stuffs them into the unattached_flesh list.
 */
/obj/machinery/clonepod/proc/maim_clone(mob/living/carbon/human/H)
	QDEL_LIST(unattached_flesh)

	//Yeah, clones start with very low health, not with random, because why would they start with random health
	H.setCloneLoss(CLONE_INITIAL_DAMAGE, forced = TRUE)

	// In addition to being cellularly damaged, they also have no limbs or internal organs.
	// Applying brainloss is done when the clone leaves the pod, so application of traumas can happen
	// based on the level of damage sustained.
	if(!HAS_TRAIT(H, TRAIT_NODISMEMBER))
		var/static/list/zones = list(BODY_ZONE_R_ARM, BODY_ZONE_L_ARM, BODY_ZONE_R_LEG, BODY_ZONE_L_LEG)
		for(var/zone in zones)
			var/obj/item/bodypart/limb = H.get_bodypart(zone)
			if(limb)
				limb.drop_limb()
				limb.forceMove(src)
				unattached_flesh += limb

	for(var/obj/item/organ/organ as anything in H.internal_organs)
		if(organ.organ_flags & ORGAN_VITAL)
			continue
		organ.organ_flags |= ORGAN_FROZEN
		organ.Remove(H, special=TRUE)
		organ.forceMove(src)
		unattached_flesh += organ

	flesh_number = unattached_flesh.len

/obj/machinery/clonepod/prefilled

/obj/machinery/clonepod/prefilled/Initialize(mapload)
	. = ..()
	reagents.add_reagent(/datum/reagent/medicine/synthflesh, 100)

//Experimental cloner; clones a body regardless of the owner's status.
/obj/machinery/clonepod/experimental
	name = "experimental cloning pod"
	desc = "An ancient cloning pod. It seems to be an early prototype of the experimental cloners used in Nanotrasen Stations."
	icon = 'icons/obj/machines/cloning.dmi'
	icon_state = "pod_0"
	req_access = null
	circuit = /obj/item/circuitboard/machine/clonepod/experimental
	internal_radio = FALSE
	experimental_pod = TRUE

//The return of data disks?? Just for transferring between genetics machine/cloning machine.
//TO-DO: Make the genetics machine accept them.
/obj/item/disk/data
	name = "cloning data disk"
	icon_state = "datadisk0" //Gosh I hope syndies don't mistake them for the nuke disk.
	var/list/genetic_makeup_buffer = list()
	var/datum/record/cloning/data
	var/list/mutations = list()
	var/max_mutations = 6
	var/read_only = FALSE //Well,it's still a floppy disk

//Disk stuff.
/obj/item/disk/data/Initialize(mapload)
	. = ..()
	icon_state = "datadisk[rand(0,6)]"
	add_overlay("datadisk_gene")

/obj/item/disk/data/Destroy(force)
	. = ..()
	QDEL_NULL(data)

/obj/item/disk/data/attack_self(mob/user)
	read_only = !read_only
	to_chat(user, span_notice("You flip the write-protect tab to [read_only ? "protected" : "unprotected"]."))

/obj/item/disk/data/examine(mob/user)
	. = ..()
	. += span_notice("The write-protect tab is set to [read_only ? "protected" : "unprotected"].")

/obj/item/disk/data/debug
	name = "Debug genetic data disk"
	desc = "A disk that contains all existing genetic mutations."
	max_mutations = 100

/obj/item/disk/data/debug/Initialize(mapload)
	. = ..()
	for(var/datum/mutation/HM as anything in GLOB.all_mutations)
		mutations += new HM

/*
 *	Manual -- A big ol' manual.
 */

/obj/item/paper/guides/jobs/medical/cloning
	name = "paper - 'H-87 Cloning Apparatus Manual"
	default_raw_text = {"<h4>Getting Started</h4>
		Congratulations, your station has purchased the H-87 industrial cloning device!<br>
		Using the H-87 is almost as simple as brain surgery! Simply insert the target humanoid into the scanning chamber and select the scan option to create a new profile!<br>
		<b>That's all there is to it!</b><br>
		<i>Notice, cloning system cannot scan inorganic life or small primates.  Scan may fail if subject has suffered extreme brain damage.</i><br>
		<p>Clone profiles may be viewed through the profiles menu. Scanning implants a complementary HEALTH MONITOR IMPLANT into the subject, which may be viewed from each profile.
		Profile Deletion has been restricted to \[Station Head\] level access.</p>
		<h4>Cloning from a profile</h4>
		Cloning is as simple as pressing the CLONE option at the bottom of the desired profile.<br>
		Per your company's EMPLOYEE PRIVACY RIGHTS agreement, the H-87 has been blocked from cloning crewmembers while they are still alive.<br>
		<br>
		<p>The provided CLONEPOD SYSTEM will produce the desired clone.  Standard clone maturation times (With SPEEDCLONE technology) are roughly 90 seconds.
		The cloning pod may be unlocked early with any \[Medical Researcher\] ID after initial maturation is complete.</p><br>
		<i>Please note that resulting clones may have a small DEVELOPMENTAL DEFECT as a result of genetic drift.</i><br>
		<h4>Profile Management</h4>
		<p>The H-87 (as well as your station's standard genetics machine) can accept STANDARD DATA DISKETTES.
		These diskettes are used to transfer genetic information between machines and profiles.
		A load/save dialog will become available in each profile if a disk is inserted.</p><br>
		<i>A good diskette is a great way to counter aforementioned genetic drift!</i><br>
		<br>
		<font size=1>This technology produced under license from Thinktronic Systems, LTD.</font>"}

#undef CLONE_INITIAL_DAMAGE
#undef MINIMUM_HEAL_LEVEL
#undef CLONING_POD_TRAITS
