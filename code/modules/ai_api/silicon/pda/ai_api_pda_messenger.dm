/**
 * The silicon's messenger app and the people it can reach.
 *
 * The AI and the cyborgs carry the game's integrated tablet (modularInterface). Everything here only reads the game's own
 * lists, so a silicon reaches exactly the devices the messenger app shows a player.
 */

/// Returns the messenger app stored on the tablet, or null if there is none.
/proc/ai_api_get_tablet_messenger(obj/item/modular_computer/tablet)
	if(QDELETED(tablet))
		return null
	var/obj/item/computer_hardware/hard_drive/drive = tablet.all_components[MC_HDD]
	if(!drive)
		return null
	for(var/datum/computer_file/program/messenger/app in drive.stored_files)
		return app
	return null

/// Returns the messenger app on the silicon's integrated tablet, or null if there is none.
/proc/ai_api_get_messenger(mob/living/silicon/silicon)
	return ai_api_get_tablet_messenger(silicon.modularInterface)

/**
 * Returns the silicon's messenger app, installing it if the tablet has none.
 *
 * Cyborg tablets come without a messenger, so nobody could write to a Claude cyborg. Returns null if the tablet cannot hold it.
 */
/proc/ai_api_ensure_messenger(mob/living/silicon/silicon)
	var/datum/computer_file/program/messenger/app = ai_api_get_messenger(silicon)
	if(app || QDELETED(silicon.modularInterface))
		return app
	var/obj/item/computer_hardware/hard_drive/drive = silicon.modularInterface.all_components[MC_HDD]
	if(!drive)
		return null
	app = new /datum/computer_file/program/messenger(drive)
	app.is_silicon = TRUE
	if(!drive.store_file(app))
		qdel(app)
		return null
	return app

/// Returns how a device is named in the messenger list: its owner's name and job, as the game's own list shows it.
/proc/ai_api_pda_label(obj/item/modular_computer/tablet)
	return ai_api_display_name("[tablet.saved_identification] ([tablet.saved_job])")

/// Returns an assoc list of label to device for every device the messenger app can write to, not counting its own.
/proc/ai_api_pda_targets(datum/computer_file/program/messenger/app)
	var/list/targets = list()
	for(var/obj/item/modular_computer/tablet in GetViewableDevices())
		if(tablet == app.computer)
			continue
		var/label = ai_api_pda_label(tablet)
		if(!targets[label])
			targets[label] = tablet
	return targets

/// Returns the labels that the query names, as ai_api_match_names() reads it: the exact label, else the labels it starts.
/proc/ai_api_pda_match_labels(list/targets, query)
	return ai_api_match_names(assoc_to_keys(targets), query)

/// Returns the labels as a list for an error: the first few, then how many more there are.
/proc/ai_api_pda_describe_labels(list/labels)
	if(!length(labels))
		return "nobody"
	var/list/shown = labels.Copy(1, min(length(labels), AI_API_PDA_LIST_MAX_NAMES) + 1)
	var/more = length(labels) - length(shown)
	return "[shown.Join("; ")][more > 0 ? "; and [more] more" : ""]"

/// Returns why the device cannot be written to, or null if it can: its owner turned receiving off.
/proc/ai_api_pda_get_receiving_problem(obj/item/modular_computer/tablet)
	var/datum/computer_file/program/messenger/app = ai_api_get_tablet_messenger(tablet)
	if(!app || !app.sending_and_receiving)
		return "[ai_api_pda_label(tablet)] has messages turned off, so nothing can be sent to them. Use the radio or find them instead."
	return null
