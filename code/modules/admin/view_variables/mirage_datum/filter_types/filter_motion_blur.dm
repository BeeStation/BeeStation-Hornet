/datum/mirage_type/filter/motion_blur
	filter_type_string = "motion_blur"
	var_names = list("x", "y")
	var/x
	var/y

/datum/mirage_type/filter/motion_blur/read_var(datum/mirage_type/filter/motion_blur/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(x)
		VV_MIRAGE_READ(y)
