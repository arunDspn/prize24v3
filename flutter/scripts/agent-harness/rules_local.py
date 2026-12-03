"""Rules of this project. Owned by the project: a brick never overwrites it.

scripts/agent-harness/rules.py holds the shipped rules and is replaced on
upgrade. Add yours here, in the same shape:

FILE_RULES     {"name", "pattern", "scope": lambda rel: ..., "message"}, matched on added lines
PATH_RULES     {"name", "check": lambda path: ..., "message"}, the file Write/Edit targets
COMMAND_RULES  {"name", "check": lambda cmd, segs, cwd, project: reason or None, "message"}
MESSAGE_RULES  {"name", "check": lambda text: bool, "message"}, commit messages

A line opts out with `<name>-ok: <reason>` on it or the line above.
"""

FILE_RULES = []
PATH_RULES = []
COMMAND_RULES = []
MESSAGE_RULES = []
