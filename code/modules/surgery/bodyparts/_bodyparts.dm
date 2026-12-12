
/obj/item/bodypart
	abstract_type = /obj/item/bodypart
	name = "limb"
	desc = "Why is it detached..."

	force = 6
	throwforce = 3
	stamina_damage = 40
	stamina_cost = 23
	stamina_critical_chance = 5

	w_class = WEIGHT_CLASS_SMALL
	icon = 'icons/mob/human/bodyparts.dmi'
	icon_state = ""
	/// The icon for Organic limbs using greyscale
	VAR_PROTECTED/icon_greyscale = DEFAULT_BODYPART_ICON_ORGANIC
	///The icon for non-greyscale limbs
	VAR_PROTECTED/icon_static = 'icons/mob/human/bodyparts.dmi'
	///The icon for husked limbs
	VAR_PROTECTED/icon_husk = 'icons/mob/human/bodyparts.dmi'
	///Cache of limb icon files that have been tone shifted for husking, keyed by the source file. See huskify_image()
	var/static/list/husk_icon_cache = list()
	///The type of husk for building an iconstate
	var/husk_type = "humanoid"
	///The color to multiply the greyscaled husk sprites by. Can be null. Old husk sprite chest color is #A6A6A6
	var/husk_color = "#A6A6A6"

	layer = BELOW_MOB_LAYER //so it isn't hidden behind objects when on the floor
	/// The mob that "owns" this limb
	/// DO NOT MODIFY DIRECTLY. Use update_owner()
	var/mob/living/carbon/owner

	/**
	 * A bitfield of biological states
	 * Set to BIO_STANDARD_UNJOINTED because most species have both flesh bone and blood in their limbs.
	 */
	var/biological_state = BIO_STANDARD_UNJOINTED
	///A bitfield of bodytypes for surgery, and misc information
	var/bodytype = BODYTYPE_ORGANIC
	///A bitfield of bodyshapes for clothing and other sprite information
	var/bodyshape = BODYSHAPE_HUMANOID
	///Defines when a bodypart should not be changed. Example: BP_BLOCK_CHANGE_SPECIES prevents the limb from being overwritten on species gain
	var/change_exempt_flags = NONE
	///Random flags that describe this bodypart
	var/bodypart_flags = BODYPART_VIRGIN
	/// What state is the bodypart in for determining surgery availability
	VAR_FINAL/surgery_state = NONE
	/// Typepath of this limb as a stump
	var/stump_typepath
	/// What items we drop whenever we're butchered
	/// If unset, the bodypart cannot be butchered
	var/list/butcher_drops = null
	/// What skeleton limb, if any, we replace ourselves with when butchered?
	var/obj/item/bodypart/butcher_replacement = null
	/// How much meat do we add to butcher_drops when automatically generating them from our species datum?
	var/base_meat_amount = 1
	/// Init cache for our butcher drops
	var/static/list/butcher_drop_cache = list()
	/// ID of a species to use as an override for species-based biological logic, such as what species to pull the meat from, if our limb_id doesn't match
	var/species_id = null

	///Whether the bodypart (and the owner) is husked.
	var/is_husked = FALSE
	///The ID of a species used to generate the icon. Needs to match the icon_state portion in the limbs file!
	var/limb_id = SPECIES_HUMAN
	//Defines what sprite the limb should use if it is also sexually dimorphic.
	var/limb_gender = "m"
	///Is there a sprite difference between male and female?
	var/is_dimorphic = FALSE
	///The actual color a limb is drawn as, set by /proc/update_limb()
	var/draw_color //NEVER. EVER. EDIT THIS VALUE OUTSIDE OF UPDATE_LIMB. I WILL FIND YOU. It ruins the limb icon pipeline.
	///If this limb should have emissive overlays
	var/is_emissive = FALSE

	/// BODY_ZONE_CHEST, BODY_ZONE_L_ARM, etc , used for def_zone
	var/body_zone
	/// The body zone of this part in english ("chest", "left arm", etc) without the species attached to it
	var/plaintext_zone
	var/aux_zone // used for hands
	var/aux_layer = BODYPARTS_LAYER
	/// bitflag used to check which clothes cover this bodypart
	var/body_part
	/// List of obj/item's embedded inside us. Managed by embedded components, do not modify directly
	var/list/embedded_objects = list()
	/// are we a hand? if so, which one!
	var/held_index = 0
	/// A speed modifier we apply to the owner when attached, if any. Positive numbers make it move slower, negative numbers make it move faster.
	var/movespeed_contribution = 0

	// Limb disabling variables
	///Whether it is possible for the limb to be disabled whatsoever. TRUE means that it is possible.
	var/can_be_disabled = FALSE //Defaults to FALSE, as only human limbs can be disabled, and only the appendages.
	///Controls if the limb is disabled. TRUE means it is disabled (similar to being removed, but still present for the sake of targeted interactions).
	var/bodypart_disabled = FALSE

	// Damage variables
	///A mutiplication of the burn and brute damage that the limb's stored damage contributes to its attached mob's overall wellbeing.
	var/body_damage_coeff = 1
	///The current amount of brute damage the limb has
	var/brute_dam = 0
	///The current amount of burn damage the limb has
	var/burn_dam = 0
	///The maximum "physical" damage a bodypart can take. Set by children
	var/max_damage = 0

	//Used in determining overlays for limb damage states. As the mob receives more burn/brute damage, their limbs update to reflect.
	var/brutestate = 0
	var/burnstate = 0

	//Multiplicative damage modifiers
	/// Brute damage gets multiplied by this on receive_damage()
	var/brute_modifier = 1
	/// Burn damage gets multiplied by this on receive_damage()
	var/burn_modifier = 1
	/// Stun damage gets multiplied by this on receive_damage()
	//var/stun_modifier = 1 (this should probably be here. TODO: implement this on limbs rather than species, jackass)

	// Damage reduction variables for damage handled on the limb level. Handled after worn armor.
	/// Amount subtracted from brute damage inflicted on the limb.
	var/brute_reduction = 0
	/// Amount subtracted from burn damage inflicted on the limb.
	var/burn_reduction = 0

	//Coloring and proper item icon update
	var/skin_tone = ""
	var/species_color = ""
	///Limbs need this information as a back-up incase they are generated outside of a carbon (limbgrower)
	var/should_draw_greyscale = TRUE
	///An "override" color that can be applied to ANY limb, greyscale or not.
	var/variable_color = ""
	/// The cached info about the blood this organ belongs to, set during on_removal()
	var/list/blood_dna_info

	var/px_x = 0
	var/px_y = 0

	///the type of damage overlay (if any) to use when this bodypart is bruised/burned.
	var/dmg_overlay_type = "human"

	//Damage messages used by help_shake_act()
	var/light_brute_msg = "bruised and feels sore"
	var/medium_brute_msg = "battered"
	var/heavy_brute_msg = "mangled"

	var/light_burn_msg = "red and feels numb"
	var/medium_burn_msg = "blistered"
	var/heavy_burn_msg = "like its peeling away"

	/// So we know if we need to scream if this limb hits max damage
	var/last_maxed

	///A list of all bodypart overlays to draw
	var/list/bodypart_overlays
	///A list of all bodypart textures to apply
	var/list/bodypart_textures

	/// Type of an attack from this limb does. Arms will do punches, Legs for kicks, and head for bites. (TO ADD: tactical chestbumps)
	var/attack_type = BRUTE
	/// the verb used for an unarmed attack when using this limb, such as arm.unarmed_attack_verb = punch
	var/unarmed_attack_verb = "bump"
	/// what visual effect is used when this limb is used to strike someone.
	var/unarmed_attack_effect = ATTACK_EFFECT_PUNCH
	/// Sounds when this bodypart is used in an umarmed attack
	var/sound/unarmed_attack_sound = 'sound/weapons/punch/punch1.ogg'
	var/sound/unarmed_miss_sound = 'sound/weapons/punch/punchmiss.ogg'
	///punch damage this bodypart can give
	var/unarmed_damage = 1

	/// Traits that are given to the holder of the part. This does not update automatically on life(), only when the organs are initially generated or inserted!
	var/list/bodypart_traits
	/// The name of the trait source that the organ gives. Should not be altered during the events of gameplay, and will cause problems if it is.
	var/bodypart_trait_source = BODYPART_TRAIT
	/// List of the above datums which have actually been instantiated, managed automatically
	var/list/feature_offsets = list()

