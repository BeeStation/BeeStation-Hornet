/datum/mirage_type/filter/ripple
	filter_type_string = "ripple"
	var_names = list("x", "y", "size", "repeat", "radius", "falloff", "flags")
	var/x
	var/y
	var/size
	var/repeat
	var/radius
	var/falloff
	var/flags

/datum/mirage_type/filter/ripple/read_var(datum/mirage_type/filter/ripple/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(x)
		VV_MIRAGE_READ(y)
		VV_MIRAGE_READ(size)
		VV_MIRAGE_READ(repeat)
		VV_MIRAGE_READ(radius)
		VV_MIRAGE_READ(falloff)
		VV_MIRAGE_READ(flags)
