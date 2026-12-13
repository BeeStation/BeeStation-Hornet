/datum/round_event_control/bureaucratic_error
	name = "Bureaucratic Error"
	typepath = /datum/round_event/bureaucratic_error
	max_occurrences = 1
	weight = 5

/datum/round_event/bureaucratic_error
	announceWhen = 1

/datum/round_event/bureaucratic_error/announce(fake)
	priority_announce("A recent bureaucratic error in the Organic Resources Department may result in personnel shortages in some departments and redundant staffing in others.", "Paperwork Mishap Alert", SSstation.announcer.get_rand_alert_sound())

/datum/round_event/bureaucratic_error/start()
	var/list/jobs = SSjob.joinable_occupations.Copy()
	for(var/datum/job/current as anything in jobs)
		if(!current.allow_bureaucratic_error)
			continue
		current.total_positions += rand(-1, 3)
		current.total_positions = max(current.total_positions, 1) //Ensure this event can only reduce it to one open slot.

	var/datum/job/overflow = pick(jobs)
	if(overflow.allow_bureaucratic_error) //Ensure that the role can have an overflow to prevent edge cases. If it doesn't, no big deal.
		overflow.total_positions = -1 // Ensures infinite slots as this role.
