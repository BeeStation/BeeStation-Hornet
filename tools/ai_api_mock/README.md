# AI API mock server

Offline stand-in for the Anthropic Messages API, for testing `SSai_api` without spending money. Python 3, standard library only.

## Run

    python tools/ai_api_mock/mock_server.py [port] [--mode MODE]

Default port is 8787, listening on 127.0.0.1 only. `POST /v1/messages` is the only route.

Modes:

- `text` (default): replies "OK".
- `tool_use`: returns one `tool_use` block for the first tool in the request's `tools` (empty input).
- `script --script FILE`: serves the lines of a JSONL file in order (the last line repeats). Each line is either a full message or `{"content": [...]}`.
- `error429` (sends `retry-after: 3`), `error500`, `error401`.
- `slow --slow-seconds N`: sleeps N seconds, then replies "OK".

The mock requires the `x-api-key`, `anthropic-version` and `content-type: application/json` headers and a JSON body with `model`, `max_tokens` and `messages`. It rejects `temperature`, `top_p` and `top_k` with a 400. Each accepted request body is printed; header names are printed but the key value is masked.

## Point the game at it

Put this in `config/dev_overrides.txt` (gitignored, loaded last):

    AI_API_ENDPOINT http://127.0.0.1:8787/v1/messages
    AI_API_KEY dummy-key

Alternatively, use "Set API key" in the AI API Control verb and "Send test request".
