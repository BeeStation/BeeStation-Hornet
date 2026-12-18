
/obj/item/organ/cyberimp
	abstract_type = /obj/item/organ/cyberimp
	name = "cybernetic implant"
	desc = "A state-of-the-art implant that improves a baseline's functionality."
	visual = FALSE
	organ_flags = ORGAN_ROBOTIC
	var/implant_color = COLOR_WHITE
	var/implant_overlay

/obj/item/organ/cyberimp/New(mob/M = null)
	if(iscarbon(M))
		src.Insert(M)
	if(implant_overlay)
		var/mutable_appearance/overlay = mutable_appearance(icon, implant_overlay)
		overlay.color = implant_color
		add_overlay(overlay)
	return ..()

/obj/item/organ/cyberimp/feel_for_damage(self_aware)
	// No feeling in implants (yet?)
	return ""

//[[[[BRAIN]]]]

/obj/item/organ/cyberimp/brain
	name = "cybernetic brain implant"
	desc = "Injectors of extra sub-routines for the brain."
	icon_state = "brain_implant"
	implant_overlay = "brain_implant_overlay"
	zone = BODY_ZONE_HEAD
	w_class = WEIGHT_CLASS_TINY

/obj/item/organ/cyberimp/brain/emp_act(severity)
	. = ..()
	if(!owner || . & EMP_PROTECT_SELF)
		return
	if(prob(30/severity))
		owner.drop_all_held_items()
		owner.Knockdown((6 SECONDS)/severity)
		owner.set_jitter_if_lower((8 SECONDS)/severity)
		to_chat(owner, span_warning("Your body seizes up!"))


/obj/item/organ/cyberimp/brain/anti_drop
	name = "anti-drop implant"
	desc = "This cybernetic brain implant will allow you to force your hand muscles to contract, preventing item dropping. Twitch ear to toggle."
	var/active = FALSE
	var/list/stored_items = list()
	implant_color = "#DE7E00"
	slot = ORGAN_SLOT_BRAIN_ANTIDROP
	actions_types = list(/datum/action/item_action/organ_action/toggle)

/obj/item/organ/cyberimp/brain/anti_drop/ui_action_click()
	active = !active
	if(active)
		for(var/obj/item/I in owner.held_items)
			stored_items += I

		var/list/hold_list = owner.get_empty_held_indexes()
		if(LAZYLEN(hold_list) == owner.held_items.len)
			to_chat(owner, span_notice("You are not holding any items, your hands relax..."))
			active = FALSE
			stored_items = list()
		else
			for(var/obj/item/I in stored_items)
				to_chat(owner, span_notice("Your [owner.get_held_index_name(owner.get_held_index_of_item(I))]'s grip tightens."))
				ADD_TRAIT(I, TRAIT_NODROP, ANTI_DROP_IMPLANT_TRAIT)
	else
		release_items()
		to_chat(owner, span_notice("Your hands relax..."))


/obj/item/organ/cyberimp/brain/anti_drop/emp_act(severity)
	if(active)
		release_items()
	..()

/obj/item/organ/cyberimp/brain/anti_drop/proc/release_items()
	for(var/obj/item/I in stored_items)
		REMOVE_TRAIT(I, TRAIT_NODROP, ANTI_DROP_IMPLANT_TRAIT)
	stored_items = list()


/obj/item/organ/cyberimp/brain/anti_drop/Remove(mob/living/carbon/M, special, movement_flags)
	if(active)
		ui_action_click()
	..()

/obj/item/organ/cyberimp/brain/anti_stun
	name = "CNS Rebooter implant"
	desc = "This implant will automatically give you back control over your central nervous system, reducing downtime when stunned."
	implant_color = COLOR_YELLOW
	slot = ORGAN_SLOT_BRAIN_ANTISTUN

	var/static/list/signalCache = list(
		COMSIG_LIVING_STATUS_STUN,
		COMSIG_LIVING_STATUS_KNOCKDOWN,
		COMSIG_LIVING_STATUS_IMMOBILIZE,
		COMSIG_LIVING_STATUS_PARALYZE,
	)

	var/stun_cap_amount = 40

/obj/item/organ/cyberimp/brain/anti_stun/on_mob_remove(mob/living/carbon/implant_owner)
	. = ..()
	UnregisterSignal(implant_owner, signalCache)

/obj/item/organ/cyberimp/brain/anti_stun/on_mob_insert(mob/living/carbon/receiver)
	. = ..()
	RegisterSignals(receiver, signalCache, PROC_REF(on_signal))

/obj/item/organ/cyberimp/brain/anti_stun/proc/on_signal(datum/source, amount)
	SIGNAL_HANDLER

	if(!(organ_flags & ORGAN_FAILING) && amount > 0)
		addtimer(CALLBACK(src, PROC_REF(clear_stuns)), stun_cap_amount, TIMER_UNIQUE|TIMER_OVERRIDE)

/obj/item/organ/cyberimp/brain/anti_stun/proc/clear_stuns()
	if(owner && !(organ_flags & ORGAN_FAILING))
		owner.SetStun(0)
		owner.SetKnockdown(0)
		owner.SetImmobilized(0)
		owner.SetParalyzed(0)

/obj/item/organ/cyberimp/brain/anti_stun/syndicate
	organ_flags = ORGAN_ROBOTIC | ORGAN_HIDDEN


/obj/item/organ/cyberimp/brain/linkedsurgery
	name = "surgical serverlink brain implant"
	desc = "A brain implant with a bluespace technology that lets you perform an advanced surgery through your station research server."
	slot = ORGAN_SLOT_BRAIN_SURGICAL_IMPLANT
	actions_types = list(/datum/action/item_action/update_linkedsurgery)
	var/list/advanced_surgeries = list()
	var/static/datum/techweb/linked_techweb

