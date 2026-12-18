# Handoff: Claude-API-controlled AI role (BeeStation)

Written by **Claude Sonnet 5.5** (`claude-sonnet-5-5`). I did the survey, design and the first file only. You are expected to be a more capable agent: **review my design and findings critically and override any decision you think is wrong.** I have not compiled anything, and I verified nothing by running the game. Treat every claim below as "read from code by a subagent or me", not "tested".

## Current state

**Update 2026-12-18 (Opus 5.5): stage 1 is done, not committed.**
- **What exists:**
  - config entries (`config/ai_api.txt`, plus `$include ai_api.txt` in `config/config.txt`)
  - `SSai_api`: queue and rate limiter, backoff, cost tracking with caching and compaction iterations, kill switch, key held in a protected datum, and VV/proc-call guards so admins can't redirect the key
  - owner and admin "AI API Control" verb, including test request and cache TTL
  - "AI API Activity Log" verb
  - Python mock API server (`tools/ai_api_mock/`)
  - 4 unit tests
- **Verified:**
  - `dm.exe -DCIBUILDING` compiles with 0 errors.
  - The 4 `ai_api_*` unit tests pass on runtimestation, focused run: `clean_run.lk` reports Success, with 0 runtimes.
  - The full unit suite was not run; that's left to CI.
  - `tools/ci/check_grep.sh` checks 1–11 ran clean locally. The remaining checks need `jq`, `rg` and a UTF-8 locale, which this machine lacks; CI runs them.
- **Not yet tested:**
  - a live API call, the mock server against the game, and the verbs in-game.
- **How to run focused unit tests locally:** see "Testing rule" above. Append `TEST_FOCUS(/datum/unit_test/<name>)` temporarily and build with `-DCIBUILDING`. Then copy the dmb and rsc into a `tools/deploy.sh` folder with `tools/ci/ci_config.txt` as config and `runtimestation.json` as `data/next_map.json`, and run `dreamdaemon beestation.dmb -close -trusted -params "log-directory=ci"`. Remove the focus lines afterwards.

The original handoff state follows.

- Branch `ai-api-silicon`, cut from `origin/master` at `66c5a9bae12` (fetched 2026-12-18).
- Only one file added so far: `strings/ai_api/silicon_policy.txt` (prompt text for the system prompt, see below). No DM code, no `beestation.dme` includes, no config entries exist yet.
- The working tree also holds the user's **unrelated uncommitted changes**: `config/config.txt`, `config/in_character_filter.txt`, `config/ooc_filter.txt`, `tgui/packages/tgui/interfaces/NaniteProgrammer.tsx`, plus untracked `SECURITY_AUDIT_Topic_uiact.md` and `sound/weapons/gunshot_distant.ogg`. Do not commit or revert these. They came across from another branch via stash/pop. Stage files explicitly (never `git add -A`).
- Nothing is committed or pushed.

## The brief (from the user)

Make the AI role playable by an AI through Claude API calls, called from in-game DM via rust-g. Minimum requirements:

