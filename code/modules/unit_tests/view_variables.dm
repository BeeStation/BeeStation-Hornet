/datum/unit_test/view_variables/Run()
	var/special_text = "\"'<tag>&%+#= é"
	var/row = debug_variable(special_text, special_text, 0, src)
	TEST_ASSERT(findtext(row, "data-v='[html_encode(url_encode(special_text))]'"), "Missing encoded edit key")
	TEST_ASSERT(findtext(row, html_encode(special_text)) && !findtext(row, "<tag>"), "Unsafe VV text")
	TEST_ASSERT(findtext(row, "data-a=0>E") && findtext(row, "data-a=1>C") && findtext(row, "data-a=2>M"), "Missing datum edit actions")
	TEST_ASSERT(!findtext(row, "admin_token="), "Edit links should share the window's token")

	var/list/entries = new/list(VV_LIST_PAGE_SIZE)
	entries[special_text] = 0
	row = debug_variable(VV_LIST_PAGE_SIZE + 1, entries[special_text], 0, entries)
	TEST_ASSERT(findtext(row, "data-v='[VV_LIST_PAGE_SIZE + 1]'") && findtext(row, "data-a=2>-"), "List edits must target the absolute index")
	TEST_ASSERT(findtext(row, html_encode(special_text)) && findtext(row, span_value("0")), "Lost associative key or zero value")
	row = debug_variable(1, null, 0, entries, display_flags = VV_SPECIAL_LIST_ENTRY | VV_READ_ONLY)
	TEST_ASSERT(findtext(row, "(Disabled)") && !findtext(row, "data-a="), "Read-only entries must not be editable")

	var/list/assoc = list()
	assoc[src] = 42
	row = debug_variable("datum", src, 0, src)
	TEST_ASSERT(findtext(row, REF(src)) && !findtext(row, "DISPLAY_ERROR"), "Failed to render datum value")
	row = debug_variable("items", assoc, 0, src)
	TEST_ASSERT(findtext(row, REF(src)) && findtext(row, span_value("42")), "Failed to render datum key")

	var/list/nested = list("hidden leaf")
	for(var/i in 1 to VV_MAX_NESTED_LIST_DEPTH)
		nested = list(nested)
	row = debug_variable("nested", nested, 0, src)
	TEST_ASSERT_EQUAL(length(splittext(row, "<ul>")) - 1, VV_MAX_NESTED_LIST_DEPTH, "Unexpected inline expansion depth")
	TEST_ASSERT(!findtext(row, "hidden leaf") && findtext(row, "/list (1)</a></li>"), "Deep list should contract to a link")
