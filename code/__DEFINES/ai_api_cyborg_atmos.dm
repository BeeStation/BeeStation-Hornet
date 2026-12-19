/// cyborg_pipe_device action: unwrench the device and leave open pipe ends.
#define AI_API_PIPE_DEVICE_ACTION_REMOVE "remove"
/// cyborg_pipe_device action: unwrench the device and lay a straight pipe in its place.
#define AI_API_PIPE_DEVICE_ACTION_REPLACE "replace_with_pipe"
/// cyborg_pipe_device action: say what the change would do, and change nothing.
#define AI_API_PIPE_DEVICE_ACTION_PREVIEW "preview"
/// Every action cyborg_pipe_device takes.
#define AI_API_PIPE_DEVICE_ACTIONS list(AI_API_PIPE_DEVICE_ACTION_REMOVE, AI_API_PIPE_DEVICE_ACTION_REPLACE, AI_API_PIPE_DEVICE_ACTION_PREVIEW)

/// Kind name of a pressure pump.
#define AI_API_PIPE_DEVICE_KIND_PUMP "pressure pump"
/// Kind name of a volume pump.
#define AI_API_PIPE_DEVICE_KIND_VOLUME_PUMP "volume pump"
/// Kind name of a passive gate.
#define AI_API_PIPE_DEVICE_KIND_GATE "passive gate"
/// Kind name of a manual valve.
#define AI_API_PIPE_DEVICE_KIND_MANUAL_VALVE "manual valve"
/// Kind name of a digital valve.
#define AI_API_PIPE_DEVICE_KIND_DIGITAL_VALVE "digital valve"
/// Kind name of a gas filter.
#define AI_API_PIPE_DEVICE_KIND_FILTER "filter"
/// Kind name of a gas mixer.
#define AI_API_PIPE_DEVICE_KIND_MIXER "mixer"
/// The kinds, as the error text names them.
#define AI_API_PIPE_DEVICE_KINDS_TEXT "pressure pump, volume pump, passive gate, manual valve, digital valve, filter and mixer"

/// Pressure above the room, in kPa, over which the game throws whoever unwrenches a device (wrench_act in atmosmachinery.dm).
#define AI_API_PIPE_DEVICE_SAFE_DELTA (2 * ONE_ATMOSPHERE)
/// The game throws the unwrencher this many kPa of pressure difference per tile (unsafe_pressure_release).
#define AI_API_PIPE_DEVICE_FLING_KPA_PER_TILE 250
/// Rounding of the kPa figures in the results.
#define AI_API_PIPE_DEVICE_PRESSURE_ROUND 0.1
/// Most uncovered tiles an error names.
#define AI_API_PIPE_DEVICE_MAX_UNCOVERED_LISTED 4

/// Seconds between two checks that the contained air has cleared.
#define AI_API_GAS_JOB_CHECK_SECONDS 30
