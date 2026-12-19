/// Checks that the gear line shows a space-proof suit with internals on, and nothing hidden.
/datum/unit_test/ai_api_awareness_gear

/datum/unit_test/ai_api_awareness_gear/Run()
	var/datum/ai_api_tool/awareness/tool = allocate(/datum/ai_api_tool/awareness/camera_track)
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human/consistent)
	TEST_ASSERT_NULL(tool.describe_gear(allocate(/mob/living/basic/pet/dog/corgi)), "Only humans have a gear line.")
	var/obj/item/clothing/suit/space/suit = allocate(/obj/item/clothing/suit/space)
	var/obj/item/clothing/head/helmet/space/helmet = allocate(/obj/item/clothing/head/helmet/space)
	var/obj/item/tank/internals/oxygen/tank = allocate(/obj/item/tank/internals/oxygen)
	person.equip_to_slot_or_del(suit, ITEM_SLOT_OCLOTHING)
	person.equip_to_slot_or_del(helmet, ITEM_SLOT_HEAD)
	person.internal = tank
	var/gear = tool.describe_gear(person)
	TEST_ASSERT(findtext(gear, "space-proof"), "A space suit and helmet should read space-proof, got: [gear]")
	TEST_ASSERT(findtext(gear, "internals on"), "Internals should show as on, got: [gear]")
	var/obj/item/storage/backpack/pack = allocate(/obj/item/storage/backpack)
	person.equip_to_slot_or_del(pack, ITEM_SLOT_BACK)
	TEST_ASSERT(!findtext(tool.describe_gear(person), "backpack"), "Worn backpack contents and bag must not be listed.")

/// Checks that empty slots do not break the gear line: a naked human and one with only a helmet.
/datum/unit_test/ai_api_awareness_gear_empty

/datum/unit_test/ai_api_awareness_gear_empty/Run()
	var/datum/ai_api_tool/awareness/tool = allocate(/datum/ai_api_tool/awareness/camera_track)
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human/consistent)
	TEST_ASSERT(istext(tool.describe_gear(person)), "A naked human still gets a (possibly empty) gear line.")
	var/obj/item/clothing/head/helmet/space/helmet = allocate(/obj/item/clothing/head/helmet/space)
	person.equip_to_slot_or_del(helmet, ITEM_SLOT_HEAD)
	var/gear = tool.describe_gear(person)
	TEST_ASSERT(!findtext(gear, "space-proof"), "A helmet alone is not space-proof, got: [gear]")