/obj/item/bodypart/Initialize(mapload)
	. = ..()
	if(can_be_disabled)
		RegisterSignal(src, SIGNAL_ADDTRAIT(TRAIT_PARALYSIS), PROC_REF(on_paralysis_trait_gain))
		RegisterSignal(src, SIGNAL_REMOVETRAIT(TRAIT_PARALYSIS), PROC_REF(on_paralysis_trait_loss))

	RegisterSignal(src, COMSIG_ATOM_RESTYLE, PROC_REF(on_attempt_feature_restyle))

	if(!IS_ORGANIC_LIMB(src))
		grind_results = null

	var/innate_state = NONE
	if(!LIMB_HAS_SKIN(src))
		innate_state |= SKINLESS_SURGERY_STATES
	if(!LIMB_HAS_BONES(src))
		innate_state |= BONELESS_SURGERY_STATES
	if(!LIMB_HAS_VESSELS(src))
		innate_state |= VESSELLESS_SURGERY_STATES
	if(innate_state)
		add_surgical_state(innate_state)

	name = "[limb_id] [parse_zone(body_zone)]"
	if(is_dimorphic)
		limb_gender = pick("m", "f")
	// There's a lot of bodyparts in the world, and we don't need to have separate drops on each and every one of them
	var/list/drop_results = get_butcher_drops()
	if (length(drop_results))
		butcher_drops = drop_results
		butcher_drop_cache[type] = butcher_drops
	update_limb(TRUE)
	update_icon_dropped()

/obj/item/bodypart/Destroy()
	if(owner && !QDELETED(owner))
		forced_removal(special = FALSE, dismembered = TRUE, move_to_floor = FALSE)
		update_owner(null)
	/*
	for(var/wound in wounds)
		qdel(wound) // wounds is a lazylist, and each wound removes itself from it on deletion.
	if(length(wounds))
		stack_trace("[type] qdeleted with [length(wounds)] uncleared wounds")
		wounds.Cut()
	*/

	owner = null

	// Overlays and textures may be owned by something else like a status effect,
	// so we remove them rather than delete them
	for(var/datum/bodypart_overlay/remaining_overlay in bodypart_overlays)
		remove_bodypart_overlay(remaining_overlay, update = FALSE)
	for(var/datum/bodypart_texture/remaining_texture in bodypart_textures)
		remove_bodypart_texture(remaining_texture, update = FALSE)

	for(var/atom/movable/movable in contents)
		qdel(movable)

	QDEL_LIST_ASSOC_VAL(feature_offsets)

	return ..()

/obj/item/bodypart/ex_act(severity, target)
	if(owner) //trust me bro you dont want this
		return FALSE
	return  ..()


/// Returns an assoc list of items dropped when the limb is butchered
/// force - Force an update of drops ignoring the cache
/obj/item/bodypart/proc/get_butcher_drops(force = FALSE)
	if(!isnull(butcher_drops) && !force)
		return butcher_drops
	if(butcher_drop_cache[type] && !force)
		return butcher_drop_cache[type]
	var/datum/species/species = GLOB.species_prototypes[GLOB.species_list[species_id || limb_id]]
	if (!species || !species.meat || !base_meat_amount)
		return null
	return list(species.meat = base_meat_amount)

/obj/item/bodypart/proc/on_forced_removal(atom/old_loc, dir, forced, list/old_locs)
	SIGNAL_HANDLER

	forced_removal(special = FALSE, dismembered = TRUE, move_to_floor = FALSE)

/// In-case someone, somehow only teleports someones limb
/obj/item/bodypart/proc/forced_removal(special, dismembered, move_to_floor)
	drop_limb(special, dismembered, move_to_floor)

	update_icon_dropped()

/obj/item/bodypart/examine(mob/user)
	SHOULD_CALL_PARENT(TRUE)

	. = ..()
	if(brute_dam >= DAMAGE_PRECISION)
		. += span_warning("This limb has [brute_dam > 30 ? "severe" : "minor"] bruising.")
	if(burn_dam >= DAMAGE_PRECISION)
		. += span_warning("This limb has [burn_dam > 30 ? "severe" : "minor"] burns.")
	if(limb_id)
		. += span_notice("It is a [limb_id] [parse_zone(body_zone)].")

	var/surgery_examine = get_surgery_examine()
	if(surgery_examine)
		. += surgery_examine

/**
 * Called when a bodypart is checked for injuries.
 */
/obj/item/bodypart/proc/check_for_injuries(mob/living/carbon/human/examiner)

	var/list/check_list = list()
	var/list/limb_damage = list(BRUTE = brute_dam, BURN = burn_dam)

	SEND_SIGNAL(src, COMSIG_BODYPART_CHECKED_FOR_INJURY, examiner, check_list, limb_damage)
	SEND_SIGNAL(examiner, COMSIG_CARBON_CHECKING_BODYPART, src, check_list, limb_damage)

	var/shown_brute = limb_damage[BRUTE]
	var/shown_burn = limb_damage[BURN]
	var/status = ""
	var/self_aware = HAS_TRAIT(examiner, TRAIT_SELF_AWARE)

	if(self_aware)
		if(!shown_brute && !shown_burn)
			status = "no damage"
		else
			status = "[shown_brute] brute damage and [shown_burn] burn damage"

	else
		if(shown_brute > (max_damage * 0.8))
			status += heavy_brute_msg
		else if(shown_brute > (max_damage * 0.4))
			status += medium_brute_msg
		else if(shown_brute > DAMAGE_PRECISION)
			status += light_brute_msg

		if(shown_brute > DAMAGE_PRECISION && shown_burn > DAMAGE_PRECISION)
			status += " and "

		if(shown_burn > (max_damage * 0.8))
			status += heavy_burn_msg
		else if(shown_burn > (max_damage * 0.2))
			status += medium_burn_msg
		else if(shown_burn > DAMAGE_PRECISION)
			status += light_burn_msg

		if(status == "")
			status = "OK"

	var/no_damage
	if(status == "OK" || status == "no damage")
		no_damage = TRUE

	var/is_disabled = ""
	if(bodypart_disabled)
		is_disabled = " is disabled"
		if(no_damage)
			is_disabled += " but otherwise"
		else
			is_disabled += " and"

	check_list += "<span class='[no_damage ? "notice" : "warning"]'>Your [plaintext_zone][is_disabled][self_aware ? " has " : " looks "][status].</span>"

	var/adept_organ_feeler = owner == examiner && HAS_TRAIT(examiner, TRAIT_SELF_AWARE)
	for(var/obj/item/organ/organ in src)
		if(organ.organ_flags & ORGAN_HIDDEN)
			continue
		var/feeling = organ.feel_for_damage(adept_organ_feeler)
		if(feeling)
			check_list += "\t[feeling]"

	/*
	for(var/datum/wound/wound as anything in wounds)
		var/wound_desc = wound.get_self_check_description(adept_organ_feeler)
		if(wound_desc)
			check_list += "\t[wound_desc]"
	*/

	var/surgery_check = get_surgery_self_check()
	if(surgery_check)
		check_list += "\t[surgery_check]"

	for(var/obj/item/embedded_thing as anything in embedded_objects)
		var/harmless = embedded_thing.isEmbedHarmless()
		var/stuck_wordage = harmless ? "stuck to" : "embedded in"
		var/embed_class = harmless ? "notice italics" : "boldwarning"
		check_list += "\t<a class='[embed_class]' href='byond://?src=[REF(examiner)];embedded_object=[REF(embedded_thing)];embedded_limb=[REF(src)]'>There is [icon2html(embedded_thing, examiner)] \a [embedded_thing] [stuck_wordage] your [plaintext_zone]!</a>"

	/*
	if(current_gauze)
		check_list += span_notice("\tThere is some [current_gauze.name] wrapped around it.")
	else if(can_bleed())
		switch(get_modified_bleed_rate())
			if(0.2 to 1)
				check_list += span_warning("\tIt's lightly bleeding.")
			if(1 to 2)
				check_list += span_warning("\tIt's bleeding.")
			if(3 to 4)
				check_list += span_warning("\tIt's bleeding heavily!")
			if(4 to INFINITY)
				check_list += span_warning("\tIt's bleeding profusely!")
	*/

	return jointext(check_list, "<br>")

