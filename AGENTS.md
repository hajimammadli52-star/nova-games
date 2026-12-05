# Nova Games

Project-scoped Codex agents are available in `.codex/agents/`. Select roles that fit the task and the project's engine. For example, request `game-designer` for mechanics, `gameplay-programmer` for implementation, or `qa-lead` for test planning.

## Agent nömrə 1

- Start this workflow when the user's standalone message is `Agent nömrə 1 işə başla`. Accept casing differences, extra whitespace, or a trailing period. When the user explicitly asks to continue an already authorized run, resume from its checkpoint without requiring the activation phrase again.
- Use `.codex/agents/agent-1.toml` as the workflow instructions and read `.codex/agent-1-progress.md` before editing. In clients that can start a Codex Goal, start or resume the objective in the current thread. Begin the next verified step in the same turn.
- After each verified stage, update `.codex/agent-1-progress.md` with the evidence and next action. Use `Davam et` as the marker for remaining work and continue with the next step while the goal permits. A standalone `Agent nömrə 1 dayan` pauses the workflow and preserves the checkpoint.
- On activation, check `.codex/agent-1-watch.py` against the current thread's Codex App Server. Where the same thread is accessible on a continuously running local App Server, run the watcher with `--watch`. A successful account check allows automatic reactivation of an idle `usageLimited` goal. Use the existing watcher if it is already running. When the socket is unavailable, report that the native goal works but account-limit recovery cannot be verified on that host.

The agents are adapted from [Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios/tree/abc0de79d6ceb0b5d7aa693945849b3937afbe6a). They use the current Codex session's tools and model. The upstream Claude Code hooks, skills, scripts, and project templates are optional references. Check the current project for relevant files before following a role's suggested paths. The upstream MIT license is in `.codex/agents/LICENSE`.
