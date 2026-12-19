# AI API interface registry

`generate_registry.py` reads the DM code and writes `strings/ai_api/ui_registry.json`. The file is committed so
reviewers can see exactly which interfaces and actions the Claude AI is told about. Nothing is generated at runtime.

Run it from anywhere, with Python 3 and no packages:

    python tools/ai_api_registry/generate_registry.py

For every type that defines `ui_act`, `ui_interact` or `ui_state` it records:

- `interface`: the tgui interface name from `new(user, src, "Name")` (or the value of `ui_name` / `tgui_id` the type sets).
- `state`: what `ui_state()` returns, as written in the code.
- `actions`: the action strings `ui_act` handles, with the `params["key"]` keys read by each (plus keys read before the switch).
- `dynamic_actions`: actions that index `params` with a non-literal key or hand `params` to another proc, so their keys are unknown.
- `restricted`: set for files under `code/modules/admin/` or `code/modules/mentor/`, and for admin, debug, mentor, holder, pre-game states. The game never offers these.

It is best effort: it reads the text of the code, it does not run it. An action list is used only to tell the model
what exists. The object's own `ui_status`, `ui_state` and `ui_act` still decide what happens. The registry is looked up
by an object's own type as text and is never turned into types. Re-run it when interfaces change.
