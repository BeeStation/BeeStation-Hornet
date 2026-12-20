/datum/mirage_type/filter/outline
	filter_type_string = "outline"
	var_names = list("size", "color", "flags")
	var/size
	var/color
	var/flags

/datum/mirage_type/filter/outline/read_var(datum/mirage_type/filter/outline/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(size)
		VV_MIRAGE_READ(color)
		VV_MIRAGE_READ(flags)