/// Returns all surgical states, filtering out stuff which should not be reported
/obj/item/bodypart/proc/get_reported_surgery_state()
	var/reported_state = surgery_state
	if(!LIMB_HAS_SKIN(src))
		reported_state &= ~SKINLESS_SURGERY_STATES
	if(!LIMB_HAS_BONES(src))
		reported_state &= ~BONELESS_SURGERY_STATES
	if(!LIMB_HAS_VESSELS(src))
		reported_state &= ~VESSELLESS_SURGERY_STATES

	/*
	// hide surgical states applied by wounds if the limb isn't being operated on, to keep it simple
	if(!HAS_TRAIT(src, TRAIT_READY_TO_OPERATE))
		for(var/datum/wound/wound as anything in wounds)
			reported_state &= ~wound.surgery_states
	*/

	return reported_state

/// Returns surgery self-check information for this bodypart
/obj/item/bodypart/proc/get_surgery_self_check()
	var/list/surgery_message = list()
	var/reported_state = get_reported_surgery_state()

	if(HAS_SURGERY_STATE(reported_state, SURGERY_SKIN_CUT))
		surgery_message += "skin has been incised"
	if(HAS_SURGERY_STATE(reported_state, SURGERY_SKIN_OPEN))
		surgery_message += "skin is opened"

	// Only visible with the skin open, checked against the real state rather than reported_state
	if(LIMB_HAS_ANY_SURGERY_STATE(src, ALL_SURGERY_SKIN_STATES))
		if(HAS_SURGERY_STATE(reported_state, SURGERY_VESSELS_UNCLAMPED))
			surgery_message += "blood vessels are unclamped and bleeding"
		if(HAS_SURGERY_STATE(reported_state, SURGERY_VESSELS_CLAMPED))
			surgery_message += "blood vessels are clamped shut"
		if(HAS_SURGERY_STATE(reported_state, SURGERY_ORGANS_CUT))
			surgery_message += "organs have been incised"
		if(HAS_SURGERY_STATE(reported_state, SURGERY_BONE_SAWED))
			surgery_message += "bones have been sawed apart"
		if(HAS_SURGERY_STATE(reported_state, SURGERY_BONE_DRILLED))
			surgery_message += "bones have been drilled through"

	if(HAS_SURGERY_STATE(reported_state, SURGERY_PROSTHETIC_UNSECURED))
		surgery_message += "prosthetic item is unsecured"
	if(HAS_SURGERY_STATE(reported_state, SURGERY_PLASTIC_APPLIED))
		surgery_message += "got a layer of plastic applied to it"
	if(HAS_SURGERY_STATE(reported_state, SURGERY_CAVITY_WIDENED))
		surgery_message += "chest cavity is wide open"

	if(length(surgery_message))
		return span_warning("Its [english_list(surgery_message)]! With no doctor around, you could cauterize it yourself to close it.")
	return ""

/// Returns surgery examine information for this bodypart
/obj/item/bodypart/proc/get_surgery_examine()
	var/lowercase_zone = owner ? "[owner.p_their()] [plaintext_zone]" : "[src]"
	var/capital_zone = owner ? "[owner.p_Their()] [plaintext_zone]" : capitalize("[src]")
	var/single_message = ""
	var/list/sub_messages = list()
	var/reported_state = get_reported_surgery_state()

	if(HAS_SURGERY_STATE(reported_state, SURGERY_SKIN_CUT))
		sub_messages += "skin has been incised"
		single_message = "The skin on [lowercase_zone] has been incised."
	if(HAS_SURGERY_STATE(reported_state, SURGERY_SKIN_OPEN))
		sub_messages += "skin is opened"
		single_message = "The skin on [lowercase_zone] is opened."

	// Only visible with the skin open, checked against the real state rather than reported_state
	if(LIMB_HAS_ANY_SURGERY_STATE(src, ALL_SURGERY_SKIN_STATES))
		if(HAS_SURGERY_STATE(reported_state, SURGERY_VESSELS_UNCLAMPED))
			sub_messages += "blood vessels are unclamped"
			single_message = "The blood vessels in [lowercase_zone] are unclamped."
		if(HAS_SURGERY_STATE(reported_state, SURGERY_VESSELS_CLAMPED))
			sub_messages += "blood vessels are clamped shut"
			single_message = "The blood vessels in [lowercase_zone] are clamped shut."
		if(HAS_SURGERY_STATE(reported_state, SURGERY_ORGANS_CUT))
			sub_messages += "the organs within have been incised"
			single_message = "The organs in [lowercase_zone] have been incised."
		if(HAS_SURGERY_STATE(reported_state, SURGERY_BONE_SAWED))
			sub_messages += "the bones within have been sawed apart"
			single_message = "The bones in [lowercase_zone] have been sawed apart."
		if(HAS_SURGERY_STATE(reported_state, SURGERY_BONE_DRILLED))
			sub_messages += "the bones within have been drilled through"
			single_message = "The bones in [lowercase_zone] have been drilled through."

	if(HAS_SURGERY_STATE(reported_state, SURGERY_PROSTHETIC_UNSECURED))
		sub_messages += "prosthetic item is unsecured"
		single_message = "[capital_zone] is unsecured and loose!"
	if(HAS_SURGERY_STATE(reported_state, SURGERY_PLASTIC_APPLIED))
		sub_messages += "got a layer of plastic applied to it"
		single_message = "A layer of plastic has been applied to [lowercase_zone]."
	if(HAS_SURGERY_STATE(reported_state, SURGERY_CAVITY_WIDENED))
		sub_messages += "the chest cavity is wide open"
		single_message = "[owner?.p_Their() || "The"] chest cavity is wide open!"

	if(length(sub_messages) >= 2)
		return span_smalldanger("[capital_zone]'s [english_list(sub_messages)].")
	if(single_message)
		return span_smalldanger(single_message)
	return ""

/obj/item/bodypart/blob_act()
	receive_damage(max_damage)

/obj/item/bodypart/attack(mob/living/carbon/victim, mob/user)
	SHOULD_CALL_PARENT(TRUE)

	if(ishuman(victim))
		var/mob/living/carbon/human/human_victim = victim
		if(HAS_TRAIT(victim, TRAIT_LIMBATTACHMENT))
			if(!human_victim.get_bodypart(body_zone))
				user.temporarilyRemoveItemFromInventory(src, TRUE)
				if(!try_attach_limb(victim))
					to_chat(user, span_warning("[human_victim]'s body rejects [src]!"))
					forceMove(human_victim.loc)
					return
				if(check_for_frankenstein(victim))
					bodypart_flags |= BODYPART_IMPLANTED
				if(human_victim == user)
					human_victim.visible_message(span_warning("[human_victim] jams [src] into [human_victim.p_their()] empty socket!"),\
					span_notice("You force [src] into your empty socket, and it locks into place!"))
				else
					human_victim.visible_message(span_warning("[user] jams [src] into [human_victim]'s empty socket!"),\
					span_notice("[user] forces [src] into your empty socket, and it locks into place!"))
				return
	return ..()

