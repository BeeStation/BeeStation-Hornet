/// Ckey given to the test player so the cyborg brain treats them as a player. No client has it.
#define AI_API_THREAT_TEST_CKEY "aiapithreatplayer"

/// Spawns a cyborg with a brain and a player next to it for the cyborg threat event tests.
/datum/unit_test/ai_api_cyborg_threat
	abstract_type = /datum/unit_test/ai_api_cyborg_threat
	/// The cyborg the brain plays.
	var/mob/living/silicon/robot/robot
	/// The brain that plays it.
	var/datum/ai_api_brain/cyborg/brain
	/// The player the cyborg sees.
	var/mob/living/carbon/human/player

/datum/unit_test/ai_api_cyborg_threat/Run()
	robot = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	TEST_ASSERT(!QDELETED(robot), "The test cyborg deleted itself while initialising.")
	player = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	player.ckey = AI_API_THREAT_TEST_CKEY
	brain = allocate(/datum/ai_api_brain/cyborg)
	brain.pawn = robot

/datum/unit_test/ai_api_cyborg_threat/Destroy()
	// The brain must not try to detach from a pawn it never attached to.
	brain?.pawn = null
	player?.ckey = null
	GLOB.ai_api_silicon_aggressors -= AI_API_THREAT_TEST_CKEY
	return ..()

/// An armed player in view gets one event.
/datum/unit_test/ai_api_cyborg_threat/armed_player

/datum/unit_test/ai_api_cyborg_threat/armed_player/Run()
	. = ..()
	var/obj/item/gun/energy/laser/weapon = allocate(/obj/item/gun/energy/laser)
	player.put_in_hands(weapon)
	brain.scan_for_threats()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A player holding a gun must be reported once.")

/// A player with nothing in their hands gets no event.
/datum/unit_test/ai_api_cyborg_threat/unarmed_player

/datum/unit_test/ai_api_cyborg_threat/unarmed_player/Run()
	. = ..()
	brain.scan_for_threats()
	TEST_ASSERT_EQUAL(length(brain.events), 0, "An unarmed player who attacked nobody must not be reported.")

/// A second scan inside the cooldown sends nothing more.
/datum/unit_test/ai_api_cyborg_threat/cooldown

/datum/unit_test/ai_api_cyborg_threat/cooldown/Run()
	. = ..()
	var/obj/item/gun/energy/laser/weapon = allocate(/obj/item/gun/energy/laser)
	player.put_in_hands(weapon)
	brain.scan_for_threats()
	brain.scan_for_threats()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "The same person must not be reported again inside the cooldown.")

/// An unarmed player who hit a silicon recently is reported.
/datum/unit_test/ai_api_cyborg_threat/attacker

/datum/unit_test/ai_api_cyborg_threat/attacker/Run()
	. = ..()
	brain.note_aggressor(player)
	brain.scan_for_threats()
	TEST_ASSERT_EQUAL(length(brain.events), 1, "A player who attacked a silicon recently must be reported.")

#undef AI_API_THREAT_TEST_CKEY
