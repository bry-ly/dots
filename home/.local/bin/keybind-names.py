import re, json, os

home = os.path.expanduser("~")
vars_path = home + "/.config/hypr/variables.lua"
kb_path = home + "/.config/hypr/modules/keybinds.lua"

kb = {}
with open(vars_path) as f:
    for line in f:
        m = re.search(r'\bkb(\w+)\s*=\s*"([^"]+)"', line)
        if m:
            kb["kb"+m.group(1)] = m.group(2)

def norm(s):
    return re.sub(r'\s+', '', s).lower()

def pretty(name):
    s = name
    if s.lower().startswith("kb"):
        s = s[2:]
    s = s.replace("Ws", "Workspace")
    s = re.sub(r"Win(?!dow)", "Window", s)
    s = re.sub(r'([a-z])([A-Z])', r'\1 \2', s)
    return s

names = {}

with open(kb_path) as f:
    lines = f.readlines()

for line in lines:
    m = re.search(r'create_bind\(\s*"([^"]+)"\s*,', line)
    if m:
        combo = m.group(1)
        action = line
        name = None
        if "atoll(" in action:
            mm = re.search(r'atoll\(\s*"([^"]+)"\s*(?:,\s*"([^"]+)")?', action)
            if mm: name = (mm.group(2) or mm.group(1)).capitalize()
        elif "shot(" in action:
            name = "Screenshot"
        elif "exec_cmd" in action:
            idx = action.find("exec_cmd(")
            chunk = action[idx:]
            mm = re.search(r'qs -c (\w+)', chunk)
            if mm: name = mm.group(1)
            else:
                mm = re.search(r'exec_cmd\(\s*"([^"]*)"', chunk)
                if mm:
                    cmd = mm.group(1)
                    base = cmd.split('/')[-1].split()[0] if cmd else ""
                    if base and base not in ("sh","bash","os.getenv"):
                        name = base
        else:
            # Lua function action: use its identifier as the name
            act = action.split(',')[1].strip() if ',' in action else ""
            act = act.strip().rstrip(')')
            if act and not act.startswith('hl.') and not act.startswith('fn.'):
                name = act.replace('_',' ').title()
        if name:
            names[norm(combo)] = name
        continue

    m = re.search(r'create_bind\(\s*vars\.(\w+)\s*,', line)
    if m:
        kbname = m.group(1)
        combo = kb.get(kbname)
        if not combo:
            continue
        action = line
        name = pretty(kbname)
        if "atoll(" in action:
            mm = re.search(r'atoll\(\s*"([^"]+)"\s*(?:,\s*"([^"]+)")?', action)
            if mm: name = (mm.group(2) or mm.group(1)).capitalize()
        elif "shot(" in action:
            name = "Screenshot"
        elif "exec_cmd" in action:
            idx = action.find("exec_cmd(")
            chunk = action[idx:]
            mm = re.search(r'qs -c (\w+)', chunk)
            if mm: name = mm.group(1)
            else:
                mm = re.search(r'exec_cmd\(\s*"([^"]*)"', chunk)
                if mm:
                    cmd = mm.group(1)
                    base = cmd.split('/')[-1].split()[0] if cmd else ""
                    if base and base not in ("sh","bash","os.getenv"):
                        name = base
        names[norm(combo)] = name

print(json.dumps(names))
