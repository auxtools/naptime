from contextlib import ExitStack
from http.server import BaseHTTPRequestHandler, HTTPServer
import os
import ssl
import subprocess
import sys
import threading


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        if self.path == "/secure" and isinstance(self.connection, ssl.SSLSocket):
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b"secure")
        else:
            self.send_response(404)
            self.end_headers()
            self.wfile.write(b"missing")

    def do_POST(self):
        data = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        valid = self.path == "/echo" and b"value" in data and b"apple" in data
        self.send_response(200 if valid else 400)
        self.end_headers()
        self.wfile.write(b"posted" if valid else b"invalid")


def listen(stack, context=None):
    server = stack.enter_context(HTTPServer(("127.0.0.1", 0), Handler))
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
