/datum/unit_test/component_duping/Run()
	var/list/bad_dms = list()
	for(var/datum/component/comp as anything in typesof(/datum/component))
		if(!isnum(comp::dupe_mode))
			bad_dms += comp
	TEST_ASSERT(!length(bad_dms), "Components with invalid dupe modes: ([jointext(bad_dms, ",")])")
