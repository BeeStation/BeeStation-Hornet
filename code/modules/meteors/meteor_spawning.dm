#define MAP_EDGE_PAD 5

/proc/spawn_meteors(number = 10, list/meteortypes, z = 0)
	for(var/i in 1 to number)
		spawn_meteor(meteortypes, z)

/proc/spawn_meteor(list/meteortypes, z = 0)
	var/turf/pickedstart
	var/turf/pickedgoal
	var/max_i = 10//number of tries to spawn meteor.
	while(!isspaceturf(pickedstart))
		var/start_side = pick(GLOB.cardinals)
		var/start_z = (z || pick(SSmapping.levels_by_trait(ZTRAIT_STATION)))
		pickedstart = spaceDebrisStartLoc(start_side, start_z)
		pickedgoal = spaceDebrisFinishLoc(start_side, start_z)
		max_i--
		if(max_i <= 0)
			return
	var/Me = pick_weight(meteortypes)
	new Me(pickedstart, pickedgoal)

/proc/spaceDebrisStartLoc(start_side, z)
	var/starty
	var/startx
	switch(start_side)
		if(NORTH)
			starty = world.maxy - (TRANSITIONEDGE + MAP_EDGE_PAD)
			startx = rand((TRANSITIONEDGE + MAP_EDGE_PAD), world.maxx-(TRANSITIONEDGE + MAP_EDGE_PAD))
		if(EAST)
			starty = rand((TRANSITIONEDGE + MAP_EDGE_PAD), world.maxy - (TRANSITIONEDGE + MAP_EDGE_PAD))
			startx = world.maxx-(TRANSITIONEDGE + MAP_EDGE_PAD)
		if(SOUTH)
			starty = (TRANSITIONEDGE + MAP_EDGE_PAD)
			startx = rand((TRANSITIONEDGE + MAP_EDGE_PAD), world.maxx-(TRANSITIONEDGE + MAP_EDGE_PAD))
		if(WEST)
			starty = rand((TRANSITIONEDGE + MAP_EDGE_PAD), world.maxy - (TRANSITIONEDGE + MAP_EDGE_PAD))
			startx = (TRANSITIONEDGE + MAP_EDGE_PAD)
	. = locate(startx, starty, z)

/proc/spaceDebrisFinishLoc(start_side, z)
	var/endy
	var/endx
	switch(start_side)
		if(NORTH)
			endy = (TRANSITIONEDGE + MAP_EDGE_PAD)
			endx = rand((TRANSITIONEDGE + MAP_EDGE_PAD), world.maxx-(TRANSITIONEDGE + MAP_EDGE_PAD))
		if(EAST)
			endy = rand((TRANSITIONEDGE + MAP_EDGE_PAD), world.maxy - (TRANSITIONEDGE + MAP_EDGE_PAD))
			endx = (TRANSITIONEDGE + MAP_EDGE_PAD)
		if(SOUTH)
			endy = world.maxy - (TRANSITIONEDGE + MAP_EDGE_PAD)
			endx = rand((TRANSITIONEDGE + MAP_EDGE_PAD), world.maxx-(TRANSITIONEDGE + MAP_EDGE_PAD))
		if(WEST)
			endy = rand((TRANSITIONEDGE + MAP_EDGE_PAD), world.maxy - (TRANSITIONEDGE + MAP_EDGE_PAD))
			endx = world.maxx-(TRANSITIONEDGE + MAP_EDGE_PAD)
	. = locate(endx, endy, z)

//These two procs give space debris start and end turfs with a higher chance of hitting the center of the station
/proc/aimbotDebrisStartLoc(start_side, z)
	var/starty
	var/startx
	var/generator/G = generator("num", TRANSITIONEDGE + 1, world.maxx - (TRANSITIONEDGE + 1), NORMAL_RAND)
	switch(start_side)
		if(NORTH)
			starty = world.maxy - (TRANSITIONEDGE + MAP_EDGE_PAD)
			startx = G.Rand()
		if(EAST)
			starty = G.Rand()
			startx = world.maxx-(TRANSITIONEDGE + MAP_EDGE_PAD)
		if(SOUTH)
			starty = (TRANSITIONEDGE + MAP_EDGE_PAD)
			startx = G.Rand()
		if(WEST)
			starty = G.Rand()
			startx = (TRANSITIONEDGE + MAP_EDGE_PAD)
	. = locate(startx, starty, z)

/proc/aimbotDebrisFinishLoc(start_side, z)
	var/endy
	var/endx
	var/generator/G = generator("num", TRANSITIONEDGE + 1, world.maxx - (TRANSITIONEDGE + 1), NORMAL_RAND)
	switch(start_side)
		if(NORTH)
			endy = (TRANSITIONEDGE + MAP_EDGE_PAD)
			endx = G.Rand()
		if(EAST)
			endy = G.Rand()
			endx = (TRANSITIONEDGE + MAP_EDGE_PAD)
		if(SOUTH)
			endy = world.maxy - (TRANSITIONEDGE + MAP_EDGE_PAD)
			endx = G.Rand()
		if(WEST)
			endy = G.Rand()
			endx = world.maxx-(TRANSITIONEDGE + MAP_EDGE_PAD)
	. = locate(endx, endy, z)

#undef MAP_EDGE_PAD
