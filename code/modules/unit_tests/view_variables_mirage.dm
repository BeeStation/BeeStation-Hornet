/datum/unit_test/view_variables_mirage/Run()
	var/image/sample = image('icons/effects/effects.dmi', null, "<tag>")
	TEST_ASSERT(findtext(sample.vv_get_var("pixloc"), "pixloc = "), "Unreadable image pixloc must render safely")
	var/datum/atom_hud/hud = allocate(/datum/atom_hud)
	for(var/field in list("hud_atoms", "hud_users"))
		var/list/levels = hud.vars[field]
		levels[1] += src
		var/rendered = hud.vv_get_var(field)
		TEST_ASSERT(findtext(rendered, "Total: 1") && findtext(rendered, "z=1 (") && findtext(rendered, REF(levels[1])), "Missing HUD level or link")
		levels[1] -= src
	sample.name = "<tag>"
	sample.layer = 7
	sample.filters += filter(type = "blur", size = 3)
	var/snapshot = sample.appearance
	var/datum/mirage_type/appearance/descriptor = GLOB.mirage_appearance
	var/list/expected = list("vis_flags")
	for(var/field in sample.vars)
		expected |= field
	expected -= list(
		"appearance", "x", "y", "z", "weak_reference", "vars", "active_timers", "_listen_lookup",
		"datum_components", "_signal_procs", "status_traits", "gc_destroyed", "stat_tabs",
		"cooldowns", "datum_flags", "tgui_shared_states",
	)
	var/list/names = descriptor.get_var_names()
	TEST_ASSERT_EQUAL(jointext(names, ","), jointext(sort_list(expected), ","), "Appearance fields differ from the original VV set")
	TEST_ASSERT_EQUAL(descriptor.read_var(snapshot, "layer"), 7, "Lost appearance layer")
	for(var/field in names)
		var/row = descriptor.render_row(snapshot, field)
		TEST_ASSERT(!findtext(row, "data-a=") && !findtext(row, "DISPLAY_ERROR") && !findtext(row, "<tag>"), "Unsafe [field] row [row]")
		if(field == "name")
			TEST_ASSERT(findtext(row, html_encode("<tag>")), "Missing escaped appearance name")
		if(field == "filters")
			TEST_ASSERT(findtext(row, "/filter/blur") && findtext(row, "size = "), "Missing inline filter [row]")
	for(var/value in list(snapshot, sample))
		var/summary = debug_variable("image", value, 0, src)
		if(isappearance(value))
			TEST_ASSERT(findtext(summary, "data-v='image'") && findtext(summary, "data-a=0>E"), "Missing appearance owner edit link")
		var/list/header = descriptor.header(value)
		TEST_ASSERT(findtext(summary, html_encode("<tag>")) && !findtext(summary, "<tag>"), "Unsafe summary [summary]")
		TEST_ASSERT(findtext(header.Join(), html_encode("<tag>")) && !findtext(header.Join(), "<tag>"), "Unsafe header")

	// Engine probe: parent and child share an ID, but only the parent has list operations.
	var/child = sample.filters[1]
	TEST_ASSERT_EQUAL(TYPEID(child), TYPEID(sample.filters), "Filter ref type changed")
	TEST_ASSERT(length(sample.filters) == 1 && islist(sample.filters) && hascall(sample.filters, "Cut") && !isfilter(sample.filters), "Invalid filters list detection")
	TEST_ASSERT(!islist(child) && !hascall(child, "Cut") && isfilter(child), "Invalid child detection")
	var/datum/mirage_type/filter/blur = GLOB.mirage_filters["blur"]
	TEST_ASSERT_EQUAL(blur.read_var(child, "size"), 3, "Lost non-default size")

	var/list/entries = list(child)
	var/list_row = debug_variable(1, null, 0, entries)
	TEST_ASSERT(findtext(list_row, "data-v='1'") && findtext(list_row, "data-a=0>E") && findtext(list_row, "data-a=2>-"), "Missing list entry edit or remove link")
	TEST_ASSERT(findtext(list_row, "/filter/blur<ul>") && !findtext(list_row, "data-a=", findtext(list_row, "<ul>")), "Editable nested filter fields")
	var/mask = filter(type = "alpha", render_source = "<tag>")
	var/mask_row = debug_variable("mask", mask, 0, src)
	TEST_ASSERT(findtext(mask_row, html_encode("<tag>")) && !findtext(mask_row, "<tag>"), "Unsafe filter text")

	var/list/tint = color_matrix_identity()
	tint[17] = 0.25
	var/layer_filter = filter(type = "layer", color = tint, transform = matrix(2, 0, 0, 0, 2, 0), blend_mode = BLEND_ADD)
	var/layer_row = debug_variable("layer", layer_filter, 0, src)
	TEST_ASSERT(findtext(layer_row, "vv-color-matrix") && findtext(layer_row, "0.25") && findtext(layer_row, "matrixbrak"), "Missing layer color or transform")
	var/datum/mirage_type/filter/layer_descriptor = GLOB.mirage_filters["layer"]
	TEST_ASSERT_EQUAL(layer_descriptor.read_var(layer_filter, "blend_mode"), BLEND_ADD, "Lost layer blend mode")
	TEST_ASSERT(!findtext(debug_variable("other", tint, 0, src), "vv-color-matrix"), "Non-color list formatted")
	tint[20] = "invalid"
	TEST_ASSERT(!findtext(debug_variable("color", tint, 0, src), "vv-color-matrix"), "Invalid color formatted")

	var/list/singletons = list(descriptor)
	TEST_ASSERT_EQUAL(length(GLOB.master_filter_info), 14, "Expected all editor filter types")
	TEST_ASSERT_EQUAL(length(GLOB.mirage_filters), 14, "Unexpected descriptor count")
	for(var/key in GLOB.mirage_filters)
		TEST_ASSERT_NOTNULL(GLOB.master_filter_info[key], "Missing Filteriffic entry for [key]")
		var/list/defaults = GLOB.master_filter_info[key]["defaults"]
		var/list/params = list()
		for(var/param in defaults)
			params += param
		var/datum/mirage_type/filter/filter_descriptor = GLOB.mirage_filters[key]
		TEST_ASSERT_NOTNULL(filter_descriptor, "Missing [key] descriptor")
		singletons += filter_descriptor
		var/datum/engine_filter = filter(arglist(list("type" = key)))
		TEST_ASSERT_EQUAL(engine_filter.type, key, "Unexpected engine filter type")
		TEST_ASSERT_EQUAL(jointext(filter_descriptor.get_var_names(), ","), jointext(sort_list(params), ","), "Wrong [key] fields")
		var/row = debug_variable("filter", engine_filter, 0, src)
		TEST_ASSERT(findtext(row, "/filter/[key]") && !findtext(row, "DISPLAY_ERROR") && findtext(row, "data-a=0>E") && !findtext(row, "untrackable"), "Failed to render [row]")
		for(var/param in params)
			TEST_ASSERT(findtext(row, "[param] = "), "Missing [key].[param]")
		var/folded = debug_variable("filter", engine_filter, VV_MAX_NESTED_LIST_DEPTH, src, display_flags = VV_READ_ONLY)
		TEST_ASSERT(findtext(folded, "/filter/[key]") && !findtext(folded, "<ul>"), "Filter exceeds depth cap [folded]")

	var/obj/subject = allocate(/obj)
	subject.add_filter("tint", 2, list("type" = "color", "color" = color_matrix_identity()))
	subject.add_filter("glow", 1, list("type" = "bloom", "size" = 0.5, "alpha" = 200))
	subject.modify_filter("glow", list("size" = 2))
	subject.update_filters()
	TEST_ASSERT_EQUAL(subject.get_filter_index("glow"), 1, "Filter order differs from priority order")
	var/datum/mirage_type/filter/bloom/glow = subject.get_filter("glow")
	TEST_ASSERT_EQUAL(glow.size, 2, "Lost modified bloom size")
	TEST_ASSERT_EQUAL(glow.alpha, 200, "Lost unmodified bloom alpha")
	var/datum/filter_editor/editor = new(subject)
	TEST_ASSERT(editor.set_filter_value("glow", "size", 0), "Failed to reset bloom size")
	TEST_ASSERT(!("size" in subject.filter_data["glow"]), "Default size was stored")
	TEST_ASSERT(!editor.set_filter_value("glow", "type", "unknown"), "Allowed changing filter type")
	TEST_ASSERT(editor.set_filter_value("glow", "threshold", "#abcdef"), "Failed to set bloom threshold")
	glow = subject.get_filter("glow")
	TEST_ASSERT_EQUAL(glow.alpha, 200, "Threshold overwrote explicit bloom alpha")
	TEST_ASSERT(editor.set_filter_value("tint", "color", color_matrix_identity()), "Failed to reset color matrix")
	TEST_ASSERT(!("color" in subject.filter_data["tint"]), "Default color matrix was stored")
	qdel(editor)

	var/filter_row = subject.vv_get_var("filter_data")
	TEST_ASSERT(findtext(filter_row, "dmlist_varname=filter_data") && !findtext(filter_row, "data-a="), "Expected a read-only filter_data link")
	TEST_ASSERT(!subject.vv_edit_var("filter_data", null), "VV replaced filter_data")
	var/entry_row = debug_variable(1, subject.filter_data["glow"], 0, subject.filter_data, display_flags = VV_SPECIAL_LIST_ENTRY | VV_READ_ONLY)
	TEST_ASSERT(findtext(entry_row, "alpha") && !findtext(entry_row, "data-a=") && !findtext(entry_row, ";Vars="), "Editable nested filter parameters")

