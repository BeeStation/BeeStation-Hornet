/datum/mirage_type/filter/rays
	filter_type_string = "rays"
	var_names = list("x", "y", "size", "color", "offset", "density", "threshold", "factor", "flags")
	var/x
	var/y
	var/size
	var/color
	var/offset
	var/density
	var/threshold
	var/factor
	var/flags

/datum/mirage_type/filter/rays/read_var(datum/mirage_type/filter/rays/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(x)
		VV_MIRAGE_READ(y)
		VV_MIRAGE_READ(size)
		VV_MIRAGE_READ(color)
		VV_MIRAGE_READ(offset)
		VV_MIRAGE_READ(density)
		VV_MIRAGE_READ(threshold)
		VV_MIRAGE_READ(factor)
		VV_MIRAGE_READ(flags)
