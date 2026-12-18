/// Beta header that allows system messages inside the conversation, used to offer and withdraw deferred tools.
#define AI_API_BETA_INLINE_TOOLS "inline-tools-2026-09-15"
/// Models that accept deferred tools and mid-conversation tool changes. Any other model gets every tool, always offered.
#define AI_API_INLINE_TOOL_MODELS list(AI_API_MODEL_SONNET, AI_API_MODEL_HAIKU)
/// Group labels of tools that are only offered in some roles. The label names the group in the "tools changed" text.
#define AI_API_TOOL_GROUP_MALF "malf"
#define AI_API_TOOL_GROUP_MODEL_CHOICE "model choice"
#define AI_API_TOOL_GROUP_WORK "work"
#define AI_API_TOOL_GROUP_SURGERY "surgery"
#define AI_API_TOOL_GROUP_BUILD "building"
#define AI_API_TOOL_GROUP_DECONSTRUCT "deconstruction"
#define AI_API_TOOL_GROUP_WIRES "wire"
/// Longest tool name echoed back when a call names a tool the brain does not offer.
#define AI_API_TOOL_NAME_ECHO_LENGTH 40
/// Longest usage text a compacted tool returns with an error. It has to hold every parameter and its meaning.
#define AI_API_COMPACT_USAGE_MAX_LENGTH 1500
/// Words in a 400 error that mean the API refused deferred tools or tool offers.
#define AI_API_INLINE_TOOL_ERROR_WORDS list("tool_reference", "tool_addition", "tool_removal", "defer_loading", "inline-tools", "system message", "role", "cache_control")
/// What the owner and admins are told when the API refuses inline tool changes.
#define AI_API_INLINE_TOOL_REFUSED_TEXT "AI API: inline tool changes refused by the API; using plain tools."
/// Tool groups the model can switch on itself with more_tools.
#define AI_API_TOOL_GROUP_HOLOPAD "holopad"
#define AI_API_TOOL_GROUP_RECORDS "records"
#define AI_API_TOOL_GROUP_SURVEILLANCE "surveillance"
#define AI_API_TOOL_GROUP_APPEARANCE "appearance"
#define AI_API_TOOL_GROUP_STATION "station"
#define AI_API_TOOL_GROUP_REFERENCE "reference"
/// HTTP status of a request the API rejected.
#define AI_API_HTTP_BAD_REQUEST 400
