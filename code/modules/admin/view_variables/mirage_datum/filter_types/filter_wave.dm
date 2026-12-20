/datum/mirage_type/filter/wave
	filter_type_string = "wave"
	var_names = list("x", "y", "size", "offset", "flags")
	var/x
	var/y
	var/size
	var/offset
	var/flags

/datum/mirage_type/filter/wave/read_var(datum/mirage_type/filter/wave/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(x)
		VV_MIRAGE_READ(y)
		VV_MIRAGE_READ(size)
		VV_MIRAGE_READ(offset)
		VV_MIRAGE_READ(flags)
