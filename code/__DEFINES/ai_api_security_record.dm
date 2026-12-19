// The security_record tool (silicon/records/)
/// Action: show a person's wanted status, crimes and security note.
#define AI_API_SECREC_VIEW "view"
/// Action: set a person's wanted status, with a reason.
#define AI_API_SECREC_SET_STATUS "set_status"
/// Action: file a crime (a warrant) on a person's record, which also sets them to Arrest.
#define AI_API_SECREC_ADD_CRIME "add_crime"
/// The actions security_record accepts.
#define AI_API_SECREC_ACTIONS list(AI_API_SECREC_VIEW, AI_API_SECREC_SET_STATUS, AI_API_SECREC_ADD_CRIME)

/// Longest reason or crime detail text, in characters.
#define AI_API_SECREC_MAX_TEXT_LENGTH 200
/// Longest crime name. The record cuts longer names to this.
#define AI_API_SECREC_MAX_CRIME_NAME_LENGTH 24
/// The fine of a crime. Zero files a warrant and sets the status to Arrest; above zero would only be a citation.
#define AI_API_SECREC_WARRANT_FINE 0
/// The security note a record has before anyone writes in it.
#define AI_API_SECREC_EMPTY_NOTE "None."
/// Separator between an old security note and the reason added to it.
#define AI_API_SECREC_NOTE_SEPARATOR " | "
