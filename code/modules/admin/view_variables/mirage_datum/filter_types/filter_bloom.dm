/datum/mirage_type/filter/bloom
	filter_type_string = "bloom"
	var_names = list("threshold", "size", "offset", "alpha")
	var/threshold
	var/size
	var/offset
	var/alpha

/datum/mirage_type/filter/bloom/read_var(datum/mirage_type/filter/bloom/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(threshold)
		VV_MIRAGE_READ(size)
		VV_MIRAGE_READ(offset)
		VV_MIRAGE_READ(alpha)
