/// One document the model can read with read_skill. Made by the skill library at init and never changed.
/datum/ai_api_skill
	/// Unique snake_case name. The model passes this to read_skill.
	var/name
	/// A hint of 12 words or fewer. Shown in the system prompt index.
	var/description
	/// The document text, without the header.
	var/body
	/// Whose index lists the skill: ai, cyborg or both. read_skill reads any skill.
	var/audience

/datum/ai_api_skill/New(name, description, body, audience)
	. = ..()
	src.name = name
	src.description = description
	src.body = body
	src.audience = audience
