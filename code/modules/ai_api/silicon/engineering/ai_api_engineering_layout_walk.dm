/**
 * The physical layout of the pipes of one network, as the AI sees it: straight runs, the devices at their ends and the open ends.
 *
 * Walks from the start pipes over their nodes, never through a device (a device ends the run, its other ports are other networks)
 * and never onto a tile the viewer cannot see. Reads the pipes' own node lists, so a pipe that was removed leaves an open end.
 */
/datum/ai_api_pipe_layout
	/// Pipes walked so far, as an assoc list of pipe to TRUE.
	var/list/pipes = list()
	/// For each tile with pipe, the bitflag of directions in which a pipe or device is connected, as an assoc list of turf to number.
	var/list/links = list()
	/// For each tile with a device the walk ended at, the devices on it, as an assoc list of turf to list.
	var/list/terminals = list()
	/// Open ends found, as lists of turf, direction (0 if unknown) and the atmos machine beside it that does not connect, if any.
	var/list/open_ends = list()
	/// Places the walk stopped at the edge of the viewer's sight, as lists of turf and direction.
	var/list/out_of_view = list()
	/// TRUE if the walk stopped at AI_API_LAYOUT_MAX_PIPES.
	var/truncated = FALSE
	/// The viewer who may only see what their cameras or eyes cover. Null for no limit.
	var/mob/living/silicon/viewer
	/// The tool that says what the viewer can see.
	var/datum/ai_api_tool/awareness/engineering/tool

/datum/ai_api_pipe_layout/New(mob/living/silicon/viewer, datum/ai_api_tool/awareness/engineering/tool)
	src.viewer = viewer
	src.tool = tool

/// Returns whether the viewer sees the turf. Everything is visible when there is no viewer.
/datum/ai_api_pipe_layout/proc/is_visible(turf/tile)
	return !viewer || !tool || tool.can_see_tile(viewer, tile)

/// Walks the pipes from the starting machines (pipes, or devices whose ports lead to pipes) and fills in the lists.
/datum/ai_api_pipe_layout/proc/walk_from(list/starts)
	var/list/queue = list()
	for(var/obj/machinery/atmospherics/start as anything in starts)
		if(istype(start, /obj/machinery/atmospherics/pipe))
			queue += start
			pipes[start] = TRUE
	var/head = 1
	while(head <= length(queue))
		if(length(pipes) >= AI_API_LAYOUT_MAX_PIPES)
			truncated = TRUE
			break
		var/obj/machinery/atmospherics/pipe/pipe = queue[head++]
		note_open_ends(pipe)
		for(var/obj/machinery/atmospherics/node as anything in pipe.nodes)
			if(!node)
				continue
			add_link(pipe, node, queue)

/// Records the connection from a pipe to its node, and queues the node if it is a pipe on a visible tile.
/datum/ai_api_pipe_layout/proc/add_link(obj/machinery/atmospherics/pipe/pipe, obj/machinery/atmospherics/node, list/queue)
	var/turf/from_tile = get_turf(pipe)
	var/turf/to_tile = get_turf(node)
	var/direction = get_dir(from_tile, to_tile)
	if(!direction || (direction & (direction - 1)))
		return
	links[from_tile] |= direction
	if(!is_visible(to_tile))
		out_of_view += list(list(from_tile, direction))
		return
	if(istype(node, /obj/machinery/atmospherics/components))
		links[to_tile] |= REVERSE_DIR(direction)
		var/list/here = terminals[to_tile]
		if(!here)
			terminals[to_tile] = here = list()
		here |= node
	else if(!pipes[node])
		pipes[node] = TRUE
		queue += node

/// Records the open ends of a pipe: the directions it points to where no node is.
/datum/ai_api_pipe_layout/proc/note_open_ends(obj/machinery/atmospherics/pipe/pipe)
	if(istype(pipe, /obj/machinery/atmospherics/pipe/multiz) || istype(pipe, /obj/machinery/atmospherics/pipe/layer_manifold))
		return
	var/connected = NONE
	var/node_count = 0
	for(var/obj/machinery/atmospherics/node as anything in pipe.nodes)
		if(node)
			connected |= get_dir(pipe, node)
			node_count++
	var/open = pipe.initialize_directions & ~connected
	// A smart pipe points every way and joins what it meets, so only a stub with fewer than two joins is a break.
	if(istype(pipe, /obj/machinery/atmospherics/pipe/smart) && pipe.initialize_directions == ALL_CARDINALS)
		open = NONE
		if(node_count < 2)
			open = node_count ? REVERSE_DIR(connected) : ALL_CARDINALS
	if(!open)
		return
	var/turf/tile = get_turf(pipe)
	for(var/direction in GLOB.cardinals)
		if(open & direction)
			note_open_end(tile, direction)

/// Records one open end at a tile, with the atmos machine on the tile beyond it, if there is one.
/datum/ai_api_pipe_layout/proc/note_open_end(turf/tile, direction)
	var/obj/machinery/atmospherics/beyond
	for(var/obj/machinery/atmospherics/machine in get_step(tile, direction))
		beyond = machine
		break
	open_ends += list(list(tile, direction, beyond))

/// Records the open end of a device's port that has nothing connected.
/datum/ai_api_pipe_layout/proc/note_device_port(obj/machinery/atmospherics/components/device, port)
	var/list/connects = device.get_node_connects()
	if(!device.nodes[port] && connects[port])
		note_open_end(get_turf(device), connects[port])

/**
 * Returns the runs between the break points of the walk as a list of lists: start turf, end turf, direction.
 *
 * A run goes straight until a device, a branch, a bend, an open end or the edge of sight.
 */
/datum/ai_api_pipe_layout/proc/get_runs()
	var/list/runs = list()
	var/list/done = list()
	var/list/queue = list(get_start_tile())
	var/head = 1
	while(head <= length(queue))
		var/turf/start = queue[head++]
		for(var/direction in GLOB.cardinals)
			if(!(links[start] & direction) || (done[start] & direction))
				continue
			var/turf/end = trace_run(start, direction, done)
			runs += list(list(start, end, direction))
			if(!(end in queue) && links[end] && !terminals[end])
				queue += end
	return runs

/// Returns the tile to begin the runs at: a device, branch or bend, so that no straight run is split at the start, or any tile of a ring.
/datum/ai_api_pipe_layout/proc/get_start_tile()
	for(var/turf/tile as anything in links)
		if(terminals[tile] || (links[tile] != (NORTH | SOUTH) && links[tile] != (EAST | WEST)))
			return tile
	return links[1]

/// Walks straight from the tile in the direction, marking the edges done, and returns the tile where the run ends.
/datum/ai_api_pipe_layout/proc/trace_run(turf/start, direction, list/done)
	var/turf/current = start
	while(TRUE)
		var/turf/next = get_step(current, direction)
		done[current] |= direction
		done[next] |= REVERSE_DIR(direction)
		current = next
		if(terminals[current] || links[current] != (direction | REVERSE_DIR(direction)))
			return current
