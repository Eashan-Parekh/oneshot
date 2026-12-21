"""Local stand-in for the Claude API, for tests. Never contacts the network.

usage: fake_api.py PORT LIMIT_SECONDS LOG STEPS_FILE
For LIMIT_SECONDS every request gets a 5-hour usage limit error; "12@FILE" starts
those 12 seconds when FILE appears, "12@~TEXT" at the first request containing TEXT. Otherwise the "model" plays STEPS_FILE, a JSON list indexed by assistant turns so far: a string runs as a Bash command, null ends the turn,
and a list holds tool calls made together, each {"name": tool, "input": {...}}.
A JSON object holds one list per conversation: the key is a word found in its messages, "" is for all others.
"""
import http.server, json, os, sys, time

port, log = int(sys.argv[1]), open(sys.argv[3], "a", buffering=1)
limit, _, trigger = sys.argv[2].partition("@")
steps, start = json.load(open(sys.argv[4])), time.time()
steps = steps if isinstance(steps, dict) else {"": steps}


seen = {}  # limit form TEXT~SECONDS: starts at the first request that contains TEXT


def reset_time(body=""):
    if trigger.startswith("~"):
        if trigger[1:] in body:
            seen.setdefault("at", time.time())
        return int(seen["at"] + float(limit)) + 1 if "at" in seen else 0
    if not float(limit) or trigger and not os.path.exists(trigger):
        return 0
    return int((os.path.getmtime(trigger) if trigger else start) + float(limit)) + 1


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *args):
        pass

    def reply(self, status, body, headers):
        self.send_response(status)
        for key, value in {**headers, "content-length": str(len(body))}.items():
            self.send_header(key, value)
        self.end_headers()
        self.wfile.write(body)

    def do_HEAD(self):
        self.reply(200, b"", {})

    def do_GET(self):
        self.reply(404, b"{}", {"content-type": "application/json"})

    def do_POST(self):
        request = json.loads(self.rfile.read(int(self.headers.get("content-length") or 0)) or b"{}")
        messages, main = request.get("messages", []), any(t.get("name") == "Bash" for t in request.get("tools") or [])
        turn = sum(m["role"] == "assistant" for m in messages)
        try: session = json.loads((request.get("metadata") or {}).get("user_id") or "{}").get("session_id")
        except ValueError: session = None
        entry = {"t": round(time.time() - start, 1), "session": session, "main": main, "turn": turn, "model": request.get("model"),
                 "effort": (request.get("output_config") or {}).get("effort"), "lists_max": "oneshot-max" in json.dumps(request), "last": json.dumps(messages[-1:])[-700:]}
        if time.time() < (reset := reset_time(json.dumps(messages))) and "HANDOFF" not in json.dumps(messages):
            log.write(json.dumps({**entry, "status": 429}) + "\n")
            unified = "anthropic-ratelimit-unified-"
            headers = {"content-type": "application/json", "retry-after": str(max(1, int(reset - time.time()))),
                       unified + "status": "rejected", unified + "representative-claim": "five_hour", unified + "reset": str(reset),
                       unified + "5h-status": "rejected", unified + "5h-reset": str(reset), unified + "5h-utilization": "1.0",
                       unified + "overage-status": "rejected", unified + "overage-disabled-reason": "org_level_disabled"}
            error = {"type": "error", "error": {"type": "rate_limit_error", "message": "usage limit (fake)"}}
            return self.reply(429, json.dumps(error).encode(), headers)
        log.write(json.dumps({**entry, "status": 200}) + "\n")
        play = next(v for k, v in sorted(steps.items(), reverse=True) if k in json.dumps(messages))
        step = play[turn] if main and turn < len(play) else None
        calls = [{"name": "Bash", "input": {"command": step, "description": "test step"}}] if isinstance(step, str) else step or []
        blocks = [({"type": "tool_use", "id": f"toolu_{turn}" + (f"_{i}" if i else ""), "name": c["name"], "input": {}},
                   {"type": "input_json_delta", "partial_json": json.dumps(c["input"])}) for i, c in enumerate(calls)]
        stop = "tool_use" if blocks else "end_turn"
        blocks = blocks or [({"type": "text", "text": ""}, {"type": "text_delta", "text": f"turn {turn} over"})]
        message = {"id": f"msg_{time.time_ns()}", "type": "message", "role": "assistant", "model": request.get("model", "x"),
                   "content": [], "stop_reason": None, "stop_sequence": None, "usage": {"input_tokens": 10, "output_tokens": 1}}
        if not request.get("stream"):
            message.update(content=[{"type": "text", "text": "ok"}], stop_reason="end_turn")
            return self.reply(200, json.dumps(message).encode(), {"content-type": "application/json"})
        events = [("message_start", {"message": message})]
        for i, (block, delta) in enumerate(blocks):
            events += [("content_block_start", {"index": i, "content_block": block}), ("content_block_delta", {"index": i, "delta": delta}),
                       ("content_block_stop", {"index": i})]
        events += [("message_delta", {"delta": {"stop_reason": stop, "stop_sequence": None}, "usage": {"output_tokens": 5}}), ("message_stop", {})]
        body = "".join(f"event: {name}\ndata: {json.dumps({'type': name, **data})}\n\n" for name, data in events)
        self.reply(200, body.encode(), {"content-type": "text/event-stream"})


http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
