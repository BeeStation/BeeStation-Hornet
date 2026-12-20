/datum/unit_test/view_variables/Run()
	for(var/path in list("data/logs/round-1/dd.log", "data/logs/log.txt", "data/logs/test.json", "data/logs/page.html"))
		TEST_ASSERT_EQUAL(vv_preview_kind(path), VV_HK_VIEW_FILE, "Valid log rejected: [path]")
	for(var/path in list("sound/a.ogg", "sound/sub-dir/a.wav", "sound/a.mp3", "sound/a.mid"))
		TEST_ASSERT_EQUAL(vv_preview_kind(path), VV_HK_PLAY_SOUND, "Valid sound rejected: [path]")
	for(var/path in list("../dbconfig.txt", "data/logs/../dbconfig.txt", "data/logs/ab..cd.log", "data/logs/a\\b.log", "data/logs/C:foo.txt", "data/logs/a.log\n", "data/logs/x.ogg", "sound/../a.wav", "sound/a.ogg?x", "sound/a.log", "sound/a\tb.mid", "sound/<x>.ogg"))
		TEST_ASSERT(!vv_preview_kind(path), "Unsafe preview path: [path]")

	var/clip = 'sound/vox_fem/soundairhorn.ogg'
	TEST_ASSERT(isfile(clip), "Expected a file resource")
	for(var/value in list(clip, "[clip]"))
		var/preview = debug_variable("sound", value, previews = TRUE)
		TEST_ASSERT(findtext(preview, "data-s='[clip]'") && findtext(preview, ">\[Play\]</a>") && findtext(preview, ">\[Stop\]</a>"), "Missing sound controls: [preview]")
	var/sound/playback = sound(file("[clip]"), channel = CHANNEL_VV_PREVIEW)
	TEST_ASSERT_EQUAL("[playback.file]", "[clip]", "Preview must resolve the original resource")
	for(var/path in list("../dbconfig.txt", "sound/../vox_fem/soundairhorn.ogg", "sound/missing-vv-test.ogg"))
		TEST_ASSERT(!findtext(debug_variable("sound", path, previews = TRUE), "data-s="), "Unexpected sound controls for [path]")

	var/matrix/transform_test = matrix()
	TEST_ASSERT_EQUAL(transform_test.vv_readout(), "IDENTITY", "Identity readout")
	transform_test.Turn(90)
	TEST_ASSERT(findtext(transform_test.vv_readout(), "rot 90"), "Clockwise rotation readout")
	transform_test.Scale(-1, 1)
	TEST_ASSERT(findtext(transform_test.vv_readout(), "FLIPPED"), "Missing flip")
	transform_test = matrix(1, 2, 0, 0, 0, 0)
	TEST_ASSERT(findtext(transform_test.vv_readout(), "SINGULAR") && findtext(transform_test.vv_readout(), "SHEARED"), "Missing singular shear")
	var/obj/target = allocate(/obj)
	TEST_ASSERT(findtext(target.vv_get_var("transform", VV_TRANSFORM_CONTROLS), "rot_ccw") && !findtext(target.vv_get_var("transform"), "rot_ccw"), "Unexpected transform controls")

	var/special_text = "\"'<tag>&%+#= é"
	var/row = debug_variable(special_text, special_text, 0, src)
	TEST_ASSERT(findtext(row, "data-v='[html_encode(url_encode(special_text))]'"), "Missing encoded edit key")
	TEST_ASSERT(findtext(row, html_encode(special_text)) && !findtext(row, "<tag>"), "Unsafe VV text")
	TEST_ASSERT(findtext(row, "data-a=0>E") && findtext(row, "data-a=1>C") && findtext(row, "data-a=2>M"), "Missing datum edit actions")
	TEST_ASSERT(!findtext(row, "title="), "Edit tooltips must not add per-row HTML")
	TEST_ASSERT(!findtext(row, "admin_token="), "Edit links should share the window's token")

	TEST_ASSERT_EQUAL(VV_LIST_PAGE_SIZE, 1000, "Unexpected VV page size")
	var/url = "byond://?_src_=vars;admin_token=test;dmlist_origin_ref=ref;dmlist_varname=contents"
	var/list/page = vv_list_page(url, 1523, 1, FALSE, TRUE)
	TEST_ASSERT(findtext(page["html"], "Page 1 of 2 (1-1000 of 1523)") && findtext(page["html"], "[url];vv_show_all=1'>\[Show All\]"), "Missing range or Show All")
	page = vv_list_page(url, 1523, 2, FALSE, TRUE)
	TEST_ASSERT(findtext(page["html"], "Page 2 of 2 (1001-1523 of 1523)") && page["first"] == 1001 && page["last"] == 1523, "Incorrect final page")
	page = vv_list_page(url, 1523, 1, TRUE, TRUE)
	TEST_ASSERT(page["first"] == 1 && page["last"] == 1523 && page["param"] == ";vv_show_all=1", "Show All must cover the list and persist")
	TEST_ASSERT(findtext(page["html"], "Showing all 1523 entries") && findtext(page["html"], "[url];vv_page=1'>\[Paginate (1000)\]"), "Missing pagination toggle")
	page = vv_list_page(url, 10000, 5, TRUE, FALSE)
	TEST_ASSERT(page["last"] == 5000 && !findtext(page["html"], "vv_show_all") && findtext(page["html"], "[url];vv_page=9'>\[9\]"), "Non-holder should see only normal pagination")
	page = vv_list_page(url, 1000000, 500, FALSE, TRUE)
	for(var/fragment in list("[url];vv_page=1'>\[1\]", "[url];vv_page=498'>\[498\]", "<b>\[500\]</b>", "[url];vv_page=502'>\[502\]", "[url];vv_page=1000'>\[1000\]", "&hellip;", "of 1000000)"))
		TEST_ASSERT(findtext(page["html"], fragment), "Missing pagination fragment [fragment]")
	TEST_ASSERT(!findtext(page["html"], "\[497\]") && !findtext(page["html"], "\[503\]"), "Page window exceeded two neighbors")
	var/list/entries = new/list(VV_LIST_PAGE_SIZE)
	entries[special_text] = 0
	row = debug_variable(VV_LIST_PAGE_SIZE + 1, entries[special_text], 0, entries)
	TEST_ASSERT(findtext(row, "data-v='[VV_LIST_PAGE_SIZE + 1]'") && findtext(row, "data-a=2>-"), "List edits must target the absolute index")
	TEST_ASSERT(!findtext(row, "title="), "Edit tooltips must not add per-row HTML")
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

	TEST_ASSERT_EQUAL(CEILING(length(entries) / VV_LIST_PAGE_SIZE, 1), 2, "First entry of second page")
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
	TEST_ASSERT(findtextEx(list_script, "Remove this entry from the list."), "Missing list removal tooltip")
	TEST_ASSERT(findtextEx(datum_script, "Mass modify: changes this variable for all objects of this type."), "Missing mass modify tooltip")
	for(var/script in list(list_script, datum_script))
		TEST_ASSERT(findtextEx(script, {""mouseover", prepareEdit"}), "Tooltips must use delegated edit handling")
		TEST_ASSERT(findtextEx(script, "Edit, tries to determine the variable type by itself."), "Missing edit tooltip")
		TEST_ASSERT(findtextEx(script, "Change, asks you for the var type first."), "Missing change tooltip")
		TEST_ASSERT(findtextEx(script, {""mousedown", prepareEdit"}) && findtextEx(script, {""click", prepareEdit"}), "Both events must use the same guard")
		TEST_ASSERT(findtextEx(script, {"action !== "0" && action !== "1" && action !== "2""}), "Invalid edit actions must be rejected")
		TEST_ASSERT(findtextEx(script, "!key || !validKey.test(key)"), "Missing or invalid edit keys must be rejected")
	TEST_ASSERT(findtextEx(list_script, "/^\[0-9]+$/"), "List edit keys must contain only digits")
	TEST_ASSERT(findtextEx(datum_script, "/^\[A-Za-z0-9_]+$/"), "Datum edit keys must contain only identifier characters")

	var/html = "[list_script]<a href='byond://?[HrefToken(TRUE)];admin_token=[admin_token]'>[viewer_token]</a>"
	var/stripped = vv_strip_tokens(html, admin_token, viewer_token)
	TEST_ASSERT(findtextEx(stripped, {"var VV_TOKEN = "";"}) && findtextEx(stripped, "<a href="), "Expected a token-free VV window")
	TEST_ASSERT(!findtext(stripped, admin_token) && !findtext(stripped, viewer_token) && !findtext(stripped, GLOB.href_token), "VV exposed an admin token")

