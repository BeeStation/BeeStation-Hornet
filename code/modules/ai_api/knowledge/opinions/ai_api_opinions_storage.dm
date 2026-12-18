// Saving and loading the opinions, so the AI remembers people between rounds like it remembers its memories.

/// Writes the store to its file. Does nothing for a store without a path.
/datum/ai_api_opinions/proc/save()
	if(IsAdminAdvancedProcCall() || !save_path)
		return
	var/list/people = list()
	for(var/stored in scores)
		people[stored] = list("score" = scores[stored], "reasons" = reasons[stored])
	fdel(save_path)
	rustg_file_write(json_encode(list("version" = AI_API_OPINIONS_VERSION, "people" = people)), save_path)

/// Replaces the content with the saved file. Every value is checked again, so a damaged file cannot do harm.
/datum/ai_api_opinions/proc/load()
	if(IsAdminAdvancedProcCall() || !save_path || !fexists(save_path))
		return
	var/list/data = read_file_data()
	if(!islist(data) || !islist(data["people"]))
		return
	scores = list()
	reasons = list()
	var/list/people = data["people"]
	for(var/raw_name in people)
		if(length(scores) >= AI_API_OPINION_MAX_PEOPLE)
			break
		load_person(raw_name, people[raw_name])

/// Adds one person from the file.
/datum/ai_api_opinions/proc/load_person(raw_name, list/entry)
	var/name = ai_api_opinion_clean_text(raw_name, AI_API_OPINION_MAX_NAME_LENGTH)
	if(!length(name) || !islist(entry) || !isnum(entry["score"]) || scores[name])
		return
	scores[name] = clamp(round(entry["score"]), AI_API_OPINION_MIN, AI_API_OPINION_MAX)
	reasons[name] = list()
	var/list/saved_reasons = entry["reasons"]
	if(!islist(saved_reasons))
		return
	for(var/list/saved in saved_reasons)
		if(length(saved) != 2 || !isnum(saved[1]))
			continue
		var/text = ai_api_opinion_clean_text(saved[2], AI_API_OPINION_MAX_REASON_LENGTH)
		if(length(text))
			reasons[name] += list(list(saved[1], text))
	var/list/kept = reasons[name]
	while(length(kept) > AI_API_OPINION_MAX_REASONS)
		kept.Cut(1, 2)

/// Returns the decoded content of the file, or null if it is not valid JSON.
/datum/ai_api_opinions/proc/read_file_data()
	try
		return json_decode(file2text(save_path))
	catch
		return null
