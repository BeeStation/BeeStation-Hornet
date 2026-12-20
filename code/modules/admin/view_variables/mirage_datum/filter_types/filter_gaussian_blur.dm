/datum/mirage_type/filter/gaussian_blur
	filter_type_string = "blur"
	var_names = list("size")
	var/size

/datum/mirage_type/filter/gaussian_blur/read_var(datum/mirage_type/filter/gaussian_blur/thing, var_name)
	switch(var_name)
		VV_MIRAGE_READ(size)
