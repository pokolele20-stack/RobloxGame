#!/usr/bin/env python3
"""Имена, которых в файле никто не объявил: в игре это nil и молча оборванная сцена. Без аргументов смотрит src/client и src/shared."""
import re, sys, glob
KNOWN = set("""and break do else elseif end false for function if in local nil not or repeat return then true until while continue type export typeof self
math string table os task coroutine bit32 utf8 debug buffer game workspace script shared plugin Enum Instance Vector3 Vector2 CFrame Color3 UDim2 UDim BrickColor Random Ray Region3 Rect
TweenInfo NumberSequence NumberSequenceKeypoint ColorSequence ColorSequenceKeypoint NumberRange RaycastParams OverlapParams DateTime Font Faces Axes PhysicalProperties PathWaypoint Content SharedTable CatalogSearchParams
print warn error assert pcall xpcall pairs ipairs next select tostring tonumber setmetatable getmetatable rawget rawset rawequal rawlen require unpack tick time wait delay spawn elapsedTime newproxy gcinfo _G _VERSION
vector Part MeshPart BasePart Model Folder Trail Beam Decal Texture ImageLabel ImageButton TextLabel TextButton TextBox Frame GuiObject GuiButton SurfaceGui BillboardGui ScreenGui ViewportFrame PointLight SpotLight ParticleEmitter Attachment Humanoid Player Sound Tween Camera UIStroke UIGradient UIScale RBXScriptConnection
any number string boolean thread never unknown""".split())
bad = 0
for f in sys.argv[1:] or sorted(glob.glob('src/client/**/*.luau', recursive=True) + glob.glob('src/shared/**/*.luau', recursive=True)):
    s = open(f).read()
    blank = lambda m: re.sub(r'[^\n]', ' ', m[0])
    s = re.sub(r'`(?:\\.|[^`\\])*`', lambda m: ' '.join(re.findall(r'\{([^}]*)\}', m[0])).ljust(1) if '\n' not in m[0] else blank(m), s)
    s = re.sub(r'"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'', '""', s)
    s = re.sub(r'--\[(=*)\[.*?\]\1\]', blank, s, flags=re.S)
    s = re.sub(r'\[(=*)\[.*?\]\1\]', blank, s, flags=re.S)
    s = re.sub(r'--[^\n]*', '', s)
    code = re.sub(r'\b(?:export\s+)?type\s+\w+[^=\n]*=[^\n]*', '', s)
    # объявлено где угодно в файле: local, параметр, for, поле таблицы или типа (имя перед : или =)
    known = KNOWN | set(re.findall(r'\bfunction\s+(\w+)', code)) | set(re.findall(r'\b(\w+)\s*\??:(?!:)\s*[\w({"]', s)) | set(re.findall(r'\btype\s+(\w+)', s))
    for m in re.findall(r'\blocal\s+(?!function)([^=\n]+)', code) + re.findall(r'\bfor\s+(.+?)\s+in\b', code) + re.findall(r'\bfor\s+(\w+)\s*=', code) + re.findall(r'\bfunction\b[^(\n]*\(([^)]*)\)', code):
        known |= set(re.findall(r'(\w+)', re.sub(r':[^,]*', '', m)) + re.findall(r'(\w+)', m))
    for n, line in enumerate(code.split('\n'), 1):
        for m in re.finditer(r'(?<![\w.:])([A-Za-z_]\w*)', line):
            rest = line[m.end():]
            if m[1] in known or line[:m.start()].rstrip().endswith(('.', '::', ':')) and not line[:m.start()].rstrip().endswith('..') or re.match(r'\s*=(?!=)', rest):
                continue
            bad += 1
            print(f'{f}:{n}: {m[1]}')
print('необъявленных имён', bad)
sys.exit(1 if bad else 0)
