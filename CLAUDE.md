# archero-clone — Claude guidance

2D Archero-style game. **Godot 4.7** (Forward Plus, Jolt physics). See README.md
for the game-loop and per-script overview.

For any Godot/GDScript work, follow the **godot-dev** skill
(`.claude/skills/godot-dev/SKILL.md`). The short version:

- Godot 4.7 is newer than the assistant's training data — verify any uncertain
  API against https://docs.godotengine.org/en/4.7/classes/ before using it.
  Never guess API names.
- Typed GDScript, tabs, snake_case; everything built from code (single
  bootstrap scene `scenes/main.tscn`) — no new `.tscn` scenes unless asked.
- Verify changes with headless runs (Windows binary:
  `C:\Users\migue\Documents\Progams\Godot_v4.7-stable_win64_console.exe`);
  run `--import` first in fresh worktrees, and treat any `SCRIPT ERROR` in the
  output as a failure even when the exit code is 0.
