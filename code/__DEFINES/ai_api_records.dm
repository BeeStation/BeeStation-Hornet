// Crew record tools (silicon/awareness/ai_api_awareness_records*.dm)
/// Longest piece of player-written text (a note, crime detail or disability description) shown from a record.
#define AI_API_RECORD_MAX_TEXT_LENGTH 200
/// Longest short field (name, rank, species) shown from a record.
#define AI_API_RECORD_MAX_SHORT_LENGTH 60
/// Most crimes, citations or medical notes shown per record. The rest are counted.
#define AI_API_RECORD_MAX_ENTRIES 5
/// Most full records crew_record prints for one name. Several records can share an exact name.
#define AI_API_RECORD_MAX_SHOWN 3
/// Most names find_records lists.
#define AI_API_RECORD_MAX_FOUND 40
/// Shortest word of an unknown name that is used to look for close names.
#define AI_API_RECORD_MIN_TOKEN_LENGTH 3
/// Text shown for a record field that has nothing in it.
#define AI_API_RECORD_NONE "none"

// The fields find_records can search by. Each one is read through a fixed switch, never by indexing the record with the input.
#define AI_API_RECORD_FIELD_SPECIES "species"
#define AI_API_RECORD_FIELD_RANK "rank"
#define AI_API_RECORD_FIELD_GENDER "gender"
#define AI_API_RECORD_FIELD_BLOOD_TYPE "blood_type"
#define AI_API_RECORD_FIELD_WANTED "wanted"
#define AI_API_RECORD_FIELD_PHYSICAL "physical_status"
#define AI_API_RECORD_FIELD_MENTAL "mental_status"
/// The fields find_records accepts.
#define AI_API_RECORD_FIELDS list(AI_API_RECORD_FIELD_SPECIES, AI_API_RECORD_FIELD_RANK, AI_API_RECORD_FIELD_GENDER, AI_API_RECORD_FIELD_BLOOD_TYPE, AI_API_RECORD_FIELD_WANTED, AI_API_RECORD_FIELD_PHYSICAL, AI_API_RECORD_FIELD_MENTAL)
