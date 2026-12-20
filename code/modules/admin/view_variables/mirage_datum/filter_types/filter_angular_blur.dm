/datum/mirage_type/filter/angular_blur
	filter_type_string = "angular_blur"
	var_names = list("x", "y", "size")
	var/x
	var/y
	var/size

/datum/mirage_type/filter/angular_blur/read_var(datum/mirage_type/filter/angular_blur/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(x)
		VV_MIRAGE_READ(y)
		VV_MIRAGE_READ(size)
