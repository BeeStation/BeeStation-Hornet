#!/usr/bin/env python3
"""Offline mock of the Anthropic Messages API, for testing the AI API subsystem.

Standard library only. Run `python mock_server.py --help` for options.
"""
import argparse
import json
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ENDPOINT_PATH = "/v1/messages"
REQUIRED_HEADERS = ("x-api-key", "anthropic-version", "content-type")
REQUIRED_FIELDS = ("model", "max_tokens", "messages")
FORBIDDEN_FIELDS = ("temperature", "top_p", "top_k")
CHARS_PER_TOKEN = 4
MODES = ("text", "tool_use", "script", "error429", "error500", "error401", "slow")
SECRET_HEADERS = ("x-api-key", "authorization")

print_lock = threading.Lock()


class MockConfig:
    """Settings chosen on the command line, shared by all requests."""

    mode = "text"
    slow_seconds = 5.0
    script_path = None
    script_responses = []
    script_index = 0
    script_lock = threading.Lock()


class ApiError(Exception):
    """An error response to send back to the caller."""

    def __init__(self, status, error_type, message, headers=None):
        super().__init__(message)
        self.status = status
        self.error_type = error_type
        self.message = message
        self.headers = headers or {}


def log(text):
    """Prints a line without interleaving between threads."""
    with print_lock:
        print(text, flush=True)


def validate_headers(headers):
    """Raises ApiError if a required header is missing."""
    for name in REQUIRED_HEADERS:
        if headers.get(name) is None:
            raise ApiError(400, "invalid_request_error", "Missing required header: " + name)
    if "application/json" not in headers.get("content-type", "").lower():
        raise ApiError(400, "invalid_request_error", "content-type must be application/json")


def validate_body(raw_body):
    """Parses the body and checks required and forbidden fields. Returns the decoded dict."""
    try:
        body = json.loads(raw_body)
    except (ValueError, UnicodeDecodeError):
        raise ApiError(400, "invalid_request_error", "Request body is not valid JSON")
    if not isinstance(body, dict):
        raise ApiError(400, "invalid_request_error", "Request body must be a JSON object")
    for field in REQUIRED_FIELDS:
        if field not in body:
            raise ApiError(400, "invalid_request_error", field + ": Field required")
    for field in FORBIDDEN_FIELDS:
        if field in body:
            raise ApiError(400, "invalid_request_error", field + " is not supported by this API version")
    return body


