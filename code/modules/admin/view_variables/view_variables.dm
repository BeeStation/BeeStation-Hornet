#define ICON_STATE_CHECKED 1 /// this dmi is checked. We don't check this one anymore.
#define ICON_STATE_NULL 2 /// this dmi has null-named icon_state, allowing it to show a sprite on vv editor.

// defines of hints for how a proc should build output data
#define STYLE_DATUM (1)
#define STYLE_APPEARANCE (2)
#define STYLE_READ_ONLY_LIST (3)
#define STYLE_LIST (4)
#define STYLE_SPECIAL_LIST (5)

/client/proc/debug_variables(datum/thing in world)
	set category = "Debug"
	set name = "View Variables"
	vv_show_variables(thing)

/// Keep the admin verb single-argument so it never prompts for a page.
/client/proc/vv_show_variables(datum/thing, vv_page = 1, vv_show_all = FALSE, show_wire_tester = TRUE)
	var/static/cookieoffset = rand(1, 9999) //to force cookies to reset after the round.

	// Consume the shared carrier before asset delivery or any other possible yield.
	var/static/datum/vv_ghost/vv_spectre = new()
	var/special_origin
	var/special_name
	var/special_list_secure_level
	if(thing == GLOB.vv_ghost)
		if(GLOB.vv_ghost.dmlist_origin_ref)
			thing = vv_spectre.deliver_special()
			special_origin = vv_spectre.dmlist_origin_ref
			special_name = vv_spectre.dmlist_varname
			vv_spectre.reset()
			special_list_secure_level = GLOB.vv_special_lists[special_name]
			if(!thing || !special_list_secure_level || special_list_secure_level == VV_LIST_PROTECTED)
				return
		else if(GLOB.vv_ghost.list_holder)
			thing = vv_spectre.deliver_list()
		else
			return

	if(!usr?.client?.holder) //This is usr because admins can call the proc on other clients, even if they're not admins, to show them VVs.
		to_chat(usr, span_danger("You need to be an administrator to access this."))
		return

	if(!thing)
		return

	// HrefToken() follows usr, who can differ from the client receiving the window.
	var/admin_token = RawHrefToken()
	var/viewer_token = holder?.href_token
	var/datum/asset/asset_cache_datum = get_asset_datum(/datum/asset/simple/vv)
	asset_cache_datum.send(src)

	// Prepares often-used-values into variables
	var/isappearance = isappearance(thing) // TG has a version of handling /appearance stuff, by mirroring the appearance. Our version is accessing /appearance directly. Just be noted.
	var/islist = islist(thing) || special_list_secure_level // dm internal special list isn't detectable by 'islist()', but having 'secure_level' means it's detected

	if(!islist && !isdatum(thing) && !isappearance)
		return
	if(isappearance && !GLOB.mirage_appearance)
		return

	// A detached filter snapshot has a different, short-lived ref on every refresh.
	var/refid = special_name == "filter_data" ? "[special_origin].filter_data" : REF(thing)

	// Prepares '/fake_type' for better readibility.
	var/type = \
		isappearance ? "/appearance" \
		: special_name ? "/special_list ([special_name])" \
		: islist ? /list \
		: thing.type

	// special_list flag
	var/read_only_special_list = (special_list_secure_level && (special_list_secure_level <= VV_LIST_READ_ONLY))

	// Hints how this debug proc will write output data
	var/debug_output_style = \
		isappearance ? STYLE_APPEARANCE \
		: read_only_special_list ? STYLE_READ_ONLY_LIST \
		: special_list_secure_level ? STYLE_SPECIAL_LIST \
		: islist ? STYLE_LIST \
		: STYLE_DATUM


	// ------------------------------------------------------
	// ------------    Building output data   ---------------
	// ------------------------------------------------------

	// Builds text: basic info
	var/title = "[thing] ([refid]) = [type]"
	var/formatted_type = replacetext("[type]", "/", "<wbr>/")
	var/ref_line = special_name == "filter_data" ? "Read-only snapshot" : "@[copytext(refid, 2, -1)]" // get rid of the brackets, add a @ prefix for copy pasting in asay

	var/list/header
	var/summary
	switch(debug_output_style)
		if(STYLE_DATUM)
			header = thing.vv_get_header()
			if(holder)
				try
					var/summary_open = prefs?.read_player_preference(/datum/preference/toggle/vv_summary_expanded)
					summary = thing.get_vv_grand_summary(summary_open, src)
				catch(var/exception/error)
					log_runtime("Failed to build VV summary for [type]: [error]")
		if(STYLE_APPEARANCE)
			header = GLOB.mirage_appearance.header(thing)
		if(STYLE_LIST, STYLE_SPECIAL_LIST, STYLE_READ_ONLY_LIST)
			header = list("<b>/list</b>")

	// Builds text: tells if a datum we're editing has some flags
	var/marked_line
	var/tagged_line
	if(holder)
		if(holder.marked_datum && holder.marked_datum == thing)
			marked_line = VV_MSG_MARKED
		if(LAZYFIND(holder.tagged_datums, thing))
			var/tag_index = LAZYFIND(holder.tagged_datums, thing)
			tagged_line = VV_MSG_TAGGED(tag_index)

	var/varedited_line
	var/deleted_line
	if(!islist && !isappearance)
		if(thing.datum_flags & DF_VAR_EDITED)
			varedited_line = VV_MSG_EDITED
		if(thing.gc_destroyed)
			deleted_line = VV_MSG_DELETED


	// ------------------------------------------------------
	// Builds icon info: shows icon image on vv window
	var/icon/sprite
	var/no_icon = FALSE

	if(isatom(thing))
		sprite = getFlatIcon(thing)
		if(!sprite)
			no_icon = TRUE

	else if(isimage(thing) || isappearance)
		// icon_state=null shows first image even if dmi has no icon_state for null name.
		// This list remembers which dmi has null icon_state, to determine if icon_state=null should display a sprite
		// (NOTE: icon_state="" is correct, but saying null is obvious)
		var/static/list/dmi_nullstate_checklist = list()

		var/image/image_object = thing
		var/icon_filename_text = "[image_object.icon]" // "icon(null)" type can exist. textifying filters it.
		if(icon_filename_text)
			if(image_object.icon_state)
				sprite = icon(image_object.icon, image_object.icon_state)

			else // it means: icon_state=""
				if(!dmi_nullstate_checklist[icon_filename_text])
					dmi_nullstate_checklist[icon_filename_text] = ICON_STATE_CHECKED
					if(icon_exists(image_object.icon, ""))
						// this dmi has nullstate. We'll allow "icon_state=null" to show image.
						dmi_nullstate_checklist[icon_filename_text] = ICON_STATE_NULL

				if(dmi_nullstate_checklist[icon_filename_text] == ICON_STATE_NULL)
					sprite = icon(image_object.icon, image_object.icon_state)

	var/sprite_hash
	var/sprite_text
	if(sprite)
		sprite_hash = md5(sprite)
		src << browse_rsc(sprite, "vv[sprite_hash].png")
		sprite_text = no_icon ? "\[NO ICON\]" : "<img src='vv[sprite_hash].png'></td><td>"


	// ------------------------------------------------------
	// Builds dropdown-options
	var/list/dropdown_options
	switch(debug_output_style)
		if(STYLE_DATUM)
			dropdown_options = thing.vv_get_dropdown()
		if(STYLE_APPEARANCE)
			dropdown_options = GLOB.mirage_appearance.dropdown(thing)
		if(STYLE_READ_ONLY_LIST)
			dropdown_options = list(
				"---",
				"Show VV To Player" = VV_HREF_SPECIAL_MENU(special_origin, VV_HK_EXPOSE, special_name),
				"---"
			)
		if(STYLE_SPECIAL_LIST)
			dropdown_options = list(
				"---",
				"Add Item" = VV_HREF_SPECIAL_MENU(special_origin, VV_HK_LIST_ADD, special_name),
				"Remove Nulls" = VV_HREF_SPECIAL_MENU(special_origin, VV_HK_LIST_ERASE_NULLS, special_name),
				"Show VV To Player" = VV_HREF_SPECIAL_MENU(special_origin, VV_HK_EXPOSE, special_name),
				"---"
			)
		if(STYLE_LIST)
			dropdown_options = list(
				"---",
				"Add Item" = VV_HREF_TARGETREF_INTERNAL(refid, VV_HK_LIST_ADD),
				"Remove Nulls" = VV_HREF_TARGETREF_INTERNAL(refid, VV_HK_LIST_ERASE_NULLS),
				"Remove Dupes" = VV_HREF_TARGETREF_INTERNAL(refid, VV_HK_LIST_ERASE_DUPES),
				"Set len" = VV_HREF_TARGETREF_INTERNAL(refid, VV_HK_LIST_SET_LENGTH),
				"Shuffle" = VV_HREF_TARGETREF_INTERNAL(refid, VV_HK_LIST_SHUFFLE),
				"Show VV To Player" = VV_HREF_TARGETREF_INTERNAL(refid, VV_HK_EXPOSE),
				"---"
			)
	sleep(1 TICKS)

	var/list/variable_html = list()
	var/page_param
	var/display_flags = NONE
	if(holder && usr?.client == src)
		display_flags |= VV_PREVIEWS
		if(check_rights_for(src, R_ADMIN))
			display_flags |= VV_ADMIN_LINKS
	var/pagination
	var/first_index = 1
	var/special_params = special_name ? "dmlist_origin_ref=[special_origin];dmlist_varname=[special_name]" : null
	var/refresh_url = "byond://?_src_=vars;[HrefToken()];[special_params || "Vars=[refid]"]"
	switch(debug_output_style)
		if(STYLE_DATUM)
			// DM declares names per type. Only cache names, never values or access decisions.
			var/static/list/sorted_names_by_type = list()
			var/list/var_names = sorted_names_by_type[type]
			if(!var_names)
				var_names = list()
				for(var/var_name in thing.vars)
					var_names += var_name
				var_names = sort_list(var_names)
				sorted_names_by_type[type] = var_names
			var/controls = display_flags
			if(holder && usr?.client == src && isatom(thing) && check_rights_for(src, R_VAREDIT))
				controls |= VV_TRANSFORM_CONTROLS
				if(check_rights_for(src, R_ADMIN | R_DEBUG))
					controls |= VV_APPEARANCE_EDITORS
			for(var/var_name in var_names)
				if(thing.can_vv_get(var_name))
					variable_html += thing.vv_get_var(var_name, controls)
		if(STYLE_APPEARANCE)
			for(var/var_name in GLOB.mirage_appearance.get_var_names())
				variable_html += GLOB.mirage_appearance.render_row(thing, var_name)
		if(STYLE_LIST, STYLE_SPECIAL_LIST, STYLE_READ_ONLY_LIST)
			var/list/list_value = thing
			if(vv_show_all && holder && length(list_value) > VV_LIST_CONFIRM_SIZE)
				if(!vv_confirm("This list has [num2text(length(list_value), 12)] entries. Showing all at once may freeze your VV window. Continue?", "Show All"))
					return
				if(!holder || usr?.client != src)
					return
			var/list/page = vv_list_page(refresh_url, length(list_value), vv_page, vv_show_all, !!holder)
			first_index = page["first"]
			page_param = page["param"]
			pagination = page["html"]

			for(var/idx in 1 to length(dropdown_options))
				var/assoc_key = dropdown_options[idx]
				var/assoc_val = dropdown_options[assoc_key]
				var/href_string = assoc_val ? "value='[assoc_val][page_param]'" : null
				dropdown_options[idx] = "<option [href_string]>[assoc_key]</option>"

			var/list_flags = display_flags | (special_name ? VV_SPECIAL_LIST_ENTRY : NONE)
			if(read_only_special_list)
				list_flags |= VV_READ_ONLY
			var/is_normal_list = IS_NORMAL_LIST(list_value)
			var/last_index = page["last"]
			for(var/i in first_index to last_index)
				var/key = list_value[i]
				var/value
				if(is_normal_list && IS_VALID_ASSOC_KEY(key))
					value = list_value[key]
				variable_html += debug_variable(i, value, 0, list_value, display_flags = list_flags)

	var/edit_target = special_params || "[VV_HK_TARGET]=[refid]"
	// Builds html text - finalization
	var/html = {"
<!DOCTYPE html>
<html>
	<head>
		<meta http-equiv='Content-Type' content='text/html; charset=UTF-8'>
		<title>[html_encode(title)]</title>
		<link rel="stylesheet" type="text/css" href="[SSassets.transport.get_asset_url("view_variables.css")]">
	</head>
	<body onload='selectTextField()' onkeydown='return handle_keydown(event)'>
		<script type="text/javascript">
			// onload
			function selectTextField() {
				var filter_text = document.getElementById('filter');
				filter_text.focus();
				filter_text.select();
				[summary ? vv_summary_script("[refid][cookieoffset]summary") : ""]
				var lastsearch = getCookie("[refid][cookieoffset]search");
				if (lastsearch) {
					try {
						filter_text.value = decodeURIComponent(lastsearch);
					} catch (err) {
						filter_text.value = lastsearch;
					}
					updateSearch();
				}
			}
			function getCookie(cname) {
				var name = cname + "=";
				var ca = document.cookie.split(';');
				for(var i=0; i<ca.length; i++) {
					var c = ca\[i];
					while (c.charAt(0) == ' ') c = c.substring(1,c.length);
					if (c.indexOf(name) == 0) return c.substring(name.length,c.length);
				}
				return "";
			}

			// main search functionality
			var last_filter = "";
			var search_timer;
			function filterRow(row, filter) {
				if (filter && row.searchText === undefined) {
					row.searchText = row.textContent.toLowerCase();
				}
				row.classList.toggle("hidden", !!filter && row.searchText.indexOf(filter) === -1);
			}
			function updateSearch() {
				clearTimeout(search_timer);
				var filter = document.getElementById('filter').value.toLowerCase();
				if (filter === last_filter) return;
				var rows = document.getElementById("vars").children;
				for (var i = 0; i < rows.length; i++) {
					filterRow(rows\[i], filter);
				}
				last_filter = filter;
				document.cookie="[refid][cookieoffset]search="+encodeURIComponent(filter);
			}
			function queueSearch(event) {
				clearTimeout(search_timer);
				if (!event.target.value || event.keyCode === 13) {
					updateSearch();
				} else {
					search_timer = setTimeout(updateSearch, 100);
				}
			}

			// onkeydown
			function handle_keydown(event) {
				if(event.keyCode == 116) {  //F5 (to refresh properly)
					document.getElementById("refresh_link").click();
					event.preventDefault ? event.preventDefault() : (event.returnValue = false);
					return false;
				}
				return true;
			}

			// onchange
			function handle_dropdown(list) {
				var value = list.options\[list.selectedIndex].value;
				if (value !== "") {
					location.href = value;
				}
				list.selectedIndex = 0;
				document.getElementById('filter').focus();
			}

			// byjax
			function replace_span(what) {
				var idx = what.indexOf(':');
				var node = document.getElementById(what.substr(0, idx));
				if (!node) return;
				node.innerHTML = what.substr(idx + 1);
				var vars = document.getElementById("vars");
				while (node && node.parentNode !== vars) node = node.parentNode;
				if (node) {
					node.searchText = undefined;
					filterRow(node, last_filter);
				}
			}
		</script>
		<div align='center'>
			<table width='100%'>
				<tr>
					<td width='50%'>
						<table align='center' width='100%'>
							<tr>
								<td>
									[sprite_text]
									<div align='center'>
										[header.Join()]
									</div>
								</td>
							</tr>
						</table>
						<div align='center'>
							<b><font size='1'>[formatted_type]</font></b>
							<br><b><font size='1'>[ref_line]</font></b>
							<span id='marked'>[marked_line]</span>
							<span id='tagged'>[tagged_line]</span>
							<span id='varedited'>[varedited_line]</span>
							<span id='deleted'>[deleted_line]</span>
						</div>
					</td>
					<td width='50%'>
						<div align='center'>
							<a id='refresh_link' href='[refresh_url][page_param]'>Refresh</a>
							<form>
								<select name="file" size="1"
									onchange="handle_dropdown(this)"
									onmouseclick="this.focus()">
									<option value selected>Select option</option>
									[dropdown_options.Join()]
								</select>
							</form>
						</div>
					</td>
				</tr>
			</table>
		</div>
		[summary]
		<hr>
		<table width='100%'>
			<tr>
				<td width='20%'>
					<div align='center'>
						<b>Search:</b>[pagination && !vv_show_all ? "<br><small>This page only</small>" : ""]
					</div>
				</td>
				<td width='80%'>
					<input type='text' id='filter' name='filter_text' oninput='queueSearch(event)' onkeyup='queueSearch(event)' value='' style='width:100%;'>
				</td>
			</tr>
		</table>
		<hr>
		[pagination]
		<ol id='vars' start='[num2text(first_index, 12)]' data-target='[html_encode(edit_target)][page_param]'>
			[variable_html.Join()]
		</ol>
		[pagination]
		<div id='vv-tooltip' class='vv-tooltip'></div>
		<script type='text/javascript'>
			[vv_edit_script(islist, holder ? RawHrefToken() : "")]
		</script>
	</body>
</html>
"}

	if(!holder)
		html = vv_strip_tokens(html, admin_token, viewer_token, usr?.client?.holder?.href_token)
	src << browse(html, "window=variables[refid];size=475x650")
	if(show_wire_tester && istype(thing, /datum/wires) && usr?.client == src && holder && check_rights_for(src, R_VAREDIT))
		var/datum/wires/wire_set = thing
		wire_set.vv_show_wires(thing)

/// Empty lists still display page one.
/proc/vv_clamp_page(page, total_pages)
	return IS_FINITE(page) ? clamp(round(page), 1, max(1, total_pages)) : 1

/// Keep the bounds, refresh/edit parameters and both navigation bars in sync.
/proc/vv_list_page(refresh_url, total, page, show_all, can_show_all)
	if(total <= VV_LIST_PAGE_SIZE)
		return list("first" = 1, "last" = total)
	var/count = num2text(total, 12)
	if(show_all && can_show_all)
		var/html = "<div align='center'><b>Showing all [count] entries</b> <a class='vv-btn' data-tip='paginate' href='[refresh_url];vv_page=1'>Paginate ([VV_LIST_PAGE_SIZE])</a></div>"
		return list("first" = 1, "last" = total, "param" = ";vv_show_all=1", "html" = html)

	var/pages = CEILING(total / VV_LIST_PAGE_SIZE, 1)
	page = vv_clamp_page(page, pages)
	var/first = (page - 1) * VV_LIST_PAGE_SIZE + 1
	var/last = min(total, page * VV_LIST_PAGE_SIZE)
	var/url = "[refresh_url];vv_page="
	var/list/links = list()
	if(page > 1)
		links += "<a data-tip='first' href='[url]1'>First</a> <a data-tip='prev' href='[url][page - 1]'>Prev</a>"
	// Jump over omitted ranges so even huge lists need at most ten numbered links.
	var/start = pages <= 10 ? 1 : max(1, page - 2)
	var/end = pages <= 10 ? pages : min(pages, page + 2)
	if(start > 1)
		links += "<a data-tip='page' href='[url]1'>\[1\]</a>"
		if(start > 2)
			links += "&hellip;"
	for(var/i in start to end)
		links += i == page ? "<b>\[[i]\]</b>" : "<a data-tip='page' href='[url][i]'>\[[i]\]</a>"
	if(end < pages)
		if(end < pages - 1)
			links += "&hellip;"
		links += "<a data-tip='page' href='[url][pages]'>\[[pages]\]</a>"
	if(page < pages)
		links += "<a data-tip='next' href='[url][page + 1]'>Next</a> <a data-tip='last' href='[url][pages]'>Last</a>"
	var/indicator = "<b>Page [page] of [pages] ([num2text(first, 12)]-[num2text(last, 12)] of [count])</b>"
	if(can_show_all)
		indicator += " <a class='vv-btn' data-tip='all' href='[refresh_url];vv_show_all=1'>Show All</a>"
	var/bar = "<div align='center'>[indicator]<br>[links.Join(" ")]</div>"
	return list("first" = first, "last" = last, "param" = ";vv_page=[page]", "html" = bar)

/// Scrub the assembled window, including links from custom headers and dropdowns.
/proc/vv_strip_tokens(html, admin_token, viewer_token, current_token)
	for(var/token in list(admin_token, viewer_token, current_token, GLOB.href_token))
		if(token)
			html = replacetextEx(html, token, "")
	return html

/proc/vv_tooltip_script()
	return {"
			var tooltip = document.getElementById("vv-tooltip");
			function hideTooltip() {
				tooltip.style.display = "none";
			}
			function moveTooltip(event) {
				if (tooltip.style.display !== "block") return;
				tooltip.style.left = Math.max(0, Math.min(event.clientX + 12, window.innerWidth - tooltip.offsetWidth)) + "px";
				tooltip.style.top = Math.max(0, Math.min(event.clientY + 16, window.innerHeight - tooltip.offsetHeight)) + "px";
			}
			var tips = {
				"x-": "Move one tile west (X - 1).",
				"x+": "Move one tile east (X + 1).",
				"y-": "Move one tile south (Y - 1).",
				"y+": "Move one tile north (Y + 1).",
				"z-": "Warning: move down one Z-level after confirmation.",
				"z+": "Warning: move up one Z-level after confirmation.",
				x: "Enter a new X coordinate.",
				y: "Enter a new Y coordinate.",
				z: "Warning: enter a new Z-level and confirm the move.",
				jump: "Jump to this turf as a ghost.",
				turf: "View variables for this turf.",
				get: "Bring this target to your location.",
				vv: "View variables for this datum.",
				pp: "Open the player panel.",
				hurt: "Adjust this type of damage. Negative values heal.",
				damage: "Set the damage on this organ.",
				wire_open: "Open the wire tester.",
				wire_refresh: "Refresh wire states and indicators.",
				wire_cut: "Cut this wire.",
				wire_mend: "Mend this wire.",
				wire_pulse: "Pulse this intact wire.",
				wire_repair_all: "Mend all cut wires.",
				wire_cut_all: "Cut all intact wires after confirmation.",
				add: "Choose a reagent and how many units to add.",
				remove: "Choose a reagent and how many units to remove.",
				clear: "Remove all contents of this mixture after confirmation.",
				volume: "Set the maximum volume in units.",
				temperature: "Set the temperature in kelvin.",
				charge: "Set the current charge.",
				full: "Charge to full capacity.",
				empty: "Drain all charge.",
				capacity: "Set the maximum charge.",
				adjust: "Positive moles add gas. Negative moles subtract it, removing the gas at zero or below.",
				remove_gas: "Remove all of this gas after confirmation.",
				gas: "Choose a gas and how many moles to add.",
				react: "Run gas reactions and wake the atmosphere for processing.",
				rot_ccw: "Rotate 90 degrees counterclockwise.",
				rot_cw: "Rotate 90 degrees clockwise.",
				scale_up: "Double the current size.",
				scale_down: "Halve the current size.",
				scale_custom: "Scale by a custom factor.",
				rotate_custom: "Rotate by a custom angle in degrees.",
				flip_x: "Flip horizontally.",
				flip_y: "Flip vertically.",
				reset: "Reset the transform to the identity matrix.",
				tester: "Open the transformation matrix tester.",
				filters: "Edit appearance filters in Filteriffic.",
				color: "Open the color matrix editor.",
				log: "Preview this log file (maximum 128 KiB).",
				play: "Play a sound preview for yourself.",
				silence: "Stop the sound preview.",
				first: "Go to the first page.",
				prev: "Go to the previous page.",
				page: "Go to this page.",
				next: "Go to the next page.",
				last: "Go to the last page.",
				all: "Show every entry at once. Large lists may freeze this window.",
				paginate: "Return to pages of [VV_LIST_PAGE_SIZE] entries."
			};
			var quick = document.querySelector("body > details > ul > li#vv-quick");
			var quickTips = {};
			try {
				if (quick) quickTips = JSON.parse(quick.getAttribute("data-tips")) || {};
			} catch (err) {
				// A malformed tooltip map should not disable the other controls.
			}
			document.addEventListener("mouseover", function(event) {
				var link = event.target.closest("a");
				if (!link) return;
				var key = link.getAttribute("data-q");
				var titles = tips;
				if (key) {
					if (link.parentNode !== quick) return;
					titles = quickTips;
				} else {
					key = link.getAttribute("data-tip");
				}
				if (!key || !Object.prototype.hasOwnProperty.call(titles, key)) return;
				tooltip.textContent = titles\[key];
				tooltip.style.display = "block";
				moveTooltip(event);
			});
			document.addEventListener("mousemove", moveTooltip);
			document.addEventListener("mouseout", hideTooltip);
			window.addEventListener("scroll", hideTooltip, true);
			window.addEventListener("blur", hideTooltip);
"}

/// Validate delegated edit events before setting a tooltip or building a BYOND URL.
/proc/vv_edit_script(is_list, token)
	return {"
			var vars = document.getElementById("vars");
			var actions = \["[is_list ? VV_HK_LIST_EDIT : VV_HK_BASIC_EDIT]", "[is_list ? VV_HK_LIST_CHANGE : VV_HK_BASIC_CHANGE]", "[is_list ? VV_HK_LIST_REMOVE : VV_HK_BASIC_MASSEDIT]"];
			var editTitles = \["Edit, tries to determine the variable type by itself.", "Change, asks you for the var type first.", "[is_list ? "Remove this entry from the list." : "Mass modify: changes this variable for all objects of this type."]"];
			var VV_TOKEN = "[token]";
			var validKey = [is_list ? "/^\[0-9]+$/" : "/^\[A-Za-z0-9_]+$/"];
			[vv_tooltip_script()]
			// Prepare real hrefs on demand for context menus and middle clicks too.
			function prepareEdit(event) {
				var link = event.target;
				var row = link.parentNode;
				if (link.tagName !== "A") return;
				// Share the path between both buttons and the token across all rows.
				var soundPath = row.getAttribute("data-s");
				if (soundPath && VV_TOKEN) {
					link.href = "byond://?_src_=vars;admin_token=" + VV_TOKEN + ";[VV_HK_PLAY_SOUND]=" + encodeURIComponent(soundPath) + (link === row.lastElementChild ? ";stop=1" : "");
					return;
				}
				if (row.parentNode !== vars || !link.hasAttribute("data-a")) return;
				var action = link.getAttribute("data-a");
				var key = row.getAttribute("data-v");
				if ((action !== "0" && action !== "1" && action !== "2") || !key || !validKey.test(key)) {
					if (event.type === "mouseover") return;
					event.preventDefault();
					link.removeAttribute("href");
					return;
				}
				if (event.type === "mouseover") {
					tooltip.textContent = editTitles\[action];
					tooltip.style.display = "block";
					moveTooltip(event);
					return;
				}
				var href = "byond://?_src_=vars;admin_token=" + VV_TOKEN + ";" + actions\[action] + "=TRUE;" + vars.getAttribute("data-target") + ";[VV_HK_VARNAME]=" + key;
				link.href = href;
				if (event.type === "click") {
					event.preventDefault();
					window.location.href = href;
				}
			}
			vars.addEventListener("mouseover", prepareEdit);
			vars.addEventListener("mousedown", prepareEdit);
			vars.addEventListener("click", prepareEdit);
"}

/client/proc/vv_update_display(datum/thing, span, content)
	src << output("[span]:[content]", "variables[REF(thing)].browser:replace_span")

#undef ICON_STATE_CHECKED
#undef ICON_STATE_NULL

#undef STYLE_DATUM
#undef STYLE_APPEARANCE
#undef STYLE_READ_ONLY_LIST
#undef STYLE_LIST
#undef STYLE_SPECIAL_LIST

/proc/vv_summary_script(cookie_key)
	return {"
		var details = document.querySelector('body > details');
		if (details) {
			var key = "[cookie_key]";
			var saved = getCookie(key);
			if (saved === "1" || saved === "0") details.open = saved === "1";
			details.addEventListener("toggle", function() {
				document.cookie = key + "=" + (details.open ? "1" : "0");
			});
		}
	"}
