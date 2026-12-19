/**
 * Spend per source, for the cost breakdown in the activity log window.
 *
 * A source is whatever names a request: the AI front desk, the planner, a cyborg or compaction.
 * Totals for the whole subsystem stay on SSai_api; this only splits them up.
 */
/datum/ai_api_cost_ledger
	/// Source name to /datum/ai_api_cost_row.
	var/list/datum/ai_api_cost_row/rows = list()

/// One source's spend.
/datum/ai_api_cost_row
	/// Who the requests were for.
	var/source
	/// Spend in USD.
	var/cost = 0
	/// Completed requests that reported usage.
	var/requests = 0
	/// Input tokens sent, including prompt cache reads and writes.
	var/input_tokens = 0
	/// Output tokens received.
	var/output_tokens = 0

/datum/ai_api_cost_row/New(source)
	. = ..()
	src.source = source

/// Adds the spend of one finished request to its source.
/datum/ai_api_cost_ledger/proc/record(source, cost, input_tokens, output_tokens)
	var/datum/ai_api_cost_row/row = rows[source]
	if(!row)
		row = new(source)
		rows[source] = row
	row.cost += cost
	row.requests++
	row.input_tokens += input_tokens
	row.output_tokens += output_tokens

/// Returns the rows as plain data for the window, dearest first. Rows beyond AI_API_COST_UI_MAX_ROWS are summed into "others".
/datum/ai_api_cost_ledger/proc/get_data()
	var/list/sorted = list()
	for(var/source in rows)
		sorted += rows[source]
	sortTim(sorted, /proc/cmp_ai_api_cost_row_dsc)
	var/list/result = list()
	var/datum/ai_api_cost_row/others = new(AI_API_COST_UI_OTHERS_NAME)
	for(var/datum/ai_api_cost_row/row as anything in sorted)
		if(length(result) < AI_API_COST_UI_MAX_ROWS)
			result += list(format_row(row))
			continue
		others.cost += row.cost
		others.requests += row.requests
		others.input_tokens += row.input_tokens
		others.output_tokens += row.output_tokens
	if(others.requests)
		result += list(format_row(others))
	return result

/// Turns a row into plain data for the window.
/datum/ai_api_cost_ledger/proc/format_row(datum/ai_api_cost_row/row)
	return list(
		"name" = row.source,
		"cost" = row.cost,
		"requests" = row.requests,
		"input_tokens" = row.input_tokens,
		"output_tokens" = row.output_tokens,
	)

/// Orders cost rows by spend, highest first.
/proc/cmp_ai_api_cost_row_dsc(datum/ai_api_cost_row/row_a, datum/ai_api_cost_row/row_b)
	return row_b.cost - row_a.cost