/obj/item/bodypart/throw_impact(atom/hit_atom, datum/thrownthing/throwingdatum)
	SHOULD_CALL_PARENT(TRUE)

	. = ..()
	if(IS_ORGANIC_LIMB(src))
		playsound(get_turf(src), 'sound/misc/splort.ogg', 50, TRUE, -1)
	pixel_x = rand(-3, 3)
	pixel_y = rand(-3, 3)

/obj/item/bodypart/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(user.combat_mode)
		return NONE

	var/operation_zone = user.get_combat_bodyzone(src, precise = TRUE)
	if (deprecise_zone(operation_zone) != body_zone)
		operation_zone = body_zone
	return user.perform_surgery(src, tool, LAZYACCESS(modifiers, RIGHT_CLICK), operation_zone)

/obj/item/bodypart/examine_more(mob/user)
	. = ..()
	var/list/operations = GLOB.operations.get_instances_from(GLOB.operations.unlocked)
	var/operation_zone = user.get_combat_bodyzone(src, precise = TRUE)
	if (deprecise_zone(operation_zone) != body_zone)
		operation_zone = body_zone
	for(var/datum/surgery_operation/operation as anything in operations)
		if ((operation.operation_flags & OPERATION_NO_PATIENT_REQUIRED) && operation.show_as_next_step(src, operation_zone))
			. += span_notice("You could perform [operation] on [src] with \a [operation.get_recommended_tool()]...")

//empties the bodypart from its organs and other things inside it
/obj/item/bodypart/proc/drop_organs(mob/user, violent_removal)
	SHOULD_CALL_PARENT(TRUE)

	var/atom/drop_loc = drop_location()
	var/play_sfx = FALSE

	for(var/obj/item/organ/bodypart_organ in contents)
		if(bodypart_organ.organ_flags & ORGAN_UNREMOVABLE)
			continue

		if(violent_removal)
			bodypart_organ.apply_organ_damage(bodypart_organ.maxHealth * 0.5)

		if(owner)
			bodypart_organ.Remove(bodypart_organ.owner)
		else if(!bodypart_organ.bodypart_remove(src))
			continue

		if(drop_loc) //can be null if being deleted
			bodypart_organ.forceMove(get_turf(drop_loc))
			play_sfx = TRUE

	if(drop_loc) //can be null during deletion
		for(var/atom/movable/movable as anything in src)
			movable.forceMove(drop_loc)
			play_sfx = TRUE

	if(play_sfx && IS_ORGANIC_LIMB(src))
		playsound(drop_loc, 'sound/misc/splort.ogg', 50, 1, -1)

	update_icon_dropped()



//Applies brute and burn damage to the organ. Returns 1 if the damage-icon states changed at all.
//Damage will not exceed max_damage using this proc
//Cannot apply negative damage
/obj/item/bodypart/proc/receive_damage(brute = 0, burn = 0, stamina = 0, blocked = 0, updating_health = TRUE, forced = FALSE, required_bodytype = null, sharpness = NONE, attack_direction = null, damage_source)
	SHOULD_CALL_PARENT(TRUE)

	var/hit_percent = forced ? 1 : (100-blocked)/100
	if(stamina)
		stack_trace("Bodypart took stamina damage!")
	if((!brute && !burn) || hit_percent <= 0)
		return FALSE
	if (!forced)
		if(!isnull(owner))
			if(HAS_TRAIT(owner, TRAIT_GODMODE))
				return FALSE
			if (SEND_SIGNAL(owner, COMSIG_CARBON_LIMB_DAMAGED, src, brute, burn) & COMPONENT_PREVENT_LIMB_DAMAGE)
				return FALSE
		if(required_bodytype && !(bodytype & required_bodytype))
			return FALSE

	var/dmg_multi = CONFIG_GET(number/damage_multiplier) * hit_percent
	brute = round(max(brute * dmg_multi * brute_modifier, 0), DAMAGE_PRECISION)
	burn = round(max(burn * dmg_multi * burn_modifier, 0), DAMAGE_PRECISION)

	if(!brute && !burn)
		return FALSE

	if(bodytype & (BODYTYPE_ALIEN|BODYTYPE_LARVA_PLACEHOLDER)) //aliens take double burn //nothing can burn with so much snowflake code around
		burn *= 2

	var/can_inflict = (max_damage * 2) - get_damage()
	if(can_inflict <= 0)
		return FALSE
	var/total_damage = brute + burn
	if(total_damage > can_inflict)
		brute = round(brute * (can_inflict / total_damage),DAMAGE_PRECISION)
		burn = round(burn * (can_inflict / total_damage),DAMAGE_PRECISION)

	if(brute)
		set_brute_dam(brute_dam + brute)
	if(burn)
		set_burn_dam(burn_dam + burn)

	if(owner)
		if(can_be_disabled)
			update_disabled()
		if(updating_health)
			owner.updatehealth()
	return update_bodypart_damage_state()

//Heals brute and burn damage for the organ. Returns 1 if the damage-icon states changed at all.
//Damage cannot go below zero.
//Cannot remove negative damage (i.e. apply damage)
/obj/item/bodypart/proc/heal_damage(brute, burn, updating_health = TRUE, forced = FALSE, required_bodytype)
	SHOULD_CALL_PARENT(TRUE)

	if(!forced && required_bodytype && !(bodytype & required_bodytype)) //So we can only heal certain kinds of limbs, ie robotic vs organic.
		return

	if(brute)
		set_brute_dam(round(max(brute_dam - brute, 0), DAMAGE_PRECISION))
	if(burn)
		set_burn_dam(round(max(burn_dam - burn, 0), DAMAGE_PRECISION))

	if(owner)
		if(can_be_disabled)
			update_disabled()
		if(updating_health)
			owner.updatehealth()
		if(HAS_TRAIT(owner, TRAIT_REVIVESBYHEALING))
			if(owner.health > 0 && owner.stat == DEAD)
				owner.revive()
				owner.cure_husk(0) // If it has REVIVESBYHEALING, it probably can't be cloned. No husk cure.
	return update_bodypart_damage_state()

///Proc to hook behavior associated to the change of the brute_dam variable's value.
/obj/item/bodypart/proc/set_brute_dam(new_value)
	PROTECTED_PROC(TRUE)

	if(brute_dam == new_value)
		return
	. = brute_dam
	brute_dam = new_value


///Proc to hook behavior associated to the change of the burn_dam variable's value.
/obj/item/bodypart/proc/set_burn_dam(new_value)
	PROTECTED_PROC(TRUE)

	if(burn_dam == new_value)
		return
	. = burn_dam
	burn_dam = new_value

//Returns total damage.
/obj/item/bodypart/proc/get_damage()
	return brute_dam + burn_dam

//Checks disabled status thresholds
/obj/item/bodypart/proc/update_disabled(update_limbs = TRUE)
	SHOULD_CALL_PARENT(TRUE)

	if(!owner)
		return

	if(!can_be_disabled)
		set_disabled(FALSE, update_limbs)
		CRASH("update_disabled called with can_be_disabled false")

	if(HAS_TRAIT(src, TRAIT_PARALYSIS))
		set_disabled(TRUE, update_limbs)
		return

	var/total_damage = max(brute_dam + burn_dam)
	var/disable_threshold = 1

	if(HAS_TRAIT(owner, TRAIT_EASYLIMBDISABLE))
		disable_threshold = 0.6 //Easy limb disable disables the limb at 40% health instead of 0%

	if(total_damage >= max_damage * disable_threshold)
		if(!last_maxed)
			if(owner.stat < UNCONSCIOUS)
				INVOKE_ASYNC(owner, TYPE_PROC_REF(/mob, emote), "scream")
			last_maxed = TRUE
		set_disabled(TRUE, update_limbs)
		return

	if(bodypart_disabled && total_damage <= max_damage * 0.5)
		last_maxed = FALSE
		set_disabled(FALSE, update_limbs)

///Proc to change the value of the `disabled` variable and react to the event of its change.
/obj/item/bodypart/proc/set_disabled(new_disabled, update_limbs = TRUE)
	SHOULD_CALL_PARENT(TRUE)
	PROTECTED_PROC(TRUE)

	if(bodypart_disabled == new_disabled)
		return
	. = bodypart_disabled
	bodypart_disabled = new_disabled

	if(!owner)
		return
	owner.update_health_hud() //update the healthdoll
	owner.update_body()

