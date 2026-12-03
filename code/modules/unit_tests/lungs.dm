#define GET_MOLES(gas_mixture, gas_type) (gas_mixture.moles[gas_type] || 0)

/datum/unit_test/lungs
	abstract_type = /datum/unit_test/lungs

/datum/unit_test/lungs/lungs_sanity/Run()
	var/datum/gas_mixture/test_mix = create_standard_mix()
	var/mob/living/carbon/human/lab_rat = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/lungs/test_lungs = allocate(/obj/item/organ/lungs)
	lungs_test_check_breath("standard gas mixture", lab_rat, test_lungs, test_mix)

	var/datum/gas_mixture/empty_test_mix = allocate(/datum/gas_mixture)
	lab_rat = allocate(/mob/living/carbon/human/consistent)
	test_lungs = allocate(/obj/item/organ/lungs)
	lungs_test_check_breath("empty gas mixture", lab_rat, test_lungs, empty_test_mix, expect_failure = TRUE)

	// Happens normally, e.g. losebreath
	lab_rat = allocate(/mob/living/carbon/human/consistent)
	test_lungs = allocate(/obj/item/organ/lungs)
	lungs_test_check_breath("null", lab_rat, test_lungs, null, expect_failure = TRUE)

	var/datum/gas_mixture/nitro_test_mix = create_nitrogen_mix()
	lab_rat = allocate(/mob/living/carbon/human/consistent)
	test_lungs = allocate(/obj/item/organ/lungs)
	lungs_test_check_breath("pure Nitrogen", lab_rat, test_lungs, nitro_test_mix, expect_failure = TRUE)

/datum/unit_test/lungs/lungs_sanity_plasmaman

/datum/unit_test/lungs/lungs_sanity_plasmaman/Run()
	var/datum/gas_mixture/plasma_test_mix = create_plasma_mix()
	var/mob/living/carbon/human/lab_rat = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/lungs/plasmaman/test_lungs = allocate(/obj/item/organ/lungs/plasmaman)
	lungs_test_check_breath("pure Plasma", lab_rat, test_lungs, plasma_test_mix)

	var/datum/gas_mixture/nitro_test_mix = create_nitrogen_mix()
	lab_rat = allocate(/mob/living/carbon/human/consistent)
	test_lungs = allocate(/obj/item/organ/lungs/plasmaman)
	lungs_test_check_breath("pure Nitrogen", lab_rat, test_lungs, nitro_test_mix, expect_failure = TRUE)

/datum/unit_test/lungs/lungs_sanity_ashwalker

/datum/unit_test/lungs/lungs_sanity_ashwalker/Run()
	var/datum/gas_mixture/lavaland_test_mix = create_lavaland_mix()
	var/obj/item/organ/lungs/ashwalker/test_lungs = allocate(/obj/item/organ/lungs/ashwalker)
	var/mob/living/carbon/human/lab_rat = allocate(/mob/living/carbon/human/consistent)
	lungs_test_check_breath("Lavaland air", lab_rat, test_lungs, lavaland_test_mix)

