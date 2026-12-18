// Tools the models never used in the playtests. The request carries a one-line description and no parameter notes for
// them; calling one without its required arguments fails, and the error carries the full usage (see get_usage_line()),
// so the model learns the format and succeeds on its second call. A tool with no required parameter is never compacted,
// because an empty call would then run it.

/// Returns tool name to the short description sent in place of the full one.
/proc/ai_api_get_compact_descriptions()
	var/static/list/descriptions = list(
		"person_opinion" = "Read or change your feelings about people.",
		"search_game_data" = "Out-of-character: search game items, machines, reagents, jobs by name.",
		"get_game_data" = "Out-of-character: stats of one typepath from search_game_data.",
		"bot_command" = "Order a bot from bot_list.",
		"firelock_control" = "Open or close a firelock in view.",
		"cyborg_firelock_control" = "Open or close a firelock you can see.",
		"cyborg_click" = "Click an adjacent machine with your empty hand.",
		"cyborg_drag_to" = "Drag a creature or object to a destination.",
		"cyborg_flee" = "Run away from a threat you can see.",
		"cyborg_carry" = "Pick up a person next to you onto your back.",
		"cyborg_select_tool" = "Equip a module item by name.",
		"cyborg_follow" = "Follow a creature you can see.",
		"cyborg_use_tool_on" = "Use your active item on something you can see.",
		"cyborg_use_on_all" = "Use your active item on each visible thing with a name.",
		"cyborg_pull" = "Walk up to a creature or object and pull it.",
		"cyborg_set_item_option" = "Choose an option of your active item.",
		"cyborg_deconstruct" = "Deconstruct a structure next to you with the RCD.",
		"cyborg_list_surgeries" = "List surgeries you could start on a creature next to you.",
		"cyborg_start_surgery" = "Start a surgery on a creature next to you.",
		"cyborg_door_control" = "Open, close, bolt or shock airlocks you can see.",
		"cyborg_interface_action" = "Press a button or set a value in an interface.",
		"cyborg_wires" = "Work on the wires of a machine next to you.",
		"cyborg_pipe_vents" = "List the vents and scrubbers on a pipe network.",
		"pipe_network" = "Map the pipe networks around a device or pipe.",
		"pipe_trace" = "Trace an atmos device through its ports.",
		"pipe_vents" = "List the vents and scrubbers on a pipe network.",
		"power_trace" = "Trace the power net of a machine or cable.",
		"cyborg_power_trace" = "Trace the power net of a machine or cable.",
		"listen_intercom" = "Listen through an intercom in view, or stop.",
		"request_mentor_help" = "Out-of-character: ask a mentor how the game works.",
		"request_admin_help" = "Out-of-character: contact admins about a real problem.",
	)
	return descriptions

/// Returns the schema without the description of any property. The API still validates against types, enums and required names.
/proc/ai_api_strip_property_descriptions(list/schema)
	var/list/stripped = schema.Copy()
	var/list/properties = schema["properties"]
	if(!islist(properties))
		return stripped
	var/list/bare = list()
	for(var/property_name in properties)
		var/list/property = properties[property_name]
		property = islist(property) ? property.Copy() : property
		if(islist(property))
			property -= "description"
		bare[property_name] = property
	stripped["properties"] = bare
	return stripped

/// Returns the short description of the tool if it is compacted, else null. Only tools with a required parameter are.
/datum/ai_api_tool/proc/get_compact_description()
	if(!islist(input_schema) || !length(input_schema["required"]))
		return null
	return ai_api_get_compact_descriptions()[name]

/// Returns the full usage of a compacted tool: every parameter with its type, meaning and limits, then the full description.
/datum/ai_api_tool/proc/get_full_usage_line()
	var/list/properties = input_schema["properties"]
	var/list/required = input_schema["required"]
	var/list/arguments = list()
	for(var/argument_name in properties)
		var/list/property = properties[argument_name]
		if(!islist(property))
			continue
		var/type_text = islist(property["enum"]) ? jointext(property["enum"], "|") : "[property["type"]]"
		var/limits = ""
		if(!isnull(property["minimum"]))
			limits = " ([property["minimum"]] to [property["maximum"]])"
		else if(property["maxLength"])
			limits = " (up to [property["maxLength"]] characters)"
		arguments += "[argument_name]: [type_text][limits][(argument_name in required) ? ", required" : ""] - [property["description"] || "no notes"]"
	return copytext("Usage: [name]([arguments.Join("; ")]). [description]", 1, AI_API_COMPACT_USAGE_MAX_LENGTH + 1)
