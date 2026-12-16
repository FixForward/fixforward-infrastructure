import json
import os
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

MODE = os.getenv("MOCK_AI_MODE", "success")
PORT = int(os.getenv("PORT", "8080"))
attempts = 0


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *_):
        return

    def send_json(self, status, payload):
        body = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/health":
            self.send_json(200, {"status": "UP", "mode": MODE})
            return
        self.send_json(404, {"error": "not_found"})

    def do_POST(self):
        global attempts
        length = int(self.headers.get("Content-Length", "0"))
        self.rfile.read(length)
        if self.path.endswith("/embeddings"):
            self.send_json(200, {"data": [{"embedding": [0.0] * 1536, "index": 0}], "usage": {"total_tokens": 1}})
            return
        if not self.path.endswith("/chat/completions"):
            self.send_json(404, {"error": "not_found"})
            return
        attempts += 1
        if MODE == "timeout":
            time.sleep(30)
            return
        if MODE == "malformed":
            self.send_json(200, {"unexpected": True})
            return
        if MODE == "retry" and attempts == 1:
            self.send_json(503, {"error": {"message": "deterministic transient failure"}})
            return
        content = '{"answer":"Deterministic J7 mock response","confidence":0.99}'
        self.send_json(200, {"id": "j7-mock", "choices": [{"index": 0, "message": {"role": "assistant", "content": content}, "finish_reason": "stop"}], "usage": {"prompt_tokens": 1, "completion_tokens": 1, "total_tokens": 2}})


ThreadingHTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