#ifndef OPENDREAM
	singletons += list(GLOB.mirage_vector, GLOB.mirage_pixloc, GLOB.mirage_callee)
	var/position = pixloc(1, 1, 1)
	var/direction = vector(3, 4, 5)
	var/frame = callee
	var/stale = returned_frame()
	TEST_ASSERT(isvector(direction) && isvector(vector(1, 2)), "Unstable vector type")
	TEST_ASSERT(ispixloc(position) && ispixloc(pixloc(2, 2, 1)), "Unstable pixloc type")
	TEST_ASSERT(iscallee(frame) && iscallee(stale), "Unstable callee type")
	TEST_ASSERT_EQUAL(GLOB.mirage_vector.read_var(direction, "z"), 5, "Wrong vector component")
	TEST_ASSERT_EQUAL(GLOB.mirage_pixloc.read_var(position, "x"), 1, "Wrong pixloc component")
	TEST_ASSERT_EQUAL(GLOB.mirage_callee.read_var(frame, "name"), "Run", "Wrong callee")
	for(var/value in list(direction, position, frame, stale))
		TEST_ASSERT_EQUAL(isvector(value) + ispixloc(value) + iscallee(value), 1, "Ambiguous primitive")
		var/row = debug_variable("primitive", value, 0, src)
		var/label = isvector(value) ? "/vector" : ispixloc(value) ? "/pixloc" : "/callee"
		TEST_ASSERT(findtext(row, label) && !findtext(row, "DISPLAY_ERROR") && findtext(row, "data-a=0>E") && !findtext(row, "proc<"), "Failed to render primitive [row]")
		if(value == stale)
			TEST_ASSERT(findtext(row, "(untrackable)"), "Returned callee should be unavailable")
#endif
	for(var/value in list(null, 0, "", list(), /datum, /atom, src, run_loc_floor_bottom_left))
		TEST_ASSERT(!isvector(value) && !ispixloc(value) && !iscallee(value) && !isfilter(value), "False positive [value]")
	var/icon/preview = icon('icons/effects/effects.dmi', dir = SOUTH)
	var/preview_row = debug_variable("icon", preview, 0, src, display_flags = VV_READ_ONLY)
	TEST_ASSERT(findtext(preview_row, preview.get_vv_data()) && !findtext(preview_row, "href="), "Read-only icon must show data without buttons")
	for(var/datum/mirage_type/singleton as anything in singletons)
		TEST_ASSERT(!singleton.vv_edit_var("var_names", null), "VV allowed editing a shared descriptor")
		TEST_ASSERT_EQUAL(UNLINT(singleton.Destroy(FALSE)), QDEL_HINT_LETMELIVE, "Unexpected deletion hint")
		qdel(singleton)
		TEST_ASSERT(!QDELETED(singleton), "Deleted a shared descriptor")

#ifndef OPENDREAM
/datum/unit_test/view_variables_mirage/proc/returned_frame()
	return callee
#endif
