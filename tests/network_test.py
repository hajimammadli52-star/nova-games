"""Run a dedicated relay and independent players over real TCP sockets."""
import json
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]


class Player:
    def __init__(self, port, name, token=""):
        self.sock = socket.create_connection(("127.0.0.1", port), timeout=4)
        self.stream = self.sock.makefile("rb")
        self.send(kind="login", name=name, token=token)
        self.identity = self.read()
        assert "token" in self.identity, self.identity

    def send(self, **message):
        self.sock.sendall((json.dumps(message) + "\n").encode())

    def read(self):
        return json.loads(self.stream.readline())

    def close(self):
        self.stream.close()
        self.sock.close()


def main():
    with socket.socket() as probe:
        probe.bind(("127.0.0.1", 0))
        port = probe.getsockname()[1]
    with tempfile.TemporaryDirectory() as tmp:
        server = subprocess.Popen(
            ["godot", "--headless", "--path", str(ROOT), "-s", "net/server.gd", "--", f"--port={port}"],
            env={**os.environ, "XDG_DATA_HOME": tmp},
        )
        try:
            for _ in range(60):
                try:
                    a = Player(port, "A")
                    break
                except ConnectionRefusedError:
                    time.sleep(0.05)
            else:
                raise RuntimeError("Server did not start")
            b = Player(port, "B")
            a.send(kind="queue")
            assert "notice" in a.read()
            b.send(kind="queue")
            opening = a.read()["room"]
            assert opening == b.read()["room"]
            units = opening["state"]["units"]
            actor = min(units, key=lambda u: (u["time"], u["id"]))
            move = next(m for m in opening["moves"] if m["action"] == "attack")
            shot = dict(kind="command", battleId=opening["battleId"], actorId=actor["id"],
                        commandId="first", expectedRevision=0, **move)
            b.send(**shot)
            a.send(**shot)
            replies = [b.read(), b.read()]
            assert sum("error" in reply for reply in replies) == 1
            assert a.read()["ack"] == "first"
            current = a.read()["room"]
            assert current["state"] == next(r["room"]["state"] for r in replies if "error" not in r)
            assert current["state"]["revision"] == 1
            token = a.identity["token"]
            a.close()
            a = Player(port, "A", token)
            assert a.read()["room"]["state"] == current["state"]
            a.send(**shot)
            assert a.read()["revision"] == 1
            b.send(**dict(shot, commandId="stale"))
            stale = b.read()
            assert stale["room"]["state"] == current["state"]
            assert stale["eventsSince"] == current["state"]["events"]
            watcher = Player(port, "Watcher")
            watcher.send(kind="watch", battleId=opening["battleId"])
            assert watcher.read()["room"]["state"] == current["state"]
            players = [a, b]
            saw_approach = False
            while not current["state"]["outcome"]:
                mover = players[int(current["activeSeat"])]
                actor = next(u for u in current["state"]["units"] if u["id"] == current["actorId"])
                # Exhaust one side's defence while the other side closes with it.
                options = current["moves"]
                enemies = [u for u in current["state"]["units"] if u["team"] != actor["team"] and u["hp"]]
                def distance(cell):
                    return min(abs(cell % 10 - u["cell"] % 10) + abs(cell // 10 - u["cell"] // 10)
                               for u in enemies)
                advances = sorted((m for m in options if m["action"] == "move"),
                                  key=lambda m: distance(m["target"]))
                action = next(m for m in options if m["action"] == "defend")
                if mover is a:
                    action = next((m for m in options if m["action"] == "attack"),
                                  advances[0] if advances else action)
                rev = current["state"]["revision"]
                mover.send(kind="command", battleId=opening["battleId"], actorId=actor["id"],
                           commandId=f"turn-{rev}", expectedRevision=rev, **action)
                reply = mover.read()
                assert reply.get("revision") == rev + 1, reply.get("error",reply)
                events = reply["events"]
                if events[0].get("approach"):
                    assert events[1]["action"] == "attack"
                    assert events[1]["actor_cell"] == events[0]["to"]
                    assert events[0]["route"][-1] == events[0]["to"]
                    saw_approach = True
                current = a.read()["room"]
                assert current["state"] == b.read()["room"]["state"] == watcher.read()["room"]["state"]
            assert saw_approach, "Expected a server-authoritative approach and strike"
            assert current["state"]["outcome"] == "win"
            for player, score in ((a, 1016), (b, 984)):
                player.send(kind="lobby")
                assert player.read()["rating"] == score
            print("PASS: matchmaking, concurrent turns, authoritative shot, reconnect, duplicate/stale command, spectator, final result and rating")
            for player in [a, b, watcher]:
                player.close()
        finally:
            server.terminate()
            server.wait(timeout=5)


if __name__ == "__main__":
    main()
