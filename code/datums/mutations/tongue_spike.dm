/datum/mutation/tongue_spike
	name = "Tongue Spike"
	desc = "Allows a creature to voluntary shoot their tongue out as a deadly weapon."
	quality = POSITIVE
	instability = 15
	power_path = /datum/action/spell/tongue_spike

	energy_coeff = 1
	synchronizer_coeff = 1

/datum/action/spell/tongue_spike
	name = "Launch spike"
	desc = "Shoot your tongue out in the direction you're facing, embedding it and dealing damage until they remove it."
	button_icon = 'icons/hud/unused/actions_genetic.dmi'
	button_icon_state = "spike"
	mindbound = FALSE
	cooldown_time = 10 SECONDS
	spell_requirements = SPELL_REQUIRES_HUMAN

	/// The type-path to what projectile we spawn to throw at someone.
	var/spike_path = /obj/item/hardened_spike

/datum/action/spell/tongue_spike/is_valid_spell(mob/user, atom/target)
	return iscarbon(user)

/datum/action/spell/tongue_spike/on_cast(mob/living/carbon/user, atom/target)
	. = ..()
	if(HAS_TRAIT(user, TRAIT_NODISMEMBER))
		to_chat(user, ("<span class='notice'>You concentrate really hard, but nothing happens.</span>"))
		return

	var/obj/item/organ/tongue/to_fire = locate() in user.internal_organs
	if(!to_fire)
		to_chat(user, ("<span class='notice'>You don't have a tongue to shoot!</span>"))
		return

	to_fire.Remove(user, special = TRUE)
	var/obj/item/hardened_spike/spike = new spike_path(get_turf(user), user)
	to_fire.forceMove(spike)
	spike.throw_at(get_edge_target_turf(user, user.dir), 14, 4, user)

/obj/item/hardened_spike
	name = "biomass spike"
	desc = "Hardened biomass, shaped into a spike. Very pointy!"
	icon_state = "tonguespike"
	force = 2
	throwforce = 25
	throw_speed = 4
	embed_type = /datum/embedding/tongue_spike
	w_class = WEIGHT_CLASS_SMALL
	sharpness = SHARP
	custom_materials = list(/datum/material/biomass = 500)
	/// What mob "fired" our tongue
	var/datum/weakref/fired_by_ref
	/// if we missed our target
	var/missed = TRUE

/obj/item/hardened_spike/Initialize(mapload, mob/living/carbon/source)
	. = ..()
	src.fired_by_ref = WEAKREF(source)
	addtimer(CALLBACK(src, PROC_REF(check_morph)), 5 SECONDS)

/obj/item/hardened_spike/proc/check_morph()
	// Failed to embed, morph back
	if (!embed_data?.owner)
		morph_back()

/obj/item/hardened_spike/proc/morph_back()
	visible_message(span_warning("[src] cracks and twists, changing shape!"))
	for(var/obj/tongue as anything in contents)
		tongue.forceMove(get_turf(src))
	qdel(src)

/datum/embedding/tongue_spike
	impact_pain_mult = 0
	pain_mult = 15
	embed_chance = 100
	fall_chance = 0
	ignore_throwspeed_threshold = TRUE

/datum/embedding/tongue_spike/stop_embedding()
	if (..())
		return TRUE
	var/obj/item/hardened_spike/tongue_spike = parent
	if (!QDELETED(tongue_spike)) // This can cause a qdel loop
		tongue_spike.morph_back()
	// Morphing back deletes the spike, and us along with it
	return TRUE

/datum/mutation/tongue_spike/chem
	name = "Chem Spike"
	desc = "Allows a creature to voluntary shoot their tongue out as biomass, allowing a long range transfer of chemicals."
	quality = POSITIVE
	instability = 15
	locked = TRUE
	power_path = /datum/action/spell/tongue_spike/chem
	energy_coeff = 1
	synchronizer_coeff = 1

/datum/action/spell/tongue_spike/chem
	name = "Launch chem spike"
	desc = "Shoot your tongue out in the direction you're facing, \
		embedding it for a very small amount of damage. \
		While the other person has the spike embedded, \
		you can transfer your chemicals to them."
	button_icon_state = "spikechem"

	spike_path = /obj/item/hardened_spike/chem

/obj/item/hardened_spike/chem
	name = "chem spike"
	desc = "Hardened biomass, shaped into... something."
	icon_state = "tonguespikechem"
	throwforce = 2
	embed_type = /datum/embedding/tongue_spike/chem

/datum/embedding/tongue_spike/chem
	pain_mult = 0
	pain_chance = 0

/datum/embedding/tongue_spike/chem/on_successful_embed(mob/living/carbon/victim, obj/item/bodypart/target_limb)
	var/obj/item/hardened_spike/chem/tongue_spike = parent
	var/mob/living/carbon/fired_by = tongue_spike.fired_by_ref?.resolve()
	if(!istype(fired_by))
		return

	var/datum/action/send_chems/chem_action = new(tongue_spike)
	chem_action.transfered_ref = WEAKREF(victim)
	chem_action.Grant(fired_by)

	to_chat(fired_by, span_notice("Link established! Use the \"Transfer Chemicals\" ability \
		to send your chemicals to the linked target!"))

/datum/embedding/tongue_spike/chem/stop_embedding()
	var/obj/item/hardened_spike/chem/tongue_spike = parent
	var/mob/living/carbon/fired_by = tongue_spike.fired_by_ref?.resolve()
	if(istype(fired_by))
		to_chat(fired_by, span_warning("Link lost!"))
		var/datum/action/send_chems/chem_action = locate() in fired_by.actions
		qdel(chem_action)
	return ..()

/datum/action/send_chems
	name = "Transfer Chemicals"
	desc = "Send all of your reagents into whomever the chem spike is embedded in. One use."
	background_icon_state = "bg_spell"
	button_icon = 'icons/hud/unused/actions_genetic.dmi'
	button_icon_state = "spikechemswap"
	check_flags = AB_CHECK_CONSCIOUS

	/// Weakref to the mob target that we transfer chemicals to on activation
	var/datum/weakref/transfered_ref

/datum/action/send_chems/New(master)
	. = ..()
	if(!istype(master, /obj/item/hardened_spike/chem))
		qdel(src)

/datum/action/send_chems/on_activate(mob/user, atom/target)
	if(!ishuman(owner) || !owner.reagents)
		return FALSE
	var/mob/living/carbon/human/transferer = owner
	var/mob/living/carbon/human/transfered = transfered_ref?.resolve()
	if(!ishuman(transfered))
		return FALSE

	to_chat(transfered, ("<span class='warning'>You feel a tiny prick!</span>"))
	transferer.reagents.trans_to(transfered, transferer.reagents.total_volume, transfered_by = transferer)

	var/obj/item/hardened_spike/chem/chem_spike = target

	// This is where it would deal damage, if it transfers chems it removes itself so no damage
	var/mob/living/carbon/spike_owner = chem_spike.get_embed()?.owner
	// Message first because it'll shift back into a tongue right after moving
	if (istype(spike_owner))
		spike_owner.visible_message(span_notice("[chem_spike] falls out of [spike_owner]!"))
	chem_spike.forceMove(get_turf(chem_spike))
	return TRUE
