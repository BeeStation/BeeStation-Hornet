//map and direction signs

/obj/structure/sign/directions
	brandish_image = /datum/brandish_image/wall_mounted

/obj/structure/sign/map
	name = "station map"
	desc = "A framed picture of the station."
	brandish_icon_mode = BRANDISH_MODE_ROTATE
	max_integrity = 500

/obj/structure/sign/map/left
	icon_state = "map-left"

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/sign/map/left, 32)

/obj/structure/sign/map/right
	icon_state = "map-right"

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/sign/map/right, 32)

/obj/structure/sign/map/echo
	desc = "A framed picture of a floor on Echo Station."
	icon_state = "map-echo"

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/sign/map/echo, 32)

/obj/structure/sign/directions/science
	name = "science department"
	desc = "A direction sign, pointing out which way the Science department is."
	icon_state = "direction_sci"

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/sign/directions/science, 32)

/obj/structure/sign/directions/engineering
	name = "engineering department"
	desc = "A direction sign, pointing out which way the Engineering department is."
	icon_state = "direction_eng"

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/sign/directions/engineering, 32)

/obj/structure/sign/directions/security
	name = "security department"
	desc = "A direction sign, pointing out which way the Security department is."
	icon_state = "direction_sec"

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/sign/directions/security, 32)

/obj/structure/sign/directions/medical
	name = "medical bay"
	desc = "A direction sign, pointing out which way the Medical Bay is."
	icon_state = "direction_med"

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/sign/directions/medical, 32)

/obj/structure/sign/directions/evac
	name = "escape arm"
	desc = "A direction sign, pointing out which way the escape shuttle dock is."
	icon_state = "direction_evac"

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/sign/directions/evac, 32)

/obj/structure/sign/directions/supply
	name = "cargo bay"
	desc = "A direction sign, pointing out which way the Cargo Bay is."
	icon_state = "direction_supply"

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/sign/directions/supply, 32)

/obj/structure/sign/directions/command
	name = "command department"
	desc = "A direction sign, pointing out which way the Command department is."
	icon_state = "direction_bridge"

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/sign/directions/command, 32)




