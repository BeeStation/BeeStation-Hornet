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
		var/max_to_close = min( -(current.total_positions - 2), 0) // Calculates the maximum number of jobs to close as a NEGATIVE number. Currently set to allow the event to close down to 2 slots.
		current.total_positions += rand(max_to_close, 3) // Add or remove jobs

	var/datum/job/overflow = pick(jobs)
	if(overflow.allow_bureaucratic_error) //Ensure that the role can have an overflow to prevent edge cases (infinite AIs/prisoners/etc). If it doesn't, no big deal.
		overflow.total_positions = -1 // Ensures infinite slots as this role.