/// Breathes one breath of test_mix through test_lungs
/datum/unit_test/lungs/proc/lungs_test_check_breath(test_name, mob/living/carbon/human/lab_rat, obj/item/organ/lungs/test_lungs, datum/gas_mixture/test_mix, expect_failure = FALSE)
	var/datum/gas_mixture/test_breath

	if(!isnull(test_mix))
		var/total_moles = test_mix.total_moles()
		if(total_moles > 0)
			test_breath = test_mix.remove(total_moles * BREATH_PERCENTAGE)

	if(isnull(test_breath))
		test_breath = allocate(/datum/gas_mixture, BREATH_VOLUME)

	var/datum/gas_mixture/test_breath_backup = test_breath.copy()

	var/oxygen_pp = 0
	var/nitro_pp = 0
	var/co2_pp = 0
	var/plasma_pp = 0
	if(test_breath.total_moles() > 0)
		oxygen_pp = test_breath.get_breath_partial_pressure(GET_MOLES(test_breath, /datum/gas/oxygen))
		nitro_pp = test_breath.get_breath_partial_pressure(GET_MOLES(test_breath, /datum/gas/nitrogen))
		co2_pp = test_breath.get_breath_partial_pressure(GET_MOLES(test_breath, /datum/gas/carbon_dioxide))
		plasma_pp = test_breath.get_breath_partial_pressure(GET_MOLES(test_breath, /datum/gas/plasma))

	var/min_oxygen = test_lungs.safe_oxygen_min
	var/min_nitro = test_lungs.safe_nitro_min
	var/min_plasma = test_lungs.safe_plasma_min
	var/max_oxygen = test_lungs.safe_oxygen_max
	var/max_co2 = test_lungs.safe_co2_max
	var/max_plasma = test_lungs.safe_plasma_max

	var/status_code = test_lungs.check_breath(test_breath, lab_rat)

	if(expect_failure)
		TEST_ASSERT(!status_code, "[test_lungs.type] breathed [test_name]")
		TEST_ASSERT(lab_rat.failed_last_breath, "[test_lungs.type] didn't suffocate on [test_name]")
	else
		TEST_ASSERT(status_code, "[test_lungs.type] couldn't breathe [test_name]")
		TEST_ASSERT(!lab_rat.failed_last_breath, "[test_lungs.type] suffocated on [test_name]")

	lungs_test_alert_min(lab_rat, test_lungs, ALERT_NOT_ENOUGH_OXYGEN, min_oxygen, oxygen_pp)
	lungs_test_alert_max(lab_rat, test_lungs, ALERT_TOO_MUCH_OXYGEN, max_oxygen, oxygen_pp)
	lungs_test_alert_min(lab_rat, test_lungs, ALERT_NOT_ENOUGH_NITRO, min_nitro, nitro_pp)
	lungs_test_alert_max(lab_rat, test_lungs, ALERT_TOO_MUCH_CO2, max_co2, co2_pp)
	lungs_test_alert_min(lab_rat, test_lungs, ALERT_NOT_ENOUGH_PLASMA, min_plasma, plasma_pp)
	lungs_test_alert_max(lab_rat, test_lungs, ALERT_TOO_MUCH_PLASMA, max_plasma, plasma_pp)

	var/expected_oxygen = GET_MOLES(test_breath_backup, /datum/gas/oxygen)
	var/expected_nitro = GET_MOLES(test_breath_backup, /datum/gas/nitrogen)
	var/expected_co2 = GET_MOLES(test_breath_backup, /datum/gas/carbon_dioxide)
	var/expected_plasma = GET_MOLES(test_breath_backup, /datum/gas/plasma)

	if(min_oxygen)
		expected_co2 += expected_oxygen
		expected_oxygen = 0
	if(min_nitro)
		expected_co2 += expected_nitro
		expected_nitro = 0
	if(min_plasma)
		expected_co2 += expected_plasma
		expected_plasma = 0

	if(min_oxygen)
		TEST_ASSERT(molar_cmp_equals(GET_MOLES(test_breath, /datum/gas/oxygen), expected_oxygen), "[test_lungs.type] left Oxygen in the breath")
		TEST_ASSERT(molar_cmp_equals(GET_MOLES(test_breath, /datum/gas/carbon_dioxide), expected_co2), "[test_lungs.type] didn't exhale Oxygen as CO2")
	if(min_nitro)
		TEST_ASSERT(molar_cmp_equals(GET_MOLES(test_breath, /datum/gas/nitrogen), expected_nitro), "[test_lungs.type] left Nitrogen in the breath")
		TEST_ASSERT(molar_cmp_equals(GET_MOLES(test_breath, /datum/gas/carbon_dioxide), expected_co2), "[test_lungs.type] didn't exhale Nitrogen as CO2")
	if(min_plasma)
		TEST_ASSERT(molar_cmp_equals(GET_MOLES(test_breath, /datum/gas/plasma), expected_plasma), "[test_lungs.type] left Plasma in the breath")
		TEST_ASSERT(molar_cmp_equals(GET_MOLES(test_breath, /datum/gas/carbon_dioxide), expected_co2), "[test_lungs.type] didn't exhale Plasma as CO2")

/datum/unit_test/lungs/proc/lungs_test_alert_min(mob/living/carbon/human/lab_rat, obj/item/organ/lungs/test_lungs, alert_name, min_pressure, pressure)
	var/alert_thrown = lab_rat.has_alert(alert_name)
	var/pressure_safe = (pressure >= min_pressure) || (min_pressure == 0)
	TEST_ASSERT(!pressure_safe && alert_thrown || pressure_safe, "[test_lungs.type] didn't throw [alert_name]")
	TEST_ASSERT(pressure_safe && !alert_thrown || !pressure_safe, "[test_lungs.type] threw [alert_name]")

/datum/unit_test/lungs/proc/lungs_test_alert_max(mob/living/carbon/human/lab_rat, obj/item/organ/lungs/test_lungs, alert_name, max_pressure, pressure)
	var/alert_thrown = lab_rat.has_alert(alert_name)
	var/pressure_safe = (pressure <= max_pressure) || (max_pressure == 0)
	TEST_ASSERT(!pressure_safe && alert_thrown || pressure_safe, "[test_lungs.type] didn't throw [alert_name]")
	TEST_ASSERT(pressure_safe && !alert_thrown || !pressure_safe, "[test_lungs.type] threw [alert_name]")

/// 2500 litres of the given gases at one atmosphere
/datum/unit_test/lungs/proc/create_gas_mix(list/gas_to_percent)
	var/datum/gas_mixture/test_mix = allocate(/datum/gas_mixture, 2500)
	test_mix.temperature = T20C
	for(var/datum/gas/gas_type as anything in gas_to_percent)
		test_mix.add_gas(gas_type)
		test_mix.moles[gas_type] = (ONE_ATMOSPHERE * 2500 / (R_IDEAL_GAS_EQUATION * T20C) * gas_to_percent[gas_type])
	return test_mix

/datum/unit_test/lungs/proc/create_standard_mix()
	return create_gas_mix(list(/datum/gas/oxygen = O2STANDARD, /datum/gas/nitrogen = N2STANDARD))

/datum/unit_test/lungs/proc/create_nitrogen_mix()
	return create_gas_mix(list(/datum/gas/nitrogen = 1))

/datum/unit_test/lungs/proc/create_plasma_mix()
	return create_gas_mix(list(/datum/gas/plasma = 1))

/datum/unit_test/lungs/proc/create_lavaland_mix()
	var/datum/gas_mixture/immutable/planetary/lavaland_mix = SSair.parse_gas_string(LAVALAND_DEFAULT_ATMOS, /datum/gas_mixture/immutable/planetary)
	var/datum/gas_mixture/test_mix = allocate(/datum/gas_mixture, 2500)
	test_mix.copy_from(lavaland_mix)
	return test_mix

#undef GET_MOLES