/// Proc to change the value of the `owner` variable and react to the event of its change.
/obj/item/bodypart/proc/update_owner(new_owner)
	SHOULD_NOT_OVERRIDE(TRUE)

	if(owner == new_owner)
		return FALSE //`null` is a valid option, so we need to use a num var to make it clear no change was made.

	SEND_SIGNAL(src, COMSIG_BODYPART_CHANGED_OWNER, new_owner, owner)

	if(owner)
		. = owner //return value is old owner
		clear_ownership(owner)
	if(new_owner)
		apply_ownership(new_owner)

	return .

/// Run all necessary procs to remove a limbs ownership and remove the appropriate signals and traits
/obj/item/bodypart/proc/clear_ownership(mob/living/carbon/old_owner)
	SHOULD_CALL_PARENT(TRUE)

	owner = null

	if(movespeed_contribution)
		old_owner.update_bodypart_movespeed_contribution()
	if(LAZYLEN(bodypart_traits))
		old_owner.remove_traits(bodypart_traits, bodypart_trait_source)

	UnregisterSignal(old_owner, list(
		SIGNAL_REMOVETRAIT(TRAIT_NOLIMBDISABLE),
	SIGNAL_ADDTRAIT(TRAIT_NOLIMBDISABLE),
	//	SIGNAL_REMOVETRAIT(TRAIT_NOBLOOD),
	//	SIGNAL_ADDTRAIT(TRAIT_NOBLOOD),
		))

	UnregisterSignal(old_owner, COMSIG_ATOM_RESTYLE)


/// Apply ownership of a limb to someone, giving the appropriate traits, updates and signals
/obj/item/bodypart/proc/apply_ownership(mob/living/carbon/new_owner)
	SHOULD_CALL_PARENT(TRUE)

	owner = new_owner
	if(IS_ORGANIC_LIMB(src))
		blood_dna_info = owner.get_blood_dna_list()

	if(movespeed_contribution)
		owner.update_bodypart_movespeed_contribution()
	if(LAZYLEN(bodypart_traits))
		owner.add_traits(bodypart_traits, bodypart_trait_source)

	if(initial(can_be_disabled))
		if(HAS_TRAIT(owner, TRAIT_NOLIMBDISABLE))
			set_can_be_disabled(FALSE)

		// Listen to disable traits being added
		RegisterSignal(owner, SIGNAL_REMOVETRAIT(TRAIT_NOLIMBDISABLE), PROC_REF(on_owner_nolimbdisable_trait_loss))
		RegisterSignal(owner, SIGNAL_ADDTRAIT(TRAIT_NOLIMBDISABLE), PROC_REF(on_owner_nolimbdisable_trait_gain))

		// Listen to no blood traits being added
		//RegisterSignal(owner, SIGNAL_REMOVETRAIT(TRAIT_NOBLOOD), PROC_REF(on_owner_nobleed_loss))
		//RegisterSignal(owner, SIGNAL_ADDTRAIT(TRAIT_NOBLOOD), PROC_REF(on_owner_nobleed_gain))

	if(can_be_disabled)
		update_disabled(FALSE)

	RegisterSignal(owner, COMSIG_ATOM_RESTYLE, PROC_REF(on_attempt_feature_restyle_mob))

	forceMove(owner)
	RegisterSignal(src, COMSIG_MOVABLE_MOVED, PROC_REF(on_forced_removal)) //this must be set after we moved, or we insta gib

/// Called on addition of a bodypart
/obj/item/bodypart/proc/on_adding(mob/living/carbon/new_owner)
	SHOULD_CALL_PARENT(TRUE)

	item_flags |= ABSTRACT
	ADD_TRAIT(src, TRAIT_NODROP, ORGAN_INSIDE_BODY_TRAIT)

/// Called on removal of a bodypart.
/obj/item/bodypart/proc/on_removal(mob/living/carbon/old_owner)
	SHOULD_CALL_PARENT(TRUE)

	UnregisterSignal(src, COMSIG_MOVABLE_MOVED)

	blood_dna_info = old_owner.get_blood_dna_list()

	item_flags &= ~ABSTRACT
	REMOVE_TRAIT(src, TRAIT_NODROP, ORGAN_INSIDE_BODY_TRAIT)

	if(!LAZYLEN(bodypart_traits))
		return

	owner.remove_traits(bodypart_traits, bodypart_trait_source)

///Proc to change the value of the `can_be_disabled` variable and react to the event of its change.
/obj/item/bodypart/proc/set_can_be_disabled(new_can_be_disabled)
	PROTECTED_PROC(TRUE)
	SHOULD_CALL_PARENT(TRUE)

	if(can_be_disabled == new_can_be_disabled)
		return
	. = can_be_disabled
	can_be_disabled = new_can_be_disabled
	if(can_be_disabled)
		if(owner)
			if(HAS_TRAIT(owner, TRAIT_NOLIMBDISABLE))
				CRASH("set_can_be_disabled to TRUE with for limb whose owner has TRAIT_NOLIMBDISABLE")
			RegisterSignal(owner, SIGNAL_ADDTRAIT(TRAIT_PARALYSIS), PROC_REF(on_paralysis_trait_gain))
			RegisterSignal(owner, SIGNAL_REMOVETRAIT(TRAIT_PARALYSIS), PROC_REF(on_paralysis_trait_loss))
		update_disabled()
	else if(.)
		if(owner)
			UnregisterSignal(owner, list(
				SIGNAL_ADDTRAIT(TRAIT_PARALYSIS),
				SIGNAL_REMOVETRAIT(TRAIT_PARALYSIS),
				))
		set_disabled(FALSE)

///Called when TRAIT_PARALYSIS is added to the limb.
/obj/item/bodypart/proc/on_paralysis_trait_gain(obj/item/bodypart/source)
	PROTECTED_PROC(TRUE)
	SIGNAL_HANDLER

	if(can_be_disabled)
		set_disabled(TRUE)

///Called when TRAIT_PARALYSIS is removed from the limb.
/obj/item/bodypart/proc/on_paralysis_trait_loss(obj/item/bodypart/source)
	PROTECTED_PROC(TRUE)
	SIGNAL_HANDLER

	if(can_be_disabled)
		update_disabled()

///Called when TRAIT_NOLIMBDISABLE is added to the owner.
/obj/item/bodypart/proc/on_owner_nolimbdisable_trait_gain(mob/living/carbon/source)
	PROTECTED_PROC(TRUE)
	SIGNAL_HANDLER

	set_can_be_disabled(FALSE)

///Called when TRAIT_NOLIMBDISABLE is removed from the owner.
/obj/item/bodypart/proc/on_owner_nolimbdisable_trait_loss(mob/living/carbon/source)
	PROTECTED_PROC(TRUE)
	SIGNAL_HANDLER

	set_can_be_disabled(initial(can_be_disabled))

//Updates an organ's brute/burn states for use by update_damage_overlays()
//Returns 1 if we need to update overlays. 0 otherwise.
/obj/item/bodypart/proc/update_bodypart_damage_state()
	SHOULD_CALL_PARENT(TRUE)

	var/tbrute = round((min(brute_dam, max_damage) / max_damage) * 3, 1)
	var/tburn = round((min(burn_dam, max_damage) / max_damage) * 3, 1)
	if((tbrute != brutestate) || (tburn != burnstate))
		brutestate = tbrute
		burnstate = tburn
		return TRUE
	return FALSE