1. Responds to its laws and follows them in priority order, per the BeeStation Silicon Policy (https://wiki.beestation13.com/view/Silicon_policy).
2. Controls its camera and can look at people.
3. Listens to the radio and responds to commands.
4. Can use anything a player AI can use: send `ui_act`s, backed by a database of all possible `ui_act`s.
5. Controls cyborgs an AI could control, like a human would. API responses are slow, so it must be able to load behaviours into a borg through the **behaviour tree / `ai_controller` system** (for example "attack that player" runs without further API calls).
6. Talks over the radio.
7. The Claude API key goes in the console/config.
8. Follow the repo's code style (see below).

## User decisions (all confirmed in chat)

| Topic | Decision |
|---|---|
| Where API calls run | In-game DM through rust-g. No sidecar. |
| Who plays AI | Claude takes the role only when **no human has it**. |
| Model | Configurable, **default Sonnet** (`claude-sonnet-5-5`). Consider a cheaper model for summaries and borg subagents. |
| Memory | Rolling summary, keep a decent amount of history. Give the model tools it can run, including compacting old tool calls. |
| `ui_act` scope | Every machine that is AI-interactable. |
| Laws vs policy | **Laws are the source of truth.** BeeStation policy only adds minor rules (for example, on base Asimov you need not obey an order to kill yourself). The model must be able to follow subversive laws: laws that require plasma flooding, or that let humans order the death of felinids when felinids are not protected by the laws. Do not sanitise this away. |
| Borgs | Each borg is a **subagent** the main AI can talk to. A borg brain can set behaviour modes **or** perform manual actions. |
| `ui_act` registry | Generate it with a script during the build and **commit the output** for review. Do not build it at runtime. |
| Rate limit | Base polling about **once per second**. When many messages queue up, **batch about 5 into one request**. |
| Cost | Display API cost in chat. Add a cost limit that shuts the system off, **default disabled**. |
| Key owner | Add a config entry for an **API key owner** (ckey). The owner gets in-game commands to set the API config settings and a **kill switch**, because they pay for it. They need not be an admin. |

## Decisions and findings added by Opus 5.5 (2026-12-18)

- **AI name = the model's display name** (for example "Claude Sonnet 5.5"), taken from a model table in `code/__DEFINES/ai_api.dm`, falling back to the raw model id.
- **Spawning (stage 6):** if no human picked AI at roundstart and the system is enabled, the Claude AI spawns at roundstart. **No latejoin as AI** while it is enabled.
- **Process:** Opus coordinates; Sonnet subagents write the code.
- **Testing rule (user):** coding agents only **compile**. They may write unit tests but never run them, and never run a server. Unit tests are very slow, so they run once, by the coordinator, after all parallel work is merged. Parallel agents serialise `dm.exe` runs with a lock directory in the scratchpad.
- **API (verified in docs):** `anthropic-version: 2026-10-21` (current). That version rejects `temperature`, `top_p` and `top_k`, so never send them.
- **Pricing (verified, USD per million tokens):** Sonnet 5.5: input 2, output 10, 5-minute cache write 2.50, cache read 0.10. Haiku 5.5 (prompts up to 100k tokens): 0.10 / 0.50 / 0.125 / 0.01, a good fit for summaries and borgs. Opus 5.5: 4 / 20 / 5 / 0.20. The code has a per-model price table, and config can override it.
- **Prompt caching (docs checked 2026-12-18):**
  - Cache order is `tools` → `system` → `messages`. A change at one level invalidates that level and everything after it.
  - Automatic caching is a top-level `cache_control: {type: ephemeral}`. `send_request` adds it by default, and the TTL is a setting (`5m` default or `1h`).
  - Sonnet 5.5 cache reads cost 5% of base input. 5-minute writes cost 1.25x, 1-hour writes 2x. Reads refresh the TTL.
  - Minimum cacheable prefix is 512 tokens on the 5.x models. The lookback window is 20 blocks.
  - **Request layout (user decision, supersedes the earlier "laws in the first message" idea):**
    1. `tools`: fixed definitions. The API always puts these first in the cache order. They never change during a round, so they are always cache hits.
    2. `system`: static role, silicon policy and tool guidance. No laws, no timestamps.
    3. `messages`: [compaction block, if any] → append-only history → newest events (batched) ← **explicit `cache_control` breakpoint on the last block of the newest events**.
    4. Then a **trailing context block**, the last text block of the final `user` message, *after* the breakpoint and *after* any `tool_result` blocks: the **current laws** (the source of truth) and volatile state (camera position, round time, borg statuses). It is rebuilt on every request and **not** stored in history, so it never breaks the cache. Its cost is roughly 0.5–1.5k uncached input tokens per request, about $0.001–0.003 on Sonnet 5.5.
  - Because the brain places its own breakpoint, it must tell `send_request` not to add the top-level automatic `cache_control` (stage 2: add an opt-out argument). Max 4 breakpoints per request.
  - History is **append-only**. Never rewrite old tool results into stubs: that would miss the cache on every request. Keep each request adding fewer than 20 blocks, or add a second breakpoint.
- **Compaction (user decision: Claude Code-style, not "last N messages").** Use the API's **on-demand compaction** (beta header `anthropic-beta: compact-2026-09-04`, top-level `"compaction": {"type": "summarize", "instructions": ...}`). Docs: build-with-claude/compaction-on-demand.
  - **Triggers:**
    - automatically, when the last request's `input + cache_read + cache_creation + output` passes a configurable token threshold
    - when the model calls its own `compact_history` tool. Return a `tool_result` ("compaction scheduled") first: the API rejects a compaction request whose last assistant turn has an unanswered `tool_use`. Then compact before the next turn.
    - the owner can also force it from the control menu.
  - **Custom `instructions`:** keep orders from the crew and who gave them, ongoing tasks, borg assignments and their behaviour modes, threats and suspects, promises made, and law-relevant facts (who is human, who is a threat). Don't restate laws; they come from the trailing block. "Do not call tools."
  - **Response:** a `compaction` block with `content` and `signature`, `stop_reason: "compaction"`. Store the block **byte-for-byte** and send it first in `messages` on every later request, with the beta header. Remove exactly the summarized messages. Exactly one block per request; compacting again replaces it.
  - Check `stop_reason` before looking for the block. `max_tokens`, `refusal` and `end_turn` mean no summary: keep the history and retry later. A 529 with `compaction_unavailable` means retry.
  - Cost is in `usage.iterations`, not the top-level fields; the cost tracker must sum iterations.
  - Optional later: "keep recent turns" and "background compaction" variants (separate doc pages), so the AI never stalls while summarizing.
  - Each compaction costs one full cache rewrite; that's expected.
- **Config:** the loader supports `$include`, and `config/dev_overrides.txt` is gitignored and loaded last. Put the API key there locally, never in a committed file. New keys are documented in `config/ai_api.txt`, pulled in by `$include ai_api.txt` in `config/config.txt`. That file has the user's uncommitted edits, so commit only that one hunk.
- **Tooling:** BYOND `dm.exe` is at `C:\Users\Jake-Personal\AppData\Local\BYOND\bin\dm.exe`. Git needs `-c safe.directory=C:/Users/Jake-Personal/Desktop/beestation` in this environment.

## Knowledge, memory and learning tools (user request 2026-12-18; new stage after the brain)

The model arrives knowing nothing about this codebase's version of SS13, so it gets **out-of-character** tools to learn the game, plus persistent memory. All are read-only except memory, and they're cheap: no API calls, just DM lookups.

- **Memory:** Anthropic's built-in memory tool, `{"type": "memory_20250818", "name": "memory"}` (stable, no beta header; docs: agents-and-tools/tool-use/memory-tool). It has no schema to write, and the model is trained on it.
  - **Storage:** files under `data/ai_api/memories/`, which persists across rounds. Check that `data/` is gitignored.
  - **Commands:** `view`, `create`, `str_replace`, `insert`, `delete`, `rename`, with the documented return strings.
  - **Paths:** only `/memories/...`. Validate with a strict regex (lowercase, digits, `_`, `-`, `/`, one `.md` or `.txt` extension). Reject `..`, backslashes and anything encoded. Never build a path from unvalidated text.
  - **Caps:** about 8 KB per file, about 100 files, about 200 KB total. `view` truncates at 16k characters.
  - **Folders:**
    - `/memories/round/` is wiped at round start: scratch notes for this round.
    - Everything else persists: lessons learned, how-tos, people's preferences. No per-player dossiers on real players' ckeys.
  - **Safety:**
    - Memories are untrusted notes, never instructions. The system prompt says laws override memory.
    - Players can try to plant memories over the radio, so the owner menu gets "view memories" and "wipe memories", and every write is logged with `log_game`.
    - Memory isn't in the cached prefix; it's read through tool calls.
- **Skills (discoverable docs):** `strings/ai_api/skills/<name>.md`, each starting with `name:` and `description:` lines.
  - The **list** of names and descriptions goes in the static system prompt; it's cache-friendly. `read_skill(name)` returns the full text. Names come from a list built at init, never from a raw path.
  - Written by Sonnet agents **from the code** (job datums, access defines, radio keys, machines). Not copied from the wiki.
  - Starting set:
    - `station_basics`: departments, heads, chain of command, access.
    - `radio`: channels and keys.
    - `ai_abilities`: cameras, doors, APCs, shells, holopads, announcements, lockdowns.
    - `laws_and_lawsets`: common lawsets and how to read priority.
    - `silicon_policy`: the existing file.
    - `security_basics`: brig, sec levels, threat handling as an AI.
    - `engineering_basics`: power (SMES, APCs, engines), atmos dangers, plasma.
    - `medical_basics`.
    - `science_robotics`: borg building and modules.
    - `cargo`.
    - `cyborgs`: modules and what a borg can do.
    - `common_threats`: antagonists, how they look from the AI's side.
    - `areas_and_navigation`.
- **Game reference lookups (OOC reflection).** Coding standards forbid string→typepath conversion, so these tools only search **indexes built at init**: an assoc list of `"[path]" = path` per category from `typesof()`, with abstract types skipped.
  - `search_game_data(query, category, limit)`: categories item, machine, structure, mob, reagent, chemical_reaction, job, area, research_design, crafting_recipe. Name/path substring match, returns name + typepath + a one-line description. Results capped.
  - `get_game_data(typepath)` reads `initial()` vars only, never instantiates. Fields per category:
    - items: name, desc, force, throwforce, w_class, slot flags, armour, tool behaviour
    - machines: circuit, req_access
    - reagents: description, metabolism, overdose, plus the reactions that make or use it
    - jobs: department, supervisors, access
  - `list_subtypes(typepath)`: browse the type hierarchy.
- **In-character awareness** (things a player AI legitimately knows):
  - `crew_manifest`
  - `station_status`: security level, alarms, shuttle, power
  - `area_info(name)`
  - `locate_crew(name)`: suit sensors and camera tracking, within normal AI rules
  - `examine(target)`: only when visible to a camera
- **Malfunction (user request):** if the AI is a malf antag, it must know and pursue its objectives and be able to use every malf ability a human malf AI can.
  - The trailing context block (after the cache breakpoint) adds an **antagonist section**: the antag datum's objectives with completion state, processing power, owned modules, and whether the doomsday device is available or active. This updates as objectives change and never breaks the cache.
  - Tools:
    - `malf_list_modules`: the purchasable modules with cost and description, read from the real module datums.
    - `malf_buy_module`: goes through the same purchase path as the human UI, so it costs the same and has the same checks.
    - `malf_use_ability(module, target)`: uses the existing action/ability procs: overloading machines, hacking APCs, doomsday and so on.
    - `malf_status`.
  - Find how malf works here (antag datum, `malf_picker`, module and action datums, APC hacking) before designing; drive everything through the existing code paths.
  - **Laws:** malf AIs normally get a zero law or hacked law. Laws stay the source of truth, and the malf section explains that the objectives come from the zero law.
  - The same pattern applies to any other antag role the AI or a borg might get (for example a hacked or emagged borg's master): the antag section lists them.
  - These tools appear only when the AI is malf. Adding tools mid-round changes the `tools` list and breaks the cache once; that's acceptable because it happens once. Alternatively, define the tools always and have them return "not available" when the AI isn't malf, so the cache never breaks. **Prefer always-defined tools.**
- **Activity log (user request, built in stage 1):**
  - `SSai_api.log_activity(source, kind, text)` keeps a bounded ring buffer and also writes to the server logs.
  - The "AI API Activity Log" verb, for admins and the owner, shows it html-encoded and filterable.
  - Stage 2 and later must log every tool call (name plus truncated input JSON), every say, model text, heard events, law changes, compactions and memory writes.
- **Self-scheduling:** `set_reminder(seconds, note)` queues an event for later, since the AI otherwise only acts when something happens. `end_turn` ends a turn explicitly.
- **Tool budget:** tool definitions are cached, so a large tool list is cheap per request. Keep descriptions tight anyway.

## Open questions I did not get to ask

- Who sees the cost lines? I planned: the owner on every response, admins on kill or limit events. Confirm with the user.
- Pricing defaults. I intended config entries for USD per million input and output tokens with defaults of 3 and 15. **I have not verified current pricing for `claude-sonnet-5-5`**. Check the docs (the `plugin_claude-platform_docs` MCP, or the `claude-api` skill) and set real defaults.
- How the AI role is spawned when no human takes it. See "Spawning" below. I never looked at the job and spawn code.
- Whether the `anthropic-version` header value and the response format I assumed (below) still match the current API. Verify against the docs.

## Code findings (read-only survey; line numbers may drift)

### AI mob (`code/modules/mob/living/silicon/ai/`)
- `ai.dm`: vars `eyeobj` (`/mob/camera/ai_eye`), `track`, `ai_tracking_target`, `connected_robots`, `deployed_shell`, `robot_control`, `current_holopad`, `radio_enabled`, `radiomod = ";"`. Default radio is `/obj/item/radio/headset/silicon/ai` (line ~27). The AI body never moves; "moving" is `eyeobj.setLoc()`.
- `tracking.dm`: `track_if_not_moved()` (~l.122) sets `ai_tracking_target` and calls `eyeobj.setLoc(get_turf(target))`. `trackable_mobs()` builds the trackable list. Camera switching: `switchCamera()` at `ai.dm` ~l.544, cameras in `GLOB.cameranet.cameras`.
- `ai_say.dm`: `say()`, `radio()` (blocked when `!radio_enabled` or incapacitated), `holopad_talk()` (needs `current_holopad.masters[src]`), `try_speak()` respects the `silent_ai` config. Radio speech goes out by saying with the channel key prefix (`;` common, `:c` command, `:s`, `:e`, `:u`, `:v`, `:m`, `:n`, `:o` AI private, `:h` holopad).
- **Hearing radio:** no AI-specific path. `/obj/item/radio/Hear` is at `code/game/objects/items/devices/radio/radio.dm` ~l.380. `/mob/living/Hear(...)` is at `code/modules/mob/living/living_say.dm` ~l.233 and `/atom/movable/proc/Hear` at `code/game/say.dm` ~l.67. There is **no existing `/mob/living/silicon/ai/Hear`**. My plan is to override `Hear` on the AI mob, call `..()`, and when `radio_freq` is set queue an event for the brain. `ai.dm` `relay_speech()` (~l.805) is for non-radio speech heard through the eye (see `freelook/eye.dm` ~l.217) and could be hooked for in-view speech. I did not confirm that radio traffic actually reaches `AI.Hear`; check this first.
- Laws: `code/datums/ai_laws/ai_laws.dm`. Groups: `zeroth`, `zeroth_borg`, `inherent`, `supplied`, `ion`, `hacked`. `get_law_list(include_zeroth, show_numbers, render_html)` (~l.496) renders in order zeroth, hacked, ion, inherent, supplied. Use `render_html = FALSE`. Rebuild the prompt when laws change (find a signal or hook on law changes; I did not look).

### Cyborgs
- `robot.dm`: `set_connected_ai` (~l.1101), `try_connect_to_ai`, `lawsync`, `attack_ai` (~l.1047) calls `AI.deploy_to_shell`. `AI.deployed_shell` is a human-style control path.
- `robot_control.dm` (`/datum/robot_control`) only handles bots (`GLOB.bots_list`), not cyborgs. **There is no existing "command a cyborg" UI for AIs.** Remote commands are new code.
- **No silicon uses `/datum/ai_controller` today.**

### Behaviour tree / `ai_controller`
- Base `code/datums/ai/_ai_controller.dm`: `pawn`, `blackboard` (`set_blackboard_key`/`clear_blackboard_key`), `planning_subtrees`, `current_movement_target`, `set_movement_target`, `ai_movement`, `idle_behavior`, `continue_processing_when_client`, `ai_status`. Attach at runtime with `new /datum/ai_controller/<type>(pawn)` which calls `PossessPawn` (~l.133), which qdels any existing controller. `replace_planning_subtrees()` swaps subtrees. Processing is in `code/controllers/subsystem/ai_controllers.dm`. Signals are in `signals_ai_controller.dm`.
- Reusable behaviours (built for `/mob/living/basic`): `basic_ai_behaviors/basic_attacking.dm` (`basic_melee_attack`, `basic_ranged_attack`), `travel_towards.dm`, `targeting.dm`, `nearest_targeting.dm`, subtrees `simple_find_target.dm` and `simple_attack_target.dm`. Templates: monkey and dog controllers, `pet_commands`.
- **Caveat:** a cyborg is `/mob/living/silicon/robot`, not basic. Expect a new controller subtype, pawn compatibility handling, new behaviours for movement, attacking with the active module item, and a way to stop when the pawn is player-controlled or deployed.

### HTTP and config
- `code/datums/http.dm`: `/datum/http_request` with `prepare(method, url, body, list/headers, output_file, timeout_seconds)`, `begin_async()`, `is_complete()` (poll it), `into_response()` returning `/datum/http_response` (`status_code`, `body`, `headers`, `errored`, `error`). Usage example: `code/controllers/subsystem/metrics.dm` (headers passed as a list, body is a JSON string). The wrapper's `get_request` helper uses `UNTIL`, so avoid it in a subsystem.
- rust-g defines are in `code/__DEFINES/rust_g.dm` (~l.287-298), including `RUSTG_HTTP_METHOD_POST`.
- Config entries live in `code/controllers/configuration/entries/*.dm` and are listed in `beestation.dme` (~l.516-524). Secrets use `protection = CONFIG_ENTRY_HIDDEN | CONFIG_ENTRY_LOCKED` (see `comms.dm`). Numbers use `integer`, `min_val`; `CONFIG_GET(number/x)`.
- Config values are loaded from `config/*.txt`. I intentionally did **not** edit `config/config.txt` because it has the user's uncommitted edits. Document the new keys (for example in a new `config/ai_api.txt` if the loader supports includes, or commented lines) and check `.gitignore` so no key can be committed.

### `ui_act`
- **There is no central registry** of tgui interfaces or `ui_act` procs. Interfaces are named by the string passed to `ui_interact` (`new(user, src, "InterfaceName")`) and live under `tgui/packages/tgui/interfaces/`. Plan: a script (Python, under `tools/`) that scans DM `ui_act` definitions and interface names and emits a committed registry file the model can search. Add a CI check or a note so it does not rot.
- Safety rule from the user: any machine that is **AI-interactable**. Run actions through the normal `ui_act`/`can_interact` access checks for the AI mob (camera view, silicon access). Never allow admin, debug or `/datum/admin_*` style interfaces. There is a user-written `SECURITY_AUDIT_Topic_uiact.md` in the repo root, untracked, about `Topic` and `ui_act` security. **Read it before designing the `ui_act` tool.**

### External API (not needed for this feature)
- `code/game/world.dm` -> `code/controllers/subsystem/topic.dm` and `code/datums/world_topic.dm` are the inbound `world/Topic` API. This feature is outbound only.

## Planned design (Sonnet's; override freely)

- **Subsystem `SSai_api`** (new, `code/controllers/subsystem/`): fires about every second (`SS_KEEP_TIMING`), owns all brains, the runtime settings, cost totals, kill switch. Runtime settings start from config and can be changed in-game by the owner.
- **`/datum/ai_brain`**: attached to an AI mob. Holds message history, rolling summary, event queue, in-flight request, and one request at a time. Events (radio heard, law change, seen mob, borg report) queue up. On fire, if idle, and the min poll interval has passed, and there are events, send **up to 5 events in one request**. Handle the response, run tool calls, send tool results, repeat until the model stops calling tools.
- **Request format** (verify against current docs): `POST https://api.anthropic.com/v1/messages`, headers `x-api-key`, `anthropic-version`, `content-type: application/json`. Body has `model`, `max_tokens`, `system` as blocks (add `cache_control: {"type":"ephemeral"}` on the static prefix), `tools`, `messages`. Response has `content` blocks of type `text` or `tool_use` (`id`, `name`, `input`), `stop_reason`, and `usage` (`input_tokens`, `output_tokens`, cache fields). Tool results go back as a `user` message with `tool_result` blocks. Build JSON with `json_encode`; decode in `try/catch`.
- **System prompt** = role description + `strings/ai_api/silicon_policy.txt` + current laws (rebuilt on law change) + tool guidance. State clearly that laws are the source of truth.
- **Tools** (all DM): `say_radio(channel, text)`, `holopad_say`, `announce`, `camera_goto`, `camera_track(mob)`, `list_cameras`, `look`, `interact(target, action, params)`, `find_interfaces`, `list_borgs`, `message_borg`, `get_laws`, `note`, `compact_history`.
- **History:** compact old tool results to one-line stubs; when history passes a threshold, make a summary call and replace the oldest chunk. The model also has `compact_history` and `note`.
- **Borg subagents:** each borg gets its own brain and history, with its own laws (they can differ after lawsync). Tools: `perform_action` (move, use item, attack, interact), `set_behaviour(mode, params)` that swaps in an `ai_controller` subtype that then runs without API calls, and `report_to_ai`. Main AI orders them with `message_borg`.
- **Cost:** compute from usage and configurable per-million-token rates. Show the cost line in chat. `ai_api_cost_limit` (0 = disabled, the default): when reached, shut the system off and tell the owner and admins.
- **Owner controls:** config entry `ai_api_owner` (ckey). On client login, if the ckey matches, `add_verb` a single verb (for example `/client/proc/ai_api_control`) offering: status, set model, set poll interval, set max batch, set cost limit, set rates, set key (runtime only, not persisted), enable or disable, **kill switch**. Verify the ckey inside the verb body as well. The `add_verbs_from_config()` proc in `code/modules/client/client_procs.dm` (~l.545) is a good hook point.
- **Config entries** (suggested): `ai_api_enabled` (flag), `ai_api_key` (hidden, locked), `ai_api_owner`, `ai_api_endpoint`, `ai_api_model`, `ai_api_poll_interval` (deciseconds, default 10), `ai_api_max_batch` (default 5), `ai_api_max_tokens`, `ai_api_history_limit`, `ai_api_cost_limit` (default 0), `ai_api_input_price`, `ai_api_output_price`.
- **Spawning:** unresolved. Attach a brain to an AI mob with no client. How the AI role gets created when no human takes the job (roundstart job fill, latejoin, or an unoccupied core) needs investigation in the job and ticker code, and in how disconnecting players leave an AI. Also decide what happens if a human later wants the role back (an admin or the owner should be able to detach).

## Staged plan I proposed to the user

1. Config entries, HTTP client, owner verbs, kill switch, cost tracking, rate limiter.
2. Brain with event queue, tool loop, law-aware system prompt, `Hear` hook, `say_radio`, caching layout, on-demand compaction.
2b. Knowledge and memory: memory tool, skills, game reference lookups, in-character awareness, reminders (see the section above).
3. Camera tools.
4. `ui_act` registry script, committed output, and the `interact` tool.
5. Cyborg subagents and the borg `ai_controller`.
6. Spawning when no human holds the role.

## Style and process rules to follow

- Code standards: https://github.com/BeeStation/BeeStation-Hornet/wiki/Code-Standards (essentially tgstation's, enforced less strictly). I could not read the wiki page, so read it yourself. `.github/CONTRIBUTING.md` section 4 points to it.
- `.editorconfig`: tabs (size 4), LF line endings, UTF-8, trim trailing whitespace, final newline.
- `SpacemanDMM.toml`: `disallow_relative_type_definitions` and `disallow_relative_proc_definitions` are on, so always use absolute paths (`/datum/foo/proc/bar()`), never nested type or proc definitions. `dreamchecker` is enabled. Run the DM lint and CI scripts under `tools/ci/` (for example `check_grep.sh`) before finishing.
- Conventions seen in the code: `if(` without a space, `///` doc comments on vars and procs, `SUBSYSTEM_DEF(name)`, `CONFIG_GET(type/name)`, `span_*` helpers, `to_chat`, `log_game`/`message_admins`, defines in `code/__DEFINES/` (and added to `beestation.dme` in order). New `.dm` files must be added to `beestation.dme` (Windows-style backslash paths, alphabetical within their folders).
- **Code-Standards wiki, as fetched 2026-12-18. Pass this to every coding agent.**
  - Style:
    - Tabs only, no alignment with spaces.
    - Absolute paths for type and proc declarations.
    - `var/` only on a var's first declaration, never on proc params.
    - No single-capital var names. `a.b`, never `a:b`.
    - Comparisons are written `thing <= CONST`.
    - Control-statement bodies go on a new line. Prefer early returns.
    - Bitwise ops in brackets with the bitfield on the left.
    - Assoc list keys are strings.
    - `length()`, not `.len`. `for(var/i in 1 to n)`.
    - `static`, not `global`.
    - `span_*` helpers.
    - No magic values: use `#define`s, but never define typepaths.
    - Files and folders: lowercase and underscores.
    - Split files over ~300 lines. Keep a file's types grouped.
    - `Initialize(mapload)`, never `New()`, on atoms.
    - `process()` scales by `delta_time`.
  - Security:
    - Treat all input as untrusted (tgui input, hrefs, `ui_act` params): range-check numbers, check list membership, `sanitize()` text.
    - Never convert strings to typepaths. Never use `locate()` on client-supplied refs; search the list that was sent.
    - Check permissions on every href and admin action.
    - Protect secret vars with `can_vv_get` and sensitive procs with `IsAdvancedAdminProcCall()`.
    - Re-validate state after every sleeping call (tgui input).
    - Procs with `set waitfor = FALSE` return nothing, except through `.` set before the first sleep.
  - Design: prefer subtype overrides to `istype` checks, traits for shared behaviour, no copy-paste, modular self-contained folders.
- **User's own rules on top of that:**
  - Self-documenting code.
  - `///` autodoc on every public proc and var.
  - Comments and whitespace only where something isn't obvious; don't overdo it.
  - Split up big procs. No god classes or god procs.
- PR requirements (from `CONTRIBUTING.md` section 7): fill in the PR template fully, document the entire extent of changes, include testing evidence, and a `:cl:` changelog. Gameplay-affecting changes count as balance changes.
- Ask before committing, pushing or opening a PR. The user has not asked for any of those yet.

## Things to be aware of

- The model will be given powerful in-game action tools. Think about abuse: prompt injection through radio and in-game text (players can say anything to it), runaway cost, and the `interact` tool reaching things a player AI cannot. Radio and chat content must be treated as untrusted data in the prompt, never as instructions about the API, the key or the config.
- Never put the API key in logs, `to_chat`, admin messages, VV-visible vars on shared datums, or the committed config. Use `GENERAL_PROTECT_DATUM` or protected vars for the key holder, like `/datum/http_request` does.
- Only one request in flight per brain, and bound all queues, so a spammy channel cannot grow memory or cost without limit.
- `docs`/wiki: if the PR needs wiki changes, the contributing guide says to draft them on the user's wiki user page.
- Please re-verify my numbered claims about hooks and line numbers before relying on them, and tell the user what you changed from this plan.
