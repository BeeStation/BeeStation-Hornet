#!/usr/bin/env python3
"""Generates strings/ai_api/ui_registry.json from the DM source.

For every type that defines ui_act, the registry records the tgui interface, the ui_state the type
returns, the actions that ui_act handles and the params["key"] keys each action reads. The game uses it
to tell the AI model which actions exist. It is never used to create types or to widen what ui_act
allows: the object's own ui_status and ui_state still decide.

Best effort: it reads the text of the code, it does not evaluate it. See README.md.
Python 3 standard library only. Run from anywhere:  python tools/ai_api_registry/generate_registry.py
"""
import json
import os
import re
import sys

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SOURCE_DIRS = ["code"]
OUTPUT_PATH = os.path.join(REPO_ROOT, "strings", "ai_api", "ui_registry.json")
SCHEMA_VERSION = 1

# Entries from these paths or with these states are never offered to the AI.
RESTRICTED_PATH_PREFIXES = ("code/modules/admin/", "code/modules/mentor/")
RESTRICTED_STATE_WORDS = ("admin", "debug", "mentor", "holder", "new_player", "pre_auth", "never")

# Variables that hold an interface name and are used in ui_interact instead of a literal.
INTERFACE_VARS = ("ui_name", "tgui_id")

PROC_HEADER = re.compile(r"^/([\w/]+?)/(?:proc/)?(ui_act|ui_interact|ui_state)\s*\(")
INDENTED_PROC = re.compile(r"^\t(?:proc/)?(ui_act|ui_interact|ui_state)\s*\(")
TYPE_HEADER = re.compile(r"^/([\w/]+)\s*$")
VAR_HEADER = re.compile(r"^/([\w/]+?)/(?:var/)?(\w+)\s*=\s*\"([^\"]*)\"")
INDENTED_VAR = re.compile(r"^\t(?:var/)?(\w+)\s*=\s*\"([^\"]*)\"")
TGUI_NEW = re.compile(r"new\s*(?:/datum/tgui\s*)?\(\s*(?:user|usr|[\w.]+)\s*,\s*[\w.]+\s*,\s*(\"([^\"]+)\"|[\w.]+)")
CASE_LINE = re.compile(r"^(\t+)if\s*\(\s*(\"[^\"]*\"(?:\s*,\s*\"[^\"]*\")*)\s*\)")
EQUALS_LINE = re.compile(r"\baction\s*==\s*\"([^\"]*)\"")
PARAM_KEY = re.compile(r"params\s*\[\s*\"([^\"\]]+)\"\s*\]")
PARAM_DYNAMIC = re.compile(r"params\s*\[\s*(?!\")")
PARAM_BARE = re.compile(r"\bparams\b(?!\s*\[)(?!\s*=)")
STATE_RETURN = re.compile(r"return\s+([\w.\[\]/]+)")
STRING_LITERAL = re.compile(r"\"([^\"]*)\"")


def strip_comment(line):
    """Removes a // comment that is not inside a string."""
    in_string = False
    index = 0
    while index < len(line):
        char = line[index]
        if char == "\\":
            index += 2
            continue
        if char == '"':
            in_string = not in_string
        elif char == "/" and not in_string and line.startswith("//", index):
            return line[:index].rstrip()
        index += 1
    return line.rstrip()


def indent_of(line):
    return len(line) - len(line.lstrip("\t"))


def read_lines(path):
    """Returns the code lines of a file with comments removed, block comments blanked."""
    with open(path, encoding="utf-8", errors="replace") as handle:
        raw = handle.read().splitlines()
    lines = []
    in_block = False
    for line in raw:
        if in_block:
            if "*/" in line:
                in_block = False
            lines.append("")
            continue
        if line.lstrip().startswith("/*") and "*/" not in line:
            in_block = True
            lines.append("")
            continue
        lines.append(strip_comment(line))
    return lines


def proc_body(lines, start):
    """Returns the lines of the proc whose header is at index start, and the index after it."""
    header_indent = indent_of(lines[start])
    body = []
    index = start + 1
    while index < len(lines):
        line = lines[index]
        if line.strip() and indent_of(line) <= header_indent:
            break
        body.append(line)
        index += 1
    return body, index


class Entry:
    """What the registry knows about one type."""

    def __init__(self, path, file_path):
        self.path = path
        self.file = file_path
        self.interface = None
        self.interface_var = None
        self.states = []
        self.actions = {}
        self.dynamic_actions = set()
        self.has_ui_act = False
        self.vars = {}

    def to_json(self):
        out = {"file": self.file}
        if self.interface:
            out["interface"] = self.interface
        if self.interface_var:
            out["interface_var"] = self.interface_var
        if self.states:
            out["state"] = sorted(set(self.states))
        if self.has_ui_act:
            out["actions"] = {name: sorted(keys) for name, keys in sorted(self.actions.items())}
        if self.dynamic_actions:
            out["dynamic_actions"] = sorted(self.dynamic_actions)
        if self.vars:
            out["vars"] = dict(sorted(self.vars.items()))
        if is_restricted(self):
            out["restricted"] = True
        return out


def is_restricted(entry):
    if entry.file.startswith(RESTRICTED_PATH_PREFIXES):
        return True
    for state in entry.states:
        lowered = state.lower()
        if any(word in lowered for word in RESTRICTED_STATE_WORDS):
            return True
    return False