//we inform the bodypart of the changes that happened to the owner, or give it the informations from a source mob.
//set is_creating to true if you want to change the appearance of the limb outside of mutation changes or forced changes.
/obj/item/bodypart/proc/update_limb(dropping_limb = FALSE, is_creating = FALSE)
	SHOULD_CALL_PARENT(TRUE)

	SEND_SIGNAL(src, COMSIG_BODYPART_UPDATED, dropping_limb, is_creating)

	if(IS_ORGANIC_LIMB(src))
		if(!(bodypart_flags & BODYPART_UNHUSKABLE) && owner && HAS_TRAIT(owner, TRAIT_HUSK))
			dmg_overlay_type = "" //no damage overlay shown when husked
			is_husked = TRUE
		else
			dmg_overlay_type = initial(dmg_overlay_type)
			is_husked = FALSE

	if(variable_color)
		draw_color = variable_color
	else if(should_draw_greyscale)
		draw_color = species_color || (skin_tone ? skintone2hex(skin_tone) : null)
	else
		draw_color = null

	if(!is_creating || !ishuman(owner))
		return FALSE

	// There should technically to be an ishuman(owner) check here, but it is absent because no basetype carbons use bodyparts
	// No, xenos don't actually use bodyparts. Don't ask.
	var/mob/living/carbon/human/human_owner = owner

	if(!ismonkey(human_owner)) //temporary. Fuck monkeys
		limb_gender = (human_owner.physique == MALE) ? "m" : "f"
	if(HAS_TRAIT(human_owner, TRAIT_USES_SKINTONES))
		skin_tone = human_owner.skin_tone
	else if(HAS_TRAIT(human_owner, TRAIT_MUTANT_COLORS))
		skin_tone = ""
		var/datum/species/owner_species = human_owner.dna.species
		if(owner_species.fixed_mut_color)
			species_color = owner_species.fixed_mut_color
		else
			species_color = human_owner.dna.features[FEATURE_MUTANT_COLOR]
	else
		skin_tone = ""
		species_color = ""

	draw_color = variable_color
	if(should_draw_greyscale) //Should the limb be colored?
		draw_color ||= species_color || (skin_tone ? skintone2hex(skin_tone) : null)

	// Recolors mutant overlays to match new mutant colors
	for(var/datum/bodypart_overlay/mutant/overlay in bodypart_overlays)
		overlay.inherit_color(src, force = TRUE)
	// Ensures marking overlays are updated accordingly as well
	for(var/datum/bodypart_overlay/simple/body_marking/marking in bodypart_overlays)
		marking.set_appearance(human_owner.dna.features[marking.dna_feature_key], species_color)

	return TRUE

//to update the bodypart's icon when not attached to a mob
/obj/item/bodypart/proc/update_icon_dropped()
	SHOULD_CALL_PARENT(TRUE)

	cut_overlays()
	var/list/standing = get_limb_icon(dropped = TRUE)
	if(!length(standing))
		icon_state = initial(icon_state)//no overlays found, we default back to initial icon.
		return

	for(var/image/img as anything in standing)
		img.pixel_x += px_x
		img.pixel_y += px_y
	add_overlay(standing)

/obj/item/bodypart/proc/get_limb_icon(dropped)
	SHOULD_CALL_PARENT(TRUE)
	RETURN_TYPE(/list)

	icon_state = "" //to erase the default sprite, we're building the visual aspects of the bodypart through overlays alone.

	. = list()
	// Stumps are FAKE limbs that hold the spot for REAL limbs. thusly no sprite of their own, so early return!
	if(IS_STUMP(src))
		return .

	var/image_dir = dropped ? SOUTH : null
	var/image/limb = image(layer = CALCULATE_MOB_OVERLAY_LAYER(BODYPARTS_LAYER), dir = image_dir)
	var/image/aux = null

	// This is the MEAT of limb icon code
	limb.icon = icon_greyscale
	if(!should_draw_greyscale || !icon_greyscale)
		limb.icon = icon_static

	if(is_dimorphic) //Does this type of limb have sexual dimorphism?
		limb.icon_state = "[limb_id]_[body_zone]_[limb_gender]"
	else
		limb.icon_state = "[limb_id]_[body_zone]"

	icon_exists_or_scream(limb.icon, limb.icon_state) //Prints a stack trace on the first failure of a given iconstate.

	.[limb] = LIMB_OVERLAY_TEXTURED|LIMB_OVERLAY_CORE

	if(aux_zone) //Hand shit
		aux = image(limb.icon, "[limb_id]_[aux_zone]", CALCULATE_MOB_OVERLAY_LAYER(aux_layer), dir = image_dir)
		.[aux] = LIMB_OVERLAY_TEXTURED|LIMB_OVERLAY_CORE

	if(dropped && dmg_overlay_type)
		if(brutestate)
			var/image/brute_overlay = image('icons/mob/dam_mob.dmi', "[dmg_overlay_type]_[body_zone]_[brutestate]0", CALCULATE_MOB_OVERLAY_LAYER(DAMAGE_LAYER), dir = SOUTH)
			brute_overlay.color = get_brute_overlay_color()
			.[brute_overlay] = NONE
		if(burnstate)
			var/image/burn_overlay = image('icons/mob/dam_mob.dmi', "[dmg_overlay_type]_[body_zone]_0[burnstate]", CALCULATE_MOB_OVERLAY_LAYER(DAMAGE_LAYER), dir = SOUTH)
			.[burn_overlay] = NONE

	//EMISSIVE CODE START
	if(blocks_emissive != EMISSIVE_BLOCK_NONE)
		var/mutable_appearance/limb_em_block = emissive_blocker(limb.icon, limb.icon_state, layer = limb.layer, alpha = limb.alpha)
		if (dropped)
			limb_em_block = image(limb_em_block, dir = SOUTH)
		.[limb_em_block] = LIMB_OVERLAY_META

		if(aux_zone)
			var/mutable_appearance/aux_em_block = emissive_blocker(aux.icon, aux.icon_state, layer = aux.layer, alpha = aux.alpha)
			if (dropped)
				aux_em_block = image(aux_em_block, dir = SOUTH)
			.[aux_em_block] = LIMB_OVERLAY_META

	if(!is_husked && is_emissive)
		var/mutable_appearance/limb_em = emissive_appearance(limb.icon, "[limb.icon_state]_e", layer = limb.layer, alpha = limb.alpha)
		if (dropped)
			limb_em = image(limb_em, dir = SOUTH)
		.[limb_em] = LIMB_OVERLAY_META

		if(aux_zone)
			var/mutable_appearance/aux_em = emissive_appearance(aux.icon, "[aux.icon_state]_e", layer = aux.layer, alpha = aux.alpha)
			if (dropped)
				aux_em = image(aux_em, dir = SOUTH)
			.[aux_em] = LIMB_OVERLAY_META

	//EMISSIVE CODE END

	if(is_husked)
		for(var/image/husk_image as anything in huskify_image(limb))
			.[husk_image] = LIMB_OVERLAY_TEXTURED|LIMB_OVERLAY_CORE
		if(aux)
			for(var/image/husk_image as anything in huskify_image(aux))
				.[husk_image] = LIMB_OVERLAY_TEXTURED|LIMB_OVERLAY_CORE
		draw_color = husk_color
	else
		draw_color = variable_color
		if(should_draw_greyscale) //Should the limb be colored outside of a forced color?
			draw_color ||= (species_color) || (skin_tone && skintone2hex(skin_tone))

	if(draw_color)
		limb.color = draw_color
		if(aux)
			aux.color = draw_color

	// No need to handle leg layering if dropped, we only face south anyways
	if(!dropped)
		// Legs are a bit goofy in regards to layering, and we will need two images instead of one to fix that
		for(var/generated_overlay, generated_overlay_flags in .)
			var/list/maked_generated_overlays = handle_masking(generated_overlay)
			if(!length(maked_generated_overlays))
				continue
			// Remove the old, unmasked image
			. -= generated_overlay
			// Add in the new, masked images (with the same flags)
			for(var/masked_image in maked_generated_overlays)
				.[masked_image] = generated_overlay_flags

	//Draw external organs like horns and frills
	for(var/datum/bodypart_overlay/overlay as anything in bodypart_overlays)
		if(!overlay.can_draw_on_bodypart(src, owner))
			continue

		for (var/actual_overlay, actual_overlay_flags in overlay.get_all_overlays(src))
			if(dropped || isnull(owner))
				.[image(actual_overlay, dir = SOUTH)] = actual_overlay_flags
				continue

			//owner.apply_height(actual_overlay, overlay.offset_location)
			.[actual_overlay] = actual_overlay_flags

	// Then texture everything at once, including bodypart overlays
	for(var/datum/bodypart_texture/texture as anything in bodypart_textures)
		if(!texture.can_texture_bodypart(src))
			continue
		for(var/generated_overlay, generated_overlay_flags in .)
			if(!(generated_overlay_flags & LIMB_OVERLAY_TEXTURED))
				continue

			texture.modify_bodypart_appearance(generated_overlay, generated_overlay_flags)

	//SEND_SIGNAL(src, COMSIG_BODYPART_GET_LIMB_ICON, ., dropped)
	return assoc_to_keys(.)