def estimate_tokens(text):
    """Fake token count derived from text length."""
    return max(1, len(text) // CHARS_PER_TOKEN)


def build_usage(raw_body, content):
    """Builds the usage block from the sizes of request and reply."""
    return {
        "input_tokens": estimate_tokens(raw_body),
        "output_tokens": estimate_tokens(json.dumps(content)),
        "cache_creation_input_tokens": 0,
        "cache_read_input_tokens": 0,
    }


def build_message(body, raw_body, content, stop_reason):
    """Builds a response matching the real Messages API shape."""
    return {
        "id": "msg_mock_%d" % time.time_ns(),
        "type": "message",
        "role": "assistant",
        "model": body["model"],
        "content": content,
        "stop_reason": stop_reason,
        "stop_sequence": None,
        "usage": build_usage(raw_body, content),
    }


def text_message(body, raw_body, text="OK"):
    """A plain text reply."""
    return build_message(body, raw_body, [{"type": "text", "text": text}], "end_turn")


def tool_use_message(body, raw_body):
    """Calls the first tool named in the request, or falls back to text if there are none."""
    tools = body.get("tools") or []
    if not tools or not isinstance(tools[0], dict):
        return text_message(body, raw_body)
    block = {
        "type": "tool_use",
        "id": "toolu_mock_%d" % time.time_ns(),
        "name": tools[0].get("name", "unknown"),
        "input": {},
    }
    return build_message(body, raw_body, [block], "tool_use")


def load_script(path):
    """Reads a JSONL file of canned responses."""
    with open(path, "r", encoding="utf-8") as handle:
        return [json.loads(line) for line in handle if line.strip()]


def script_message(body, raw_body):
    """Serves the next canned response. A response may be a full message or just {"content": [...]}."""
    with MockConfig.script_lock:
        if not MockConfig.script_responses:
            raise ApiError(500, "api_error", "Script file is empty")
        index = min(MockConfig.script_index, len(MockConfig.script_responses) - 1)
        MockConfig.script_index += 1
        canned = MockConfig.script_responses[index]
    if "type" in canned and "usage" in canned:
        return canned
    content = canned.get("content", [{"type": "text", "text": "OK"}])
    stop_reason = canned.get("stop_reason") or ("tool_use" if any(b.get("type") == "tool_use" for b in content) else "end_turn")
    return build_message(body, raw_body, content, stop_reason)


def slow_message(body, raw_body):
    """Sleeps, then replies with text."""
    time.sleep(MockConfig.slow_seconds)
    return text_message(body, raw_body)


def build_response(body, raw_body):
    """Dispatches on the configured mode. Raises ApiError for the error modes."""
    mode = MockConfig.mode
    if mode == "error429":
        raise ApiError(429, "rate_limit_error", "Mock rate limit reached", {"retry-after": "3"})
    if mode == "error500":
        raise ApiError(500, "api_error", "Mock internal server error")
    if mode == "error401":
        raise ApiError(401, "authentication_error", "invalid x-api-key")
    if mode == "tool_use":
        return tool_use_message(body, raw_body)
    if mode == "script":
        return script_message(body, raw_body)
    if mode == "slow":
        return slow_message(body, raw_body)
    return text_message(body, raw_body)


def log_request(headers, body):
    """Prints header names (never the key value) and the pretty body."""
    names = ", ".join(
        "%s: ***" % name if name in SECRET_HEADERS else name for name in sorted(headers.keys())
    )
    log("--- request ---\nheaders: " + names + "\n" + json.dumps(body, indent=2))


class MockHandler(BaseHTTPRequestHandler):
    """HTTP handler. Only POST /v1/messages is served."""

    def do_POST(self):
        """Validates, then builds and sends the response."""
        try:
            if self.path.split("?")[0] != ENDPOINT_PATH:
                raise ApiError(404, "not_found_error", "Unknown path: " + self.path)
            headers = {key.lower(): value for key, value in self.headers.items()}
            raw_body = self.rfile.read(int(headers.get("content-length", 0)))
            validate_headers(headers)
            body = validate_body(raw_body)
            log_request(headers, body)
            self.send_json(200, build_response(body, raw_body.decode("utf-8")))
        except ApiError as error:
            self.send_error_response(error)

    def send_error_response(self, error):
        """Sends an API-shaped error."""
        log("responding with error %d: %s" % (error.status, error.message))
        payload = {"type": "error", "error": {"type": error.error_type, "message": error.message}}
        self.send_json(error.status, payload, error.headers)

    def send_json(self, status, payload, extra_headers=None):
        """Writes a JSON response."""
        data = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(data)))
        for name, value in (extra_headers or {}).items():
            self.send_header(name, value)
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, format, *args):
        """Silences the default access log; requests are logged by log_request."""


def parse_args(argv):
    """Parses command line arguments."""
    parser = argparse.ArgumentParser(description="Mock Anthropic Messages API")
    parser.add_argument("port", nargs="?", type=int, default=8787)
    parser.add_argument("--mode", choices=MODES, default="text")
    parser.add_argument("--script", help="JSONL file for --mode script")
    parser.add_argument("--slow-seconds", type=float, default=5.0, help="delay for --mode slow")
    return parser.parse_args(argv)


def main(argv):
    """Starts the server."""
    args = parse_args(argv)
    MockConfig.mode = args.mode
    MockConfig.slow_seconds = args.slow_seconds
    if args.mode == "script":
        if not args.script:
            sys.exit("--mode script needs --script FILE")
        MockConfig.script_responses = load_script(args.script)
    server = ThreadingHTTPServer(("127.0.0.1", args.port), MockHandler)
    log("Mock API on http://127.0.0.1:%d%s (mode %s)" % (args.port, ENDPOINT_PATH, args.mode))
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main(sys.argv[1:])
