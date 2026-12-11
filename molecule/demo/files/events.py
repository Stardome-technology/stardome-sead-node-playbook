#!/usr/bin/env python3
# Stands in for sead-core's events endpoint behind the gateway, POST /events,
# for the demo scenario's enroll checks, since a throwaway org's genesis is
# never accepted. Takes a mode, accept or refuse, the path of a log file and a
# port, and listens on 127.0.0.1 at that port. It appends each request it
# receives to the log as one JSON line: its path, its Authorization header and
# its envelope_hex. In accept mode it answers as the gateway does for an
# accepted event; in refuse mode, as the gateway does when sead-core refuses
# an org genesis whose module endorsement doesn't verify.
import json
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer

MODE, LOG, PORT = sys.argv[1], sys.argv[2], int(sys.argv[3])


class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        try:
            envelope = json.loads(body).get("envelope_hex", "")
        except (ValueError, AttributeError):
            envelope = ""
        with open(LOG, "a", encoding="utf-8") as log:
            log.write(
                json.dumps(
                    {
                        "path": self.path,
                        "authorization": self.headers.get("Authorization", ""),
                        "envelope_hex": envelope,
                    }
                )
                + "\n"
            )
        if MODE == "refuse":
            code = 400
            reply = {
                "error": "ERR_INVALID_SIGNATURE: module endorsement signature 0"
                " verification failed"
            }
        else:
            code = 200
            reply = {"event_id": "e0" * 32, "status": "accepted"}
        data = json.dumps(reply).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


HTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
