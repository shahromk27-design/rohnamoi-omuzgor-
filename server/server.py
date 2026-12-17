"""Optional same-origin gateway for the Flutter web build, OpenAI and Zoom."""
import argparse
import base64
import hmac
import json
import os
import threading
import webbrowser
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import urllib.error
import urllib.parse
import urllib.request


class ProviderError(Exception):
    pass


def provider(url, *, token=None, data=None, auth=None):
    headers = {"Accept": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    if auth:
        headers["Authorization"] = "Basic " + base64.b64encode(auth.encode()).decode()
        headers["Content-Type"] = "application/x-www-form-urlencoded"
    if data is not None:
        headers["Content-Type"] = "application/json"
    request = urllib.request.Request(
        url, data=None if data is None else json.dumps(data).encode(),
        headers=headers, method="POST",
    )
    try:
        # External URLs are fixed by the application. No credential-containing redirects.
        opener = urllib.request.build_opener(NoRedirect)
        with opener.open(request, timeout=23) as response:
            return json.load(response)
    except (urllib.error.URLError, TimeoutError, ValueError, OSError) as error:
        raise ProviderError from error


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


class Handler(SimpleHTTPRequestHandler):
    root = Path(__file__).resolve().parents[1] / "build" / "web"

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(self.root), **kwargs)

    def header_origin(self):
        origin = self.headers.get("Origin", "")
        if origin in os.environ.get("ROHNAMOI_ALLOWED_ORIGINS", "").split():
            self.send_header("Access-Control-Allow-Origin", origin)
            self.send_header("Vary", "Origin")

    def json_response(self, code, content):
        body = json.dumps(content, ensure_ascii=False).encode()
        self.send_response(code)
        self.header_origin()
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_OPTIONS(self):
        self.send_response(204)
        self.header_origin()
        self.send_header("Access-Control-Allow-Methods", "POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Authorization, Content-Type")
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_GET(self):
        if self.path == "/api/health":
            self.json_response(200, {"status": "ready"})
            return
        super().do_GET()

    def list_directory(self, path):
        self.send_error(404)
        return None

    def do_POST(self):
        if self.path not in ("/api/ai", "/api/zoom"):
            return self.json_response(404, {"error": "not_found"})
        if not (token := os.environ.get("ROHNAMOI_API_TOKEN")) or len(token) < 24:
            return self.json_response(503, {"error": "not_configured"})
        supplied = self.headers.get("Authorization", "").encode("utf-8")
        if not hmac.compare_digest(supplied, ("Bearer " + token).encode()):
            return self.json_response(401, {"error": "unauthorized"})
        try:
            size = int(self.headers.get("Content-Length", "0"))
            if not 1 <= size <= 24576:
                raise ValueError
            data = json.loads(self.rfile.read(size))
            if not isinstance(data, dict):
                raise ValueError
            if self.path == "/api/ai":
                return self.ai(data)
            return self.zoom(data)
        except (ValueError, TypeError):
            return self.json_response(400, {"error": "invalid_input"})
        except (ProviderError, KeyError, AttributeError):
            return self.json_response(502, {"error": "provider_unavailable"})

    def ai(self, data):
        key = os.environ.get("OPENAI_API_KEY")
        model = os.environ.get("OPENAI_MODEL")
        if not key or not model:
            return self.json_response(503, {"error": "not_configured"})
        prompt = data.get("prompt")
        if not isinstance(prompt, str) or not 1 <= len(prompt.strip()) <= 8000:
            raise ValueError
        result = provider("https://api.openai.com/v1/responses", token=key, data={
            "model": model, "input": prompt, "max_output_tokens": 2000, "store": False,
            "instructions": "Ба тоҷикӣ пешнависи таълимӣ навис. Далел ва ҳуҷҷати расмии номаълумро насоз.",
        })
        text = "\n".join(
            item["text"]
            for output in result.get("output", []) if output.get("type") == "message"
            for item in output.get("content", []) if item.get("type") == "output_text"
        )
        if not text.strip():
            raise ProviderError
        return self.json_response(200, {"text": text})

    def zoom(self, data):
        env = [os.environ.get(name) for name in (
            "ZOOM_ACCOUNT_ID", "ZOOM_CLIENT_ID", "ZOOM_CLIENT_SECRET", "ZOOM_HOST_USER",
        )]
        if not all(env):
            return self.json_response(503, {"error": "not_configured"})
        topic = data.get("topic")
        if not isinstance(topic, str) or not 1 <= len(topic.strip()) <= 160:
            raise ValueError
        account, client, secret, user = env
        query = urllib.parse.urlencode({"grant_type": "account_credentials", "account_id": account})
        token = provider("https://zoom.us/oauth/token?" + query, auth=client + ":" + secret)["access_token"]
        user = urllib.parse.quote(user, safe="")
        meeting = provider(f"https://api.zoom.us/v2/users/{user}/meetings", token=token, data={
            "topic": topic.strip(), "type": 1, "settings": {"waiting_room": True, "join_before_host": False},
        })
        return self.json_response(200, {name: meeting[name] for name in ("start_url", "join_url")})


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--bind", default="127.0.0.1")
    parser.add_argument("--port", default=8080, type=int)
    parser.add_argument("--web", type=Path, default=Handler.root)
    parser.add_argument("--open", action="store_true", help="open the local app in a browser")
    args = parser.parse_args()
    Handler.root = args.web.resolve()
    server = ThreadingHTTPServer((args.bind, args.port), Handler)
    server.daemon_threads = True
    url = f"http://{args.bind}:{server.server_port}"
    print(f"Роҳнамои омӯзгор · {url}", flush=True)
    if args.open and args.bind in ("127.0.0.1", "localhost"):
        timer = threading.Timer(0.25, webbrowser.open, (url,))
        timer.daemon = True
        timer.start()
    server.serve_forever()


if __name__ == "__main__":
    main()
