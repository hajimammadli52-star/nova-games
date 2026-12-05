"""Resume this project's native Codex goal after the account confirms recovery."""

import argparse
import json
import os
import socket
import sys
import time
from pathlib import Path


PROJECT = Path(__file__).resolve().parents[1]
POLL_SECONDS = 60


class AppServer:
    def __init__(self, connection):
        self.connection = connection
        self.reader = connection.makefile("rb")
        self.request_id = 0

    def send(self, message):
        self.connection.sendall((json.dumps(message) + "\n").encode())

    def call(self, method, params=None):
        self.request_id += 1
        request_id = self.request_id
        self.send({"id": request_id, "method": method, "params": params or {}})
        while line := self.reader.readline():
            message = json.loads(line)
            if "method" in message and "id" in message:
                self.send({"id": message["id"], "error": {"code": -32601, "message": "Unsupported watcher request"}})
                continue
            if message.get("id") != request_id:
                continue
            if "error" in message:
                raise RuntimeError(message["error"].get("message", "Codex App Server rejected the request"))
            return message["result"]
        raise ConnectionError("Codex App Server disconnected")


def check_goal(server, thread_id, identity=None, resume=False):
    params = {"threadId": thread_id}
    thread = server.call("thread/read", params)["thread"]
    cwd = Path(thread["cwd"]).resolve()
    goal = server.call("thread/goal/get", params).get("goal")
    if not goal:
        raise RuntimeError("Bu söhbətdə aktivləşdirilmiş Codex hədəfi yoxdur.")
    objective = goal["objective"].casefold()
    known_project = "nova games" in objective or "duman limanı" in objective
    if cwd != PROJECT and not (cwd == Path("/workspace") and PROJECT.parent == cwd and known_project):
        raise RuntimeError("Söhbətin iş qovluğu Nova Games layihəsinə uyğun gəlmir.")
    if goal["status"] not in {"active", "usageLimited"}:
        return identity, "stop", f"Hədəfin vəziyyəti: {goal['status']}."

    limits = server.call("account/rateLimits/read")
    current = (limits.get("accountId"), goal["objective"], goal.get("createdAt"))
    if not current[0] or (identity is not None and current != identity):
        raise RuntimeError("Hesab və ya hədəf eyniliyi təsdiqlənmədi.")
    if goal["status"] == "active":
        return current, "wait", "Hədəf aktivdir."
    if limits.get("ordinaryUsageAllowed") is not True:
        return current, "wait", "Limitin yeniləndiyi hələ təsdiqlənməyib."
    if thread["status"]["type"] != "idle":
        return current, "wait", "Limit yenilənib. Eyni söhbətin boşalması gözlənilir."
    if not resume:
        return current, "ready", "Limit yenilənib. Hədəf davam etməyə hazırdır."

    # A user can pause or replace the goal while the usage request is in flight.
    latest = server.call("thread/goal/get", params).get("goal")
    if latest != goal:
        return current, "wait", "Hədəf dəyişib. Növbəti yoxlama gözlənilir."
    updated = server.call("thread/goal/set", {**params, "status": "active", "origin": "automatic"})["goal"]
    if updated.get("status") != "active":
        raise RuntimeError("Codex hədəfin aktivləşdiyini təsdiqləmədi.")
    return current, "resumed", "Limit yeniləndi. Davam et."


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--thread", default=os.environ.get("CODEX_THREAD_ID"))
    codex_dir = Path(os.environ.get("CODEX_HOME") or (Path.home() / ".codex"))
    parser.add_argument("--socket", type=Path, default=codex_dir / "app-server-control/app-server-control.sock")
    parser.add_argument("--watch", action="store_true", help="Keep checking and resume the existing goal when allowed")
    args = parser.parse_args()
    if not args.thread:
        parser.error("--thread ilə Codex söhbətinin identifikatorunu göstər.")

    identity = None
    previous = None
    while True:
        try:
            with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
                connection.settimeout(20)
                connection.connect(str(args.socket))
                server = AppServer(connection)
                server.call("initialize", {"clientInfo": {"name": "nova-agent-1", "version": "1.0"}, "capabilities": {"experimentalApi": True}})
                server.send({"method": "initialized"})
                try:
                    identity, status, message = check_goal(server, args.thread, identity, resume=args.watch)
                finally:
                    server.reader.close()
        except OSError as error:
            if not args.watch or identity is None:
                raise RuntimeError(f"Codex idarəetmə soketinə qoşulmaq olmadı ({args.socket}): {error}") from error
            status, message = "wait", "Codex bağlantısı kəsilib. Növbəti yoxlama gözlənilir."
        if message != previous:
            print(message, flush=True)
            previous = message
        if not args.watch or status == "stop":
            return
        time.sleep(POLL_SECONDS)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
    except (RuntimeError, KeyError, ValueError) as error:
        sys.exit(str(error))
