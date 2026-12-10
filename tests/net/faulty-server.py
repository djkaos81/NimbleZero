# HTTP server with Range support that misbehaves on purpose, per path:
#   /drop/F   the first 3 requests are cut after 300 KB
#   /stall/F  the first request stops sending after 200 KB and keeps the connection open
#   /nores/F  ignores Range (always the whole file, 200) and cuts the first request
#   /ok/F     well behaved
import http.server, os, sys, time, threading
DATA = open(sys.argv[2], "rb").read(); hits = {}
class H(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def log_message(self, *a): sys.stderr.write("%s %s range=%s\n" % (self.command, self.path, self.headers.get("Range")))
    def do_GET(self):
        kind = self.path.split("/")[1]; n = hits[kind] = hits.get(kind, 0) + 1
        if kind == "missing": self.send_response(404); self.send_header("Content-Length", "0"); self.end_headers(); return
        start = 0; rng = self.headers.get("Range")
        if rng and kind != "nores":
            start = int(rng.split("=")[1].split("-")[0])
            if start >= len(DATA): self.send_response(416); self.send_header("Content-Range", "bytes */%d" % len(DATA)); self.send_header("Content-Length", "0"); self.end_headers(); return
            self.send_response(206); self.send_header("Content-Range", "bytes %d-%d/%d" % (start, len(DATA) - 1, len(DATA)))
        else: self.send_response(200)
        body = DATA[start:]
        self.send_header("Content-Length", str(len(body))); self.end_headers()
        if kind == "drop" and n <= 3: self.wfile.write(body[:300000]); self.wfile.flush(); self.connection.close(); return
        if kind == "nores" and n <= 1: self.wfile.write(body[:300000]); self.wfile.flush(); self.connection.close(); return
        if kind == "stall" and n <= 1: self.wfile.write(body[:200000]); self.wfile.flush(); time.sleep(120); return
        self.wfile.write(body)
http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