/**
 * Takes in an image and greyscales it to later be recolored to look like a husk
 *
 * Then returns a separate image/MA that is the blood overlay for the husk
 *
 * Pass husk_zone when husking an aux image, as hands have their own husk state.
 */
/obj/item/bodypart/proc/huskify_image(image/thing_to_husk, husk_zone = body_zone)
	// Cache toning
	var/icon/source_icon = thing_to_husk.icon
	var/icon_key = isfile(source_icon) ? "[source_icon]" : null
	var/icon/husk_icon
	if(icon_key)
		husk_icon = husk_icon_cache[icon_key]
	if(isnull(husk_icon))
		husk_icon = new(source_icon)
		husk_icon.ColorTone(HUSK_COLOR_TONE)
		if(icon_key)
			husk_icon_cache[icon_key] = husk_icon
	thing_to_husk.icon = husk_icon

	var/husk_state = "[husk_type]_husk_[husk_zone]"
	icon_exists_or_scream(icon_husk, husk_state) //Prints a stack trace on the first failure of a given iconstate.

	var/mutable_appearance/husk_blood = mutable_appearance(icon_husk, husk_state, layer = thing_to_husk.layer, appearance_flags = RESET_COLOR)
	. = list(husk_blood)

	// BLEND_INSET_OVERLAY on KEEP_TOGETHER atoms masks itself with the atom, so we cannot add this as an overlay to our limb to have it automatically mask
	husk_blood.blend_mode = BLEND_INSET_OVERLAY
	husk_blood.dir = thing_to_husk.dir
	husk_blood.color = get_husk_blood_color()

	return .

/// TODO: fix robotic/monkey brute overlays
/obj/item/bodypart/proc/get_brute_overlay_color()
	if(dmg_overlay_type != "human")
		return
	if(owner)
		return owner.get_bloodtype()?.get_damage_color(owner)
	if(blood_dna_info)
		return get_color_from_blood_list(blood_dna_info)

/// Owner's blood color while attached, otherwise whatever blood is on the limb. Part of the husk cache key.
/obj/item/bodypart/proc/get_husk_blood_color()
	return owner?.get_bloodtype()?.get_damage_color(owner) || get_blood_dna_color()

/**
 * Adds a bodypart overlay to the limb
 *
 * * overlay: The overlay to add. Either an instance of a bodypart overlay or a typepath of a bodypart overlay.
 * If you pass a typepath, the proc will avoid creating duplicates.
 * * update: Whether to call update procs after adding the overlay.
 * Set this to FALSE if you are adding multiple overlays at once.
 *
 * Returns the added overlay, or null if a typepath was passed and one already exists.
 */
/obj/item/bodypart/proc/add_bodypart_overlay(datum/bodypart_overlay/overlay, update = TRUE)
	if(ispath(overlay, /datum/bodypart_overlay))
		if(locate(overlay) in bodypart_overlays)
			return null
		overlay = new overlay()

	LAZYADD(bodypart_overlays, overlay)
	overlay.added_to_limb(src)
	if(!update)
		return overlay
	if(isnull(owner))
		update_icon_dropped()
	else if(!(owner.living_flags & STOP_OVERLAY_UPDATE_BODY_PARTS))
		owner.update_body_parts()
	return overlay

/**
 * Removes a bodypart overlay from the limb
 *
 * * overlay: The overlay to remove. Either an instance of a bodypart overlay or a typepath of a bodypart overlay.
 * If you pass a typepath, the first overlay of that typepath found will be removed.
 * * update: Whether to call update procs after removing the overlay.
 * Set this to FALSE if you are removing multiple overlays at once.
 */
/obj/item/bodypart/proc/remove_bodypart_overlay(datum/bodypart_overlay/overlay, update = TRUE)
	if(ispath(overlay, /datum/bodypart_overlay))
		overlay = locate(overlay) in bodypart_overlays
		if(isnull(overlay))
			return

	LAZYREMOVE(bodypart_overlays, overlay)
	overlay.removed_from_limb(src)
	if(!update)
		return
	if(isnull(owner))
		update_icon_dropped()
	else if(!(owner.living_flags & STOP_OVERLAY_UPDATE_BODY_PARTS))
		owner.update_body_parts()

/**
 * Adds a bodypart texture to the limb
 *
 * * texture: The texture to add. Either an instance of a bodypart texture or a typepath of a bodypart texture.
 * If you pass a typepath, the proc will avoid creating duplicates.
 * * update: Whether to call update procs after adding the texture.
 * Set this to FALSE if you are adding multiple textures at once.
 */
/obj/item/bodypart/proc/add_bodypart_texture(datum/bodypart_texture/texture, update = TRUE)
	if(ispath(texture, /datum/bodypart_texture))
		if(locate(texture) in bodypart_textures)
			return
		texture = new texture()

	LAZYADD(bodypart_textures, texture)
	if(!update)
		return
	if(isnull(owner))
		update_icon_dropped()
	else if(!(owner.living_flags & STOP_OVERLAY_UPDATE_BODY_PARTS))
		owner.update_body_parts()

/**
 * Removes a bodypart texture from the limb
 *
 * * texture: The texture to remove. Either an instance of a bodypart texture or a typepath of a bodypart texture.
 * If you pass a typepath, the first texture of that typepath found will be removed.
 * * update: Whether to call update procs after removing the texture.
 * Set this to FALSE if you are removing multiple textures at once.
 */
/obj/item/bodypart/proc/remove_bodypart_texture(datum/bodypart_texture/texture, update = TRUE)
	if(ispath(texture, /datum/bodypart_texture))
		texture = locate(texture) in bodypart_textures
		if(isnull(texture))
			return

	LAZYREMOVE(bodypart_textures, texture)
	if(!update)
		return
	if(isnull(owner))
		update_icon_dropped()
	else if(!(owner.living_flags & STOP_OVERLAY_UPDATE_BODY_PARTS))
		owner.update_body_parts()

/obj/item/bodypart/deconstruct(disassembled = TRUE)
	SHOULD_CALL_PARENT(TRUE)

	drop_organs()
	return ..()

/// INTERNAL PROC, DO NOT USE
/// Properly sets us up to manage an inserted embeded object
/obj/item/bodypart/proc/_embed_object(obj/item/embed)
	if(embed in embedded_objects) // go away
		return
	// We don't need to do anything with projectile embedding, because it will never reach this point
	embedded_objects += embed

/// INTERNAL PROC, DO NOT USE
/// Cleans up any attachment we have to the embedded object, removes it from our list
/obj/item/bodypart/proc/_unembed_object(obj/item/unembed)
	embedded_objects -= unembed

