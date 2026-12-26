/*
	FYI, this 'secretly' densifies the chemicals involved
*/
/datum/plant_trait/fruit/gaseous
	name = "Gaseous Decomposition"
	desc = "The fruit releases its reagents as smoke when triggered."
	scales = "Smoke cloud area scales with trait power"
	///How much smoke do we make, size
	var/smoke_amount = 1.4
	/// Smoke latch
	var/latch = FALSE

/datum/plant_trait/fruit/gaseous/setup_fruit_parent()
	. = ..()
	RegisterSignal(fruit_parent, COMSIG_FRUIT_ACTIVATE_TARGET, TYPE_PROC_REF(/datum/plant_trait/fruit, catch_activate))
	RegisterSignal(fruit_parent, COMSIG_FRUIT_ACTIVATE_NO_CONTEXT, TYPE_PROC_REF(/datum/plant_trait/fruit, catch_activate))

/datum/plant_trait/fruit/gaseous/catch_activate(datum/source)
	. = ..()
	if(QDELING(src))
		return
	if(latch)
		return
	var/smoke_delta = smoke_amount*trait_power
// Smoke
	// Create a densified reagent pool - keep this a seperate reagents pool for fiddling
	var/datum/reagents/cloud_reagents = new(fruit_parent.reagents.maximum_volume*(smoke_delta*smoke_delta))
	fruit_parent.reagents.trans_to(cloud_reagents, cloud_reagents.maximum_volume, smoke_delta*smoke_delta)
	// imabouttoblow
	var/datum/effect_system/smoke_spread/chem/S = new
	var/turf/T = get_turf(fruit_parent)
	S.attach(T)
	S.set_up(cloud_reagents, round(smoke_delta), T, 0)
	S.start()
	qdel(cloud_reagents)
	latch = TRUE
// Logging
	log_admin_private("[fruit_parent.fingerprintslast] has caused a plant to create smoke containing [fruit_parent.reagents.get_reagent_log_string()] at [AREACOORD(T)]")
	message_admins("[fruit_parent.fingerprintslast] has caused a plant to create smoke containing [fruit_parent.reagents.get_reagent_log_string()] at [ADMIN_VERBOSEJMP(T)]")
	fruit_parent.investigate_log(" has created a smoke containing [fruit_parent.reagents.get_reagent_log_string()] at [AREACOORD(T)]. Last fingerprint: [fruit_parent.fingerprintslast].", INVESTIGATE_BOTANY)
