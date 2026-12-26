/datum/orbital_objective/recover_blackbox
	name = "Blackbox Recovery"
	var/generated = FALSE
	//The blackbox required to recover.
	var/datum/weakref/blackbox_ref
	//Relatively easy mission.
	min_payout = 5000
	max_payout = 20000

/datum/orbital_objective/recover_blackbox/generate_objective_stuff(turf/chosen_turf)
	generated = TRUE
	var/obj/item/blackbox/objective/linked_blackbox = new(chosen_turf)
	linked_blackbox.setup_recover(src)
	blackbox_ref = WEAKREF(linked_blackbox)

/datum/orbital_objective/recover_blackbox/get_text()
	. = "Outpost [station_name] recently went dark and is no longer responding to our attempts \
		to contact them. Send in a team and recover the station's blackbox for a payout of [payout] credits."
	if(linked_beacon)
		. += " The station is located at the beacon marked [linked_beacon.name]. Good luck."

/datum/orbital_objective/recover_blackbox/check_failed()
	var/obj/item/blackbox/objective/linked_blackbox = blackbox_ref?.resolve()
	if(!QDELETED(linked_blackbox) || !generated)
		return FALSE
	return TRUE

/*
 * Blackbox Item: Objective target, handles completion
 * Traitors can steal the Nanotrasen blackbox to prevent the station
 * from completing their objective and recover invaluable data.
 */
/obj/item/blackbox/objective
	name = "damaged blackbox"
	w_class = WEIGHT_CLASS_BULKY
	resistance_flags = LAVA_PROOF | FIRE_PROOF | ACID_PROOF

/obj/item/blackbox/objective/proc/setup_recover(linked_mission)
	AddComponent(/datum/component/recoverable, linked_mission)

/obj/item/blackbox/objective/examine(mob/user)
	. = ..()
	. += span_notice("Use in hand on the <b>bridge</b> of the station to send it to Nanotrasen and complete the objective.")

/datum/component/recoverable
	var/recovered = FALSE
	var/datum/orbital_objective/recover_blackbox/linked_obj

/datum/component/recoverable/Initialize(_linked_obj)
	if(!ismovable(parent))
		return COMPONENT_INCOMPATIBLE
	linked_obj = _linked_obj
	RegisterSignal(parent, COMSIG_ITEM_ATTACK_SELF, PROC_REF(attack_self))
	parent.AddComponent(/datum/component/gps, "BLACKBOX #[rand(1000,9999)]", TRUE)
	parent.AddComponent(/datum/component/tracking_beacon, EXPLORATION_TRACKING, null, null, TRUE, "#ecdf94", TRUE, TRUE)

/datum/component/recoverable/proc/attack_self(mob/user)
	var/atom/movable/pA = parent
	var/turf/T = get_turf(parent)
	var/area/A = T.loc
	if(istype(A, /area/station/command) && is_station_level(T.z))
		initiate_recovery()
	else
		pA.say("Blackbox must be recovered at the station's bridge.")

/datum/component/recoverable/proc/initiate_recovery()
	var/atom/movable/parentobj = parent
	if(recovered)
		return
	recovered = TRUE
	//Prevent picking up
	parentobj.set_anchored(TRUE)
	//Drop to ground
	parentobj.forceMove(get_turf(parent))
	//Complete objective
	if(linked_obj)
		linked_obj.complete_objective()
	else
		parentobj.say("Non-priority item recovered, dispensing 2000 credit reward.")
		new /obj/item/stack/spacecash/c1000(get_turf(parent), 2)

	//Fly away
	var/obj/effect/extraction_holder/holder_obj = new(get_turf(parentobj))
	holder_obj.appearance = parentobj.appearance
	parentobj.forceMove(holder_obj)

	var/mutable_appearance/balloon2 = mutable_appearance('icons/obj/fulton_balloon.dmi', "fulton_expand", appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM | KEEP_APART)
	balloon2.pixel_y = 10
	holder_obj.add_overlay(balloon2)

	sleep(0.4 SECONDS)

	var/mutable_appearance/balloon = mutable_appearance('icons/obj/fulton_balloon.dmi', "fulton_balloon", appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM | KEEP_APART)
	balloon.pixel_y = 10
	holder_obj.cut_overlay(balloon2)
	holder_obj.add_overlay(balloon)
	playsound(holder_obj.loc, 'sound/items/fultext_deploy.ogg', vol = 50, vary = TRUE, extrarange = -3)

	animate(holder_obj, pixel_y = 10, time = 2 SECONDS, flags = ANIMATION_RELATIVE)
	animate(pixel_y = 5, time = 1 SECONDS, flags = ANIMATION_RELATIVE)
	animate(pixel_y = -5, time = 1 SECONDS, flags = ANIMATION_RELATIVE)
	animate(pixel_y = 5, time = 1 SECONDS, flags = ANIMATION_RELATIVE)
	animate(pixel_y = -5, time = 1 SECONDS, flags = ANIMATION_RELATIVE)

	playsound(holder_obj.loc, 'sound/items/fultext_launch.ogg', vol = 50, vary = TRUE, extrarange = -3)
	animate(holder_obj, pixel_y = 1000, time = 3 SECONDS, flags = ANIMATION_RELATIVE)

	sleep(3 SECONDS)

	qdel(parent)
	qdel(holder_obj)
	qdel(src)
