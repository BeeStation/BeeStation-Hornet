/// One document the model can read with read_skill. Made by the skill library at init and never changed.
/datum/ai_api_skill
	/// Unique snake_case name. The model passes this to read_skill.
	var/name
	/// One line saying when to read the skill. Shown in the system prompt.
	var/description
	/// The document text, without the header.
	var/body

/datum/ai_api_skill/New(name, description, body)
	. = ..()
	src.name = name
	src.description = description
	src.body = body
