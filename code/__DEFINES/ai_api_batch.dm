/// How long the first waiting event is held back so events that arrive together go out in one request.
#define AI_API_EVENT_GATHER_WINDOW (2 SECONDS)
/// Machines an area name resolves to: the ones that control a whole area.
#define AI_API_AREA_DEVICE_TYPES list(/obj/machinery/power/apc, /obj/machinery/airalarm)
