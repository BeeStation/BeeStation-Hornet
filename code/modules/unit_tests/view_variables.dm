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

	TEST_ASSERT_EQUAL(vv_clamp_page(0, 3), 1, "Zero page")
	TEST_ASSERT_EQUAL(vv_clamp_page(-1, 3), 1, "Negative page")
	TEST_ASSERT_EQUAL(vv_clamp_page("invalid", 3), 1, "Non-numeric page")
	TEST_ASSERT_EQUAL(vv_clamp_page(2, 3), 2, "Valid page")
	TEST_ASSERT_EQUAL(vv_clamp_page(4, 3), 3, "Page beyond last")
	TEST_ASSERT_EQUAL(vv_clamp_page(2, 0), 1, "Empty lists should display page one")

	var/last_index = length(entries)
	TEST_ASSERT(vv_valid_list_index(entries, last_index), "Last index should be editable")
	entries.Cut(last_index)
	TEST_ASSERT(!vv_valid_list_index(entries, last_index), "Stale index accepted after list shrank")
	TEST_ASSERT(!vv_valid_list_index(entries, 0) && !vv_valid_list_index(entries, 1.5), "Invalid list index accepted")

	entries.len = 1000000
	row = debug_variable(1000000, null, 0, entries)
	TEST_ASSERT(findtext(row, "data-v='1000000'") && !findtext(row, "1e+06"), "List indices must use decimal notation")

	var/admin_token = GenerateToken()
	var/viewer_token = GenerateToken()
	var/list_script = vv_edit_script(TRUE, admin_token)
	var/datum_script = vv_edit_script(FALSE, "")
	for(var/script in list(list_script, datum_script))
		TEST_ASSERT(findtextEx(script, {""mousedown", prepareEdit"}) && findtextEx(script, {""click", prepareEdit"}), "Both events must use the same guard")
		TEST_ASSERT(findtextEx(script, {"action !== "0" && action !== "1" && action !== "2""}), "Invalid edit actions must be rejected")
		TEST_ASSERT(findtextEx(script, "!key || !validKey.test(key)"), "Missing or invalid edit keys must be rejected")
	TEST_ASSERT(findtextEx(list_script, "/^\[0-9]+$/"), "List edit keys must contain only digits")
	TEST_ASSERT(findtextEx(datum_script, "/^\[A-Za-z0-9_]+$/"), "Datum edit keys must contain only identifier characters")

	var/html = "[list_script]<a href='byond://?[HrefToken(TRUE)];admin_token=[admin_token]'>[viewer_token]</a>"
	var/stripped = vv_strip_tokens(html, admin_token, viewer_token)
	TEST_ASSERT(findtextEx(stripped, {"var VV_TOKEN = "";"}) && findtextEx(stripped, "<a href="), "Expected a token-free VV window")
	TEST_ASSERT(!findtext(stripped, admin_token) && !findtext(stripped, viewer_token) && !findtext(stripped, GLOB.href_token), "VV exposed an admin token")
