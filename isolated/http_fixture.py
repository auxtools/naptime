from contextlib import ExitStack
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import os
import ssl
import subprocess
import sys
import threading
from urllib.parse import parse_qs, urlsplit


_RENDEZVOUS_LOCK = threading.Lock()
_RENDEZVOUS_EVENTS = {}


def _get_event(pair_id):
    with _RENDEZVOUS_LOCK:
        ev = _RENDEZVOUS_EVENTS.get(pair_id)
        if ev is None:
            ev = threading.Event()
            _RENDEZVOUS_EVENTS[pair_id] = ev
        return ev


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *args):
        pass

    def _send_fixed(self, status, body):
        self.send_response(status)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Connection", "close")
        self.end_headers()
        self.wfile.write(body)

    def _send_chunked(self, chunks):
        self.send_response(200)
        self.send_header("Transfer-Encoding", "chunked")
        self.send_header("Connection", "close")
        self.end_headers()
        for chunk in chunks:
            self.wfile.write(f"{len(chunk):x}\r\n".encode("ascii") + chunk + b"\r\n")
        self.wfile.write(b"0\r\n\r\n")

    def do_GET(self):
        parsed = urlsplit(self.path)
        path = parsed.path
        params = parse_qs(parsed.query)
        if path == "/secure" and isinstance(self.connection, ssl.SSLSocket):
            self._send_fixed(200, b"secure")
        elif path == "/fixed":
            tag = params.get("tag", [None])[0]
            body = tag.encode("ascii") if tag else b"fixed-body-payload"
            self._send_fixed(200, body)
        elif path == "/chunked/single":
            self._send_chunked([b"single-chunk-body"])
        elif path == "/chunked/multi":
            self._send_chunked([b"alpha-", b"beta-", b"gamma"])
        elif path == "/rendezvous/first":
            pair_id = params.get("pair", ["default"])[0]
            ev = _get_event(pair_id)
            overlapped = ev.wait(timeout=2.0)
            state = "overlap" if overlapped else "no_overlap"
            self._send_fixed(200, f"first:{pair_id}:{state}".encode("ascii"))
        elif path == "/rendezvous/second":
            pair_id = params.get("pair", ["default"])[0]
            ev = _get_event(pair_id)
            self._send_fixed(200, f"second:{pair_id}".encode("ascii"))
            ev.set()
        else:
            self._send_fixed(404, b"missing")

    def do_POST(self):
        data = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        valid = self.path == "/echo" and b"value" in data and b"apple" in data
        self._send_fixed(200 if valid else 400, b"posted" if valid else b"invalid")


def listen(stack, context=None):
    server = stack.enter_context(ThreadingHTTPServer(("127.0.0.1", 0), Handler))
    if context:
        server.socket = context.wrap_socket(server.socket, server_side=True)
    thread = threading.Thread(target=server.serve_forever, args=(0.05,))
    thread.start()
    stack.callback(thread.join)
    stack.callback(server.shutdown)
    return server.server_port


with ExitStack() as stack:
    command = sys.argv[1:]
    env = dict(os.environ, NO_PROXY="127.0.0.1", no_proxy="127.0.0.1")
    command[-1] += f"&port={listen(stack)}"
    cert = env.pop("NAPTIME_TEST_CERT", None)
    key = env.pop("NAPTIME_TEST_KEY", None)
    if cert or key:
        context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        context.load_cert_chain(cert, key)
        env.update(SSL_CERT_FILE=cert, CURL_CA_BUNDLE=cert)
        command[-1] += f"&tls={listen(stack, context)}"
    try:
        status = subprocess.call(command, env=env, timeout=45)
    except subprocess.TimeoutExpired:
        sys.exit("DreamDaemon timed out during HTTP tests")
    if status < 0:
        print(f"DreamDaemon terminated by signal {-status}", file=sys.stderr)
        sys.exit(2)
    sys.exit(status)