def parse_ui_act(body, entry):
    """Fills in entry.actions from the lines of a ui_act proc."""
    entry.has_ui_act = True
    switch_indent = None
    for line in body:
        if re.match(r"^\t+switch\s*\(\s*action\s*\)", line):
            switch_indent = indent_of(line)
            break
    blocks = []  # (names, lines)
    shared = []
    if switch_indent is not None:
        current = None
        in_switch = False
        for line in body:
            if re.match(r"^\t+switch\s*\(\s*action\s*\)", line) and indent_of(line) == switch_indent:
                in_switch = True
                current = None
                continue
            if in_switch and line.strip() and indent_of(line) <= switch_indent:
                in_switch = False
                current = None
            if in_switch:
                case = CASE_LINE.match(line)
                if case and len(case.group(1)) == switch_indent + 1:
                    current = (STRING_LITERAL.findall(case.group(2)), [])
                    blocks.append(current)
                    continue
                if current is not None:
                    current[1].append(line)
                continue
            shared.append(line)
    else:
        current = None
        for line in body:
            match = EQUALS_LINE.search(line)
            if match and re.match(r"^\t+(?:else\s+)?if\s*\(", line):
                current = ([match.group(1)], [])
                blocks.append(current)
                continue
            if current is not None:
                current[1].append(line)
            else:
                shared.append(line)
    shared_keys = set()
    shared_dynamic = False
    for line in shared:
        shared_keys.update(PARAM_KEY.findall(line))
        shared_dynamic = shared_dynamic or bool(PARAM_DYNAMIC.search(line))
    for names, block in blocks:
        keys = set(shared_keys)
        dynamic = shared_dynamic
        for line in block:
            keys.update(PARAM_KEY.findall(line))
            if PARAM_DYNAMIC.search(line) or PARAM_BARE.search(line):
                dynamic = True
        for name in names:
            entry.actions.setdefault(name, set()).update(keys)
            if dynamic:
                entry.dynamic_actions.add(name)


def parse_interface(body, entry):
    for line in body:
        match = TGUI_NEW.search(line)
        if not match:
            continue
        if match.group(2):
            entry.interface = match.group(2)
        elif match.group(1) in INTERFACE_VARS:
            entry.interface_var = match.group(1)
        return


def parse_state(body, entry):
    for line in body:
        match = STATE_RETURN.search(line)
        if match:
            entry.states.append(match.group(1))


def parse_file(path, rel_path, entries):
    lines = read_lines(path)
    type_scope = None
    index = 0
    while index < len(lines):
        line = lines[index]
        if not line.strip():
            index += 1
            continue
        if indent_of(line) == 0:
            header = PROC_HEADER.match(line)
            if header:
                body, index = proc_body(lines, index)
                apply_proc(entries, header.group(1), header.group(2), body, rel_path)
                continue
            var_header = VAR_HEADER.match(line)
            if var_header and var_header.group(2) in INTERFACE_VARS:
                get_entry(entries, var_header.group(1), rel_path).vars[var_header.group(2)] = var_header.group(3)
            type_header = TYPE_HEADER.match(line)
            type_scope = type_header.group(1) if type_header else None
        elif type_scope:
            proc_match = INDENTED_PROC.match(line)
            var_match = INDENTED_VAR.match(line)
            if proc_match:
                body, index = proc_body(lines, index)
                apply_proc(entries, type_scope, proc_match.group(1), body, rel_path)
                continue
            if var_match and indent_of(line) == 1 and var_match.group(1) in INTERFACE_VARS:
                get_entry(entries, type_scope, rel_path).vars[var_match.group(1)] = var_match.group(2)
        index += 1


def get_entry(entries, type_path, rel_path):
    path = "/" + type_path.strip("/")
    if path not in entries:
        entries[path] = Entry(path, rel_path)
    return entries[path]


def apply_proc(entries, type_path, proc_name, body, rel_path):
    entry = get_entry(entries, type_path, rel_path)
    if proc_name == "ui_act":
        parse_ui_act(body, entry)
        entry.file = rel_path
    elif proc_name == "ui_interact":
        parse_interface(body, entry)
    elif proc_name == "ui_state":
        parse_state(body, entry)


def resolve_interfaces(entries):
    """A ui_interact that opens ui_name / tgui_id takes the value the same type sets for that var."""
    for entry in entries.values():
        if entry.interface or not entry.interface_var:
            continue
        value = entry.vars.get(entry.interface_var)
        if value:
            entry.interface = value
            entry.interface_var = None


def main():
    entries = {}
    for source_dir in SOURCE_DIRS:
        for root, dirs, files in os.walk(os.path.join(REPO_ROOT, source_dir)):
            dirs.sort()
            for name in sorted(files):
                if not name.endswith(".dm"):
                    continue
                full = os.path.join(root, name)
                rel = os.path.relpath(full, REPO_ROOT).replace(os.sep, "/")
                parse_file(full, rel, entries)
    resolve_interfaces(entries)
    types = {}
    for path in sorted(entries):
        entry = entries[path]
        # Types that only set tgui_id / ui_name are kept: programs inherit ui_act but name their own interface.
        if not (entry.has_ui_act or entry.interface or entry.interface_var or entry.states or entry.vars):
            continue
        types[path] = entry.to_json()
    document = {"version": SCHEMA_VERSION, "types": types}
    os.makedirs(os.path.dirname(OUTPUT_PATH), exist_ok=True)
    with open(OUTPUT_PATH, "w", encoding="utf-8", newline="\n") as handle:
        json.dump(document, handle, indent=1, sort_keys=True)
        handle.write("\n")
    acting = sum(1 for e in entries.values() if e.has_ui_act)
    empty = sum(1 for e in entries.values() if e.has_ui_act and not e.actions)
    print(f"{len(types)} types written, {acting} with ui_act, {empty} with no action parsed -> {OUTPUT_PATH}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
