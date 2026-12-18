/// Most devices pipe_trace lists for one pipe network. The nearest are shown first.
#define AI_API_ENG_MAX_DEVICES 12
/// Most gases the engineering tools list for one gas mixture, largest share first.
#define AI_API_ENG_MAX_GASES 8
/// Smallest share of a gas mixture (0 to 1) that is still listed.
#define AI_API_ENG_MIN_GAS_FRACTION 0.001
/// Most crystals supermatter_status describes in full at once.
#define AI_API_ENG_MAX_CRYSTALS 4
/// Most integrity damage factors supermatter_status names, largest first.
#define AI_API_ENG_MAX_DAMAGE_FACTORS 3
/// Decimal place the engineering tools round readings to.
#define AI_API_ENG_ROUND 0.1
/// Percentage change in a reading that supermatter_status still calls steady.
#define AI_API_ENG_STEADY_PERCENT 0.5
/// Change in integrity percent that supermatter_status still calls steady.
#define AI_API_ENG_STEADY_INTEGRITY 0.1
/// Text between a port and the network it leads to in a device line. pipe_trace looks for it to know a link was shown.
#define AI_API_ENG_LINK_ARROW " -> "
/// Longest port name or number pipe_trace and pipe_vents take.
#define AI_API_NET_MAX_PORT_LENGTH 20