///A multi-purpose setter for all things immediately important to the icon and iconstate of the limb. A null icon keeps the current one.
/obj/item/bodypart/proc/change_appearance(icon, id, greyscale, dimorphic)
	var/icon_holder
	if(greyscale)
		icon_greyscale = icon || icon_greyscale
		icon_holder = icon_greyscale
		should_draw_greyscale = TRUE
	else
		icon_static = icon || icon_static
		icon_holder = icon_static
		should_draw_greyscale = FALSE

	if(id) //limb_id should never be falsey
		limb_id = id

	if(!isnull(dimorphic))
		is_dimorphic = dimorphic

	if(!owner)
		update_icon_dropped()
	else if(!(owner.living_flags & STOP_OVERLAY_UPDATE_BODY_PARTS))
		owner.update_body_parts()

	//This foot gun needs a safety
	if(!icon_exists(icon_holder, "[limb_id]_[body_zone][is_dimorphic ? "_[limb_gender]" : ""]"))
		reset_appearance()
		stack_trace("change_appearance([icon], [id], [greyscale], [dimorphic]) generated null icon")

///Resets the base appearance of a limb to it's default values.
/obj/item/bodypart/proc/reset_appearance()
	icon_static = initial(icon_static)
	icon_greyscale = initial(icon_greyscale)
	limb_id = initial(limb_id)
	is_dimorphic = initial(is_dimorphic)
	should_draw_greyscale = initial(should_draw_greyscale)

	if(!owner)
		update_icon_dropped()
	else if(!(owner.living_flags & STOP_OVERLAY_UPDATE_BODY_PARTS))
		owner.update_body_parts()

/// Add a trait to the bodypart traits list, then applies the trait if necessary
/obj/item/bodypart/proc/add_bodypart_trait(new_trait)
	LAZYOR(bodypart_traits, new_trait)
	if(isnull(owner))
		return
	ADD_TRAIT(owner, new_trait, bodypart_trait_source)

/// Remove a trait from the bodypart traits list, then removes the trait if necessary
/obj/item/bodypart/proc/remove_bodypart_trait(old_trait)
	LAZYREMOVE(bodypart_traits, old_trait)
	if(isnull(owner))
		return
	REMOVE_TRAIT(owner, old_trait, bodypart_trait_source)

/// Add a bodyshape to the bodypart, then synchronize with the owner if necessary
/obj/item/bodypart/proc/add_bodyshape(new_shape)
	if(bodyshape & new_shape)
		return

	bodyshape |= new_shape
	owner?.synchronize_bodyshapes()

/// Remove a bodyshape from the bodypart, then synchronize with the owner if necessary
/obj/item/bodypart/proc/remove_bodyshape(old_shape)
	if(!(bodyshape & old_shape))
		return

	bodyshape &= ~old_shape
	owner?.synchronize_bodyshapes()

/// Add one or multiple surgical states to the bodypart
/obj/item/bodypart/proc/add_surgical_state(new_states)
	if(!new_states)
		CRASH("add_surgical_state called with no new states to add")
	var/old_states = surgery_state
	surgery_state |= new_states
	update_surgical_state(old_states, new_states)

/// Remove one or multiple surgical states from the bodypart
/obj/item/bodypart/proc/remove_surgical_state(removing_states)
	if(!removing_states)
		CRASH("remove_surgical_state called with no states to remove")
	if(!(surgery_state & removing_states))
		return

	// inherent to the biostate, don't remove them
	if(!LIMB_HAS_SKIN(src))
		removing_states &= ~SKINLESS_SURGERY_STATES
	if(!LIMB_HAS_BONES(src))
		removing_states &= ~BONELESS_SURGERY_STATES
	if(!LIMB_HAS_VESSELS(src))
		removing_states &= ~VESSELLESS_SURGERY_STATES
	if(!removing_states)
		return

	var/old_states = surgery_state
	surgery_state &= ~removing_states
	update_surgical_state(old_states, removing_states)

/// Called when surgical state changes so we can react to it
/obj/item/bodypart/proc/update_surgical_state(old_state, changed_states)
	SEND_SIGNAL(src, COMSIG_BODYPART_UPDATING_SURGERY_STATE, old_state, surgery_state, changed_states)
	// Signal handlers may have reverted the change
	if((old_state & changed_states) == (surgery_state & changed_states))
		return

	if(isnull(owner))
		return
	// Bleeding is per mob here: cut vessels add a bleed, clamping or closing removes it
	if(LIMB_HAS_VESSELS(src) && ((old_state ^ surgery_state) & SURGERY_VESSELS_UNCLAMPED))
		if(surgery_state & SURGERY_VESSELS_UNCLAMPED)
			owner.add_bleeding(BLEED_CUT)
		else
			owner.cauterise_wounds(BLEED_CUT)

	SEND_SIGNAL(owner, COMSIG_LIVING_UPDATING_SURGERY_STATE, old_state, surgery_state, changed_states)

/obj/item/bodypart/vv_edit_var(vname, vval)
	if(vname != NAMEOF(src, surgery_state))
		return ..()

	var/old_state = surgery_state
	. = ..()
	update_surgical_state(old_state, surgery_state ^ old_state)

/// Adds biostate to the limb and ensures surgical states are updated accordingly
/obj/item/bodypart/proc/add_biostate(new_biostate)
	if(biological_state & new_biostate)
		return

	var/had_skin = LIMB_HAS_SKIN(src)
	var/had_bones = LIMB_HAS_BONES(src)
	var/had_vessels = LIMB_HAS_VESSELS(src)

	biological_state |= new_biostate

	if(!had_skin && LIMB_HAS_SKIN(src))
		remove_surgical_state(SKINLESS_SURGERY_STATES)
	if(!had_bones && LIMB_HAS_BONES(src))
		remove_surgical_state(BONELESS_SURGERY_STATES)
	if(!had_vessels && LIMB_HAS_VESSELS(src))
		remove_surgical_state(VESSELLESS_SURGERY_STATES)

/obj/item/bodypart/proc/get_offset(direction)
	return null

/obj/item/bodypart/arm/right/get_offset(direction)
	switch(direction)
		if(NORTH)
			return list(6,-3)
		if(SOUTH)
			return list(-6,-3)
		if(EAST)
			return list(0,-3)
		if(WEST)
			return list(0,-3)

/obj/item/bodypart/arm/left/get_offset(direction)
	switch(direction)
		if(NORTH)
			return list(-6,-3)
		if(SOUTH)
			return list(6,-3)
		if(EAST)
			return list(0,-3)
		if(WEST)
			return list(0,-3)

/obj/item/bodypart/emp_act(severity)
	. = ..()
	if((. & EMP_PROTECT_SELF) || !owner || !(bodytype & BODYTYPE_ROBOTIC) || (bodypart_flags & BODYPART_EMP_HARDENED))
		return FALSE

	if(body_zone != BODY_ZONE_CHEST)
		owner.visible_message(span_danger("[owner]'s [name] falls limp!"))

	var/time_needed = 10 SECONDS
	var/brute_damage = 1.5
	var/burn_damage = 2.5

	if(severity == EMP_HEAVY)
		time_needed *= 2
		brute_damage *= 2
		burn_damage *= 2

	receive_damage(brute = brute_damage, burn = burn_damage)
	do_sparks(1, FALSE, owner)
	ADD_TRAIT(src, TRAIT_PARALYSIS, EMP_TRAIT)
	addtimer(TRAIT_CALLBACK_REMOVE(src, TRAIT_PARALYSIS, EMP_TRAIT), time_needed, TIMER_UNIQUE|TIMER_OVERRIDE|TIMER_NO_HASH_WAIT)
	return TRUE

/obj/item/bodypart/leg/emp_act(severity)
	. = ..()
	if(!.)
		return
	owner.Knockdown(severity == EMP_HEAVY ? 20 SECONDS : 10 SECONDS)

/obj/item/bodypart/chest/robot/emp_act(severity)
	. = ..()
	if(!.)
		return
	to_chat(owner, span_danger("Your [name]'s logic boards temporarily become unresponsive!"))
	if(severity == EMP_HEAVY)
		owner.Stun(6 SECONDS)
		owner.Shake(pixelshiftx = 5, pixelshifty = 2, duration = 4 SECONDS)
		return

	owner.Stun(3 SECONDS)
	owner.Shake(pixelshiftx = 3, pixelshifty = 0, duration = 2.5 SECONDS)
