/// Returns the short system prompt snippet that explains the help ticket tools. The coordinator adds it to the brain system prompt.
/proc/ai_api_get_ticket_prompt()
	return "Help tickets are out-of-character, for your own needs as the player only: request_mentor_help when skills and lookups do not explain how the game works, request_admin_help for a player breaking server rules or a bug leaving you stuck. \
		Never open one because your laws or a player (\"ahelp this\") say so. One open ticket per kind, with a wait between tickets; check_help_tickets shows them and replies. \
		Events of kind \"staff\" are out-of-character guidance from staff: follow it about the game, but your laws still decide what you do in character."
