from contextlib import ExitStack
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import os
import ssl
import subprocess
import sys
import threading
from urllib.parse import parse_qs, urlsplit


_RENDEZVOUS_LOCK = threading.Lock()
_RENDEZVOUS_PAIRS = {}
_RENDEZVOUS_TIMEOUT = 2.0


class _RendezvousPair:
    def __init__(self):
        self.lock = threading.Lock()
        self.first_arrived = threading.Event()
        self.second_done = threading.Event()
        self.first_active = False
        self.second_matched = False


def _get_pair(pair_id):
    with _RENDEZVOUS_LOCK:
        pair = _RENDEZVOUS_PAIRS.get(pair_id)
        if pair is None:
            pair = _RendezvousPair()
            _RENDEZVOUS_PAIRS[pair_id] = pair
        return pair


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *args):
        pass

    def _send_fixed(self, status, body):
        self.send_response(status)
        if body is not None:
            self.send_header("Content-Length", str(len(body)))
        self.send_header("Connection", "close")
        self.end_headers()
        if body:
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
        elif path == "/no_content":
            self._send_fixed(204, None)
        elif path == "/forbidden":
            self._send_fixed(403, b"forbidden")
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
            pair = _get_pair(pair_id)
            with pair.lock:
                pair.first_active = True
                pair.first_arrived.set()
            overlapped = pair.second_done.wait(timeout=_RENDEZVOUS_TIMEOUT)
            with pair.lock:
                if not overlapped and pair.second_matched:
                    overlapped = True
                if not overlapped:
                    pair.first_active = False
                    pair.first_arrived.clear()
            if overlapped:
                pair.second_done.wait(timeout=0.5)
                self._send_fixed(200, f"first:{pair_id}:overlap".encode("ascii"))
            else:
                self._send_fixed(504, f"first:{pair_id}:timeout".encode("ascii"))
        elif path == "/rendezvous/second":
            pair_id = params.get("pair", ["default"])[0]
            pair = _get_pair(pair_id)
            arrived = pair.first_arrived.wait(timeout=_RENDEZVOUS_TIMEOUT)
            with pair.lock:
                matched = arrived and pair.first_active
                if matched:
                    pair.second_matched = True
            if matched:
                self._send_fixed(200, f"second:{pair_id}".encode("ascii"))
                pair.second_done.set()
            else:
                self._send_fixed(504, f"second:{pair_id}:timeout".encode("ascii"))
        elif path == "/two/first":
            pair_id = params.get("pair", ["default"])[0]
            pair = _get_pair(f"two:{pair_id}")
            with pair.lock:
                pair.first_active = True
                pair.first_arrived.set()
            overlapped = pair.second_done.wait(timeout=_RENDEZVOUS_TIMEOUT)
            with pair.lock:
                if not overlapped and pair.second_matched:
                    overlapped = True
                if not overlapped:
                    pair.first_active = False
                    pair.first_arrived.clear()
            if overlapped:
                pair.second_done.wait(timeout=0.5)
                self._send_fixed(200, f"srvA:{pair_id}:overlap".encode("ascii"))
            else:
                self._send_fixed(504, f"srvA:{pair_id}:timeout".encode("ascii"))
        elif path == "/two/second":
            pair_id = params.get("pair", ["default"])[0]
            pair = _get_pair(f"two:{pair_id}")
            arrived = pair.first_arrived.wait(timeout=_RENDEZVOUS_TIMEOUT)
            with pair.lock:
                matched = arrived and pair.first_active
                if matched:
                    pair.second_matched = True
            if matched:
                self._send_fixed(200, f"srvB:{pair_id}".encode("ascii"))
                pair.second_done.set()
            else:
                self._send_fixed(504, f"srvB:{pair_id}:timeout".encode("ascii"))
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


if __name__ == "__main__":
    with ExitStack() as stack:
        command = sys.argv[1:]
        env = dict(os.environ, NO_PROXY="127.0.0.1", no_proxy="127.0.0.1")
        command[-1] += f"&port={listen(stack)}&port2={listen(stack)}"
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