/obj/item/organ/cyberimp/brain/linkedsurgery/Initialize(mapload)
	..()
	return INITIALIZE_HINT_LATELOAD

/obj/item/organ/cyberimp/brain/linkedsurgery/LateInitialize()
	. = ..()
	if(!linked_techweb)
		CONNECT_TO_RND_SERVER_ROUNDSTART(linked_techweb, src)

/obj/item/organ/cyberimp/brain/linkedsurgery/on_mob_insert(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	RegisterSignal(organ_owner, COMSIG_LIVING_OPERATING_ON, PROC_REF(add_surgeries))

/obj/item/organ/cyberimp/brain/linkedsurgery/on_mob_remove(mob/living/carbon/organ_owner, special, movement_flags)
	. = ..()
	UnregisterSignal(organ_owner, COMSIG_LIVING_OPERATING_ON)

/obj/item/organ/cyberimp/brain/linkedsurgery/proc/add_surgeries(datum/source, atom/movable/operating_on, list/operations)
	SIGNAL_HANDLER
	operations |= advanced_surgeries

/obj/item/organ/cyberimp/brain/linkedsurgery/proc/update_surgery()
	for(var/design_path in linked_techweb.researched_designs)
		var/datum/design/surgery/design = SSresearch.techweb_designs[design_path]
		if(!istype(design))
			continue
		advanced_surgeries |= design.surgery
	for(var/held_item in owner.held_items)
		if(!held_item)
			continue
		var/list/surgeries_to_add = list()
		var/new_surgeries = 0
		if(istype(held_item, /obj/item/disk/surgery))
			var/obj/item/disk/surgery/surgery_disk = held_item
			for(var/surgery in surgery_disk.surgeries)
				if(!(surgery in advanced_surgeries))
					surgeries_to_add += surgery
					new_surgeries++
		else if(istype(held_item, /obj/item/disk/tech_disk))
			var/obj/item/disk/tech_disk/tech_disk = held_item
			for(var/design_path in tech_disk.get_researched_designs())
				if(!ispath(design_path, /datum/design/surgery))
					continue
				var/datum/design/surgery/surgery_design = SSresearch.techweb_designs[design_path]
				if(!(surgery_design.surgery in advanced_surgeries))
					surgeries_to_add += surgery_design.surgery
					new_surgeries++
		else if(istype(held_item, /obj/item/disk/nuclear))
			// funny joke message
			to_chat(owner, span_warning("Do you <i>want</i> to explode? You can't get surgery data from \the [held_item]!"))
			continue
		else
			continue
		var/hand_name = owner.get_held_index_name(owner.get_held_index_of_item(held_item))
		if(!new_surgeries)
			to_chat(owner, span_notice("No new surgical programs detected on \the [held_item] in your [hand_name]."))
			continue
		to_chat(owner, span_notice("<b>[new_surgeries]</b> new surgical program\s detected on \the [held_item] in your [hand_name]! Please hold still while the surgical program is being downloaded..."))
		if(!do_after(owner, 5 SECONDS, held_item))
			to_chat(owner, span_warning("Surgical program transfer interrupted!"))
			return
		to_chat(owner, span_notice("<b>[new_surgeries]</b> new surgical program\s were transferred from \the [held_item] in your [hand_name] to \the [src]!"))
		advanced_surgeries |= surgeries_to_add

/datum/action/item_action/update_linkedsurgery
	name = "Update Surgical Implant"

/datum/action/item_action/update_linkedsurgery/on_activate(mob/user, atom/target)
	if(istype(target, /obj/item/organ/cyberimp/brain/linkedsurgery))
		var/obj/item/organ/cyberimp/brain/linkedsurgery/I = target
		var/old_surgeries_amount = length(I.advanced_surgeries)
		I.update_surgery()
		if(length(I.advanced_surgeries) > old_surgeries_amount)
			to_chat(usr, span_notice("Surgical Implant updated."))
		else
			to_chat(usr, span_notice("None of new surgical programs detected."))
	return ..()

//[[[[MOUTH]]]]
/obj/item/organ/cyberimp/mouth
	zone = BODY_ZONE_PRECISE_MOUTH

/obj/item/organ/cyberimp/mouth/breathing_tube
	name = "breathing tube implant"
	desc = "This simple implant adds an internals connector to your back, allowing you to use internals without a mask and protecting you from being choked."
	icon_state = "implant_mask"
	slot = ORGAN_SLOT_BREATHING_TUBE
	w_class = WEIGHT_CLASS_TINY

/obj/item/organ/cyberimp/mouth/breathing_tube/emp_act(severity)
	. = ..()
	if(!owner || . & EMP_PROTECT_SELF)
		return
	if(prob(60/severity))
		to_chat(owner, span_warning("Your breathing tube suddenly closes!"))
		owner.losebreath += 2

//BOX O' IMPLANTS

/obj/item/storage/box/cyber_implants
	name = "boxed cybernetic implants"
	desc = "A sleek, sturdy box."
	icon_state = "cyber_implants"
	var/list/boxed = list(
		/obj/item/autosurgeon/syndicate/thermal_eyes,
		/obj/item/autosurgeon/syndicate/xray_eyes,
		/obj/item/autosurgeon/syndicate/anti_stun,
		/obj/item/autosurgeon/syndicate/reviver)
	var/amount = 5

/obj/item/storage/box/cyber_implants/PopulateContents()
	var/implant
	while(contents.len <= amount)
		implant = pick(boxed)
		new implant(src)
