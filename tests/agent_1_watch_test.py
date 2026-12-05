import importlib.util
import unittest
from pathlib import Path


path = Path(__file__).resolve().parents[1] / ".codex/agent-1-watch.py"
spec = importlib.util.spec_from_file_location("agent_watch", path)
watch = importlib.util.module_from_spec(spec)
spec.loader.exec_module(watch)


class Server:
    def __init__(self, allowed=False, state="usageLimited", thread_state="idle"):
        self.calls = []
        self.goal = {"status": state, "objective": "Duman Limanı", "createdAt": 5}
        self.allowed = allowed
        self.thread_state = thread_state

    def call(self, method, params=None):
        self.calls.append((method, params))
        match method:
            case "thread/read":
                return {"thread": {"cwd": str(watch.PROJECT), "status": {"type": self.thread_state}}}
            case "thread/goal/get":
                return {"goal": self.goal.copy()}
            case "account/rateLimits/read":
                return {"accountId": "account", "ordinaryUsageAllowed": self.allowed,
                        "rateLimits": {"primary": {"usedPercent": 0, "resetsAt": 1}}}
            case "thread/goal/set":
                return {"goal": {**self.goal, "status": "active"}}
        raise AssertionError(method)


class GoalWatchTest(unittest.TestCase):
    def test_only_backend_permission_confirms_recovery(self):
        for allowed in (False, None):
            server = Server(allowed)
            self.assertEqual(watch.check_goal(server, "thread", resume=True)[1], "wait")
            self.assertNotIn("thread/goal/set", [method for method, _ in server.calls])

    def test_only_idle_usage_limited_goal_is_resumed(self):
        server = Server(True)
        self.assertEqual(watch.check_goal(server, "thread", resume=True)[1], "resumed")
        self.assertEqual(server.calls[-1], ("thread/goal/set", {
            "threadId": "thread", "status": "active", "origin": "automatic"}))
        self.assertEqual(watch.check_goal(Server(True), "thread")[1], "ready")
        self.assertEqual(watch.check_goal(Server(True, thread_state="active"), "thread", resume=True)[1], "wait")

    def test_other_stop_reasons_and_account_change(self):
        for status in ("paused", "blocked", "budgetLimited", "complete"):
            server = Server(True, state=status)
            self.assertEqual(watch.check_goal(server, "thread", resume=True)[1], "stop")
            self.assertEqual(len(server.calls), 2)
        with self.assertRaises(RuntimeError):
            watch.check_goal(Server(True), "thread", ("other", "Duman Limanı", 5), resume=True)


if __name__ == "__main__":
    unittest.main()