/datum/unit_test/view_variables_summary/Run()
	var/datum/preference/toggle/preference = GLOB.preference_entries[/datum/preference/toggle/vv_summary_expanded]
	TEST_ASSERT_EQUAL(preference.default_value, FALSE, "VV summaries should start collapsed")
	TEST_ASSERT_EQUAL(preference.preference_type, PREFERENCE_PLAYER, "VV summary expansion should be a player preference")

	var/mob/living/carbon/human/subject = allocate(/mob/living/carbon/human/consistent)
	subject.name = {"<script>"<div id="vars"><a data-a="1">"}
	var/html = subject.get_vv_grand_summary()
	TEST_ASSERT(findtext(html, "<details><summary>Summary</summary>") == 1 && findtext(html, "</ul></details>"), "Missing collapsed summary")
	TEST_ASSERT_EQUAL(subject.get_vv_grand_summary(TRUE), replacetext(html, "<details>", "<details open>"), "Expanding the summary should only add the open attribute")
	TEST_ASSERT(findtext(html, html_encode({"<script>"<div"})) && findtext(html, "STAM"), "Missing escaped name or damage")
	for(var/unsafe in list("<a", "id=", "data-a=", "<script", "<div", "admin_token", "\""))
		TEST_ASSERT(!findtext(html, unsafe), "Unsafe summary fragment [unsafe]")
	subject.name = html_encode("<already encoded>")
	TEST_ASSERT(findtext(subject.get_vv_grand_summary(), html_encode("<already encoded>")), "Double-encoded name")

	TEST_ASSERT(findtext(subject.vv_get_var("transform", VV_TRANSFORM_CONTROLS), "rot_ccw"), "Mob VV lost transform controls")
	subject.atom_integrity = null
	TEST_ASSERT(!findtext(subject.get_vv_grand_summary(), "Integrity:"), "Missing integrity must be omitted")
	var/obj/item/card/id/card = allocate(/obj/item/card/id)
	card.access = list(ACCESS_SECURITY)
	card.req_one_access = list(ACCESS_BRIG)
	html = card.get_vv_grand_summary()
	TEST_ASSERT(findtext(html, "Security ([ACCESS_SECURITY])") && findtext(html, "Access (any): [get_access_desc(ACCESS_BRIG)]"), "Missing access descriptions")
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock)
	door.locked = TRUE
	door.req_access = list(ACCESS_SECURITY)
	html = door.get_vv_grand_summary()
	TEST_ASSERT(findtext(html, "Bolted: yes") && findtext(html, "Access (all): Security"), "Airlock missing bolts or required access")
	var/obj/item/xenoartifact/artifact = allocate(/obj/item/xenoartifact/tutorial)
	html = artifact.get_vv_grand_summary()
	TEST_ASSERT(findtext(html, "Triggers") && findtext(html, "Major traits") && findtext(html, "Bestialized") && findtext(html, "Potential discovery points"), "Missing artifact traits")
	var/obj/item/xenoartifact/bare = allocate(/obj/item/xenoartifact/no_traits)
	TEST_ASSERT(findtext(bare.get_vv_grand_summary(), "no trait component"), "Missing bare artifact fallback")

	var/obj/item/pen/pen = allocate(/obj/item/pen)
	pen.add_hiddenprint_list(list("<key>" = "<value>"))
	html = pen.get_vv_grand_summary()
	TEST_ASSERT(findtext(html, html_encode("<key>")) && findtext(html, html_encode("<value>")), "Unsafe hidden prints")
	QDEL_NULL(pen.forensics)
	pen.fingerprintslast = "last_toucher"
	TEST_ASSERT(findtext(pen.get_vv_grand_summary(), "last_toucher"), "Lost fingerprint after forensics cleanup")

	var/datum/status_effect/caltropped/timed = subject.apply_status_effect(/datum/status_effect/caltropped)
	TEST_ASSERT(findtext(timed.get_vv_grand_summary(), "Time left: [DisplayTimeText(1 SECONDS)]"), "Timed effect should show its remaining second")

	var/datum/status_effect/offering/offer = new(list(subject, pen))
	if(!QDELETED(offer))
		qdel(offer)
	TEST_ASSERT(findtext(offer.get_vv_grand_summary(), "nobody"), "Offering without takers")
	qdel(subject)
	TEST_ASSERT(findtext(subject.get_vv_grand_summary(), "STAM"), "Missing qdeleted human summary")

	var/turf/open/floor_tile = run_loc_floor_bottom_left
	var/obj/movable_target = allocate(/obj, floor_tile)
	var/location_row = vv_render_location(movable_target, TRUE, TRUE)
	for(var/axis in list("x", "y", "z"))
		TEST_ASSERT(findtext(location_row, ";axis=[axis]'>[floor_tile.vars[axis]]</a>") && findtext(location_row, ";axis=[axis];delta=-1'>\[-\]</a>") && findtext(location_row, ";axis=[axis];delta=1'>\[+\]</a>"), "Missing [axis] location controls")
	TEST_ASSERT(findtext(location_row, ";get=1'>\[Get\]</a>") && findtext(location_row, "adminplayerobservecoodjump"), "Missing Get or area jump")
	TEST_ASSERT(!findtext(vv_render_location(floor_tile, TRUE, TRUE), VV_HK_MOVE), "Turf cannot be moved")
	TEST_ASSERT(!findtext(vv_render_location(movable_target, FALSE, TRUE), VV_HK_MOVE), "Movement requires varedit")
	var/datum/gas_mixture/turf/saved_air = floor_tile.air
	TEST_ASSERT(findtext(floor_tile.get_vv_grand_summary(), "Turf atmosphere"), "Missing turf air")
	floor_tile.air = null
	html = floor_tile.get_vv_grand_summary()
	floor_tile.air = saved_air
	TEST_ASSERT(findtext(html, "Integrity") && !findtext(html, "Turf atmosphere"), "Invalid airless turf summary")

	var/datum/gas_mixture/mixture = allocate(/datum/gas_mixture)
	mixture.assert_gas(/datum/gas/oxygen)
	TEST_ASSERT_EQUAL(mixture.total_moles(), 0, "Asserting oxygen should not add any moles")
	TEST_ASSERT(findtext(mixture.get_vv_grand_summary(), "0 mol (0%)"), "Asserted empty gas did not render")
	mixture.moles[/datum/gas/oxygen] = 1
	TEST_ASSERT(findtext(mixture.get_vv_grand_summary(), "Oxygen: 1 mol (100%)"), "Incorrect gas name or concentration")

	var/obj/item/radio/headset/headset_cent/headset = allocate(/obj/item/radio/headset/headset_cent)
	QDEL_NULL(headset.keyslot)
	QDEL_NULL(headset.keyslot2)
	headset.keyslot = initial(headset.keyslot)
	headset.keyslot2 = initial(headset.keyslot2)
	TEST_ASSERT(length(headset.get_vv_summary_data()), "Headset with default key paths should still have a summary")

	var/obj/machinery/machine = allocate(/obj/machinery)
	var/datum/stock_part/part = GLOB.stock_part_datums[/datum/stock_part/capacitor/adv]
	LAZYADD(machine.component_parts, part)
	TEST_ASSERT(findtext(machine.get_vv_grand_summary(), part.name()), "Missing stock part in machine summary")
	TEST_ASSERT("[part.name()] (Tier: [part.tier])" in part.get_vv_summary_data(), "Missing stock part tier")

	for(var/datum/controller/subsystem/subsystem as anything in Master.subsystems)
		TEST_ASSERT(findtext(subsystem.get_vv_grand_summary(), "Queue"), "Missing queue for [subsystem.type]")
