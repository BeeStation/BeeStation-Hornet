/datum/orbital_map
	//the primary star. Set to be lavaland by default.
	var/datum/orbital_object/center = null
	//A list of all bodies in their assigned collision zones
	var/list/collision_zone_bodies = list()
	//Object count
	var/object_count

/datum/orbital_map/proc/add_body(datum/orbital_object/body)
	//Add the orbital body in the correct collision zone
	var/position_key = "[round(body.position.x / ORBITAL_MAP_ZONE_SIZE)],[round(body.position.y / ORBITAL_MAP_ZONE_SIZE)]"
	LAZYADDASSOCLIST(collision_zone_bodies, position_key, body)
	object_count ++

/datum/orbital_map/proc/remove_body(datum/orbital_object/body)
	//Find the objects collision zone and remove it
	var/position_key = "[round(body.position.x / ORBITAL_MAP_ZONE_SIZE)],[round(body.position.y / ORBITAL_MAP_ZONE_SIZE)]"
	LAZYREMOVEASSOC(collision_zone_bodies, position_key, body)
	object_count --

/datum/orbital_map/proc/on_body_move(datum/orbital_object/body, vector/previous_position)
	//Find the objects old collision zone and remove it
	//Find the objects new collision zone and add it
	var/pre_position_key = "[round(previous_position.x / ORBITAL_MAP_ZONE_SIZE)],[round(previous_position.y / ORBITAL_MAP_ZONE_SIZE)]"
	var/post_position_key = "[round(body.position.x / ORBITAL_MAP_ZONE_SIZE)],[round(body.position.y / ORBITAL_MAP_ZONE_SIZE)]"
	if(pre_position_key == post_position_key)
		return
	LAZYREMOVEASSOC(collision_zone_bodies, pre_position_key, body)
	LAZYADDASSOCLIST(collision_zone_bodies, post_position_key, body)

//Returns a list of gravitationally relevant bodies.
/datum/orbital_map/proc/get_relevnant_bodies(datum/orbital_object/source) as /list
	. = list()
	//Get all orbital bodies on the map.
	for(var/collision_zone, bodies_list in collision_zone_bodies)
		for(var/datum/orbital_object/body as anything in bodies_list - source)
			//Distance check last for optimisations
			if(body.relevant_gravity_range && vector_distance(source.position, body.position) <= body.relevant_gravity_range)
				. += body

//Post setup function that runs after SSorbit init.
//Moves map objects to the correct positions and gives them velocities so that they can orbit dynamically.
/datum/orbital_map/proc/post_setup()
	for(var/collision_zone, bodies_list in collision_zone_bodies)
		for(var/datum/orbital_object/body as anything in bodies_list)
			body.post_map_setup()
