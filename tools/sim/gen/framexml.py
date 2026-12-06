#!/usr/bin/env python3
"""Generates tools/sim/data/framexml.lua from the Blizzard UI source (wow-ui-source, branch forever).

Only files the Forever client actually loads are read: TOCs and file lines are filtered by game type
(Forever = game type "camelot", family "mainline"; [Family] = Mainline, [Game] = Camelot).

Output (a Lua table):
  globals   name -> kind  (f = Lua function, t = table, s = string, n = number, v = other value,
                           frame = named frame from XML or CreateFrame, font = font object,
                           c = called by Blizzard code but defined in C (or a GlobalString),
                           co = only indexed by Blizzard code, defined nowhere in Forever's UI files
                                (a C object like UIParent, or an object of another game type),
                           cx/cxo = like c/co, but only used by Blizzard files Forever does not load)
  methods   table name -> list of method names (functions defined on Mixins/tables)
  mixins    table name -> list of tables it is built from (CreateFromMixins/Mixin)
  templates template name -> widget definition (virtual XML frames)
  frames    global frame name -> widget definition (non-virtual XML frames, top level)
  owner     named child frame -> top-level frame that creates it
  numbers   numeric constant -> literal value (NUM_ACTIONBAR_BUTTONS = 12)
  addons    Blizzard addon name -> { lod = bool } or { wrong = true } (not loadable for camelot)

Usage: python3 tools/sim/gen/framexml.py <blizzard-ui> > tools/sim/data/framexml.lua
"""
import os
import re
import subprocess
import sys
import xml.etree.ElementTree as ET

GAME_TYPES = {"camelot", "mainline"}
FAMILY, GAME = "Mainline", "Camelot"

WIDGET_TYPES = {
    "Frame", "Button", "CheckButton", "StatusBar", "Slider", "EditBox", "ScrollFrame", "GameTooltip",
    "Cooldown", "Minimap", "Model", "PlayerModel", "DressUpModel", "TabardModel", "CinematicModel",
    "ModelScene", "MessageFrame", "ScrollingMessageFrame", "SimpleHTML", "ColorSelect", "MovieFrame",
    "Browser", "Checkout", "FogOfWarFrame", "QuestPOIFrame", "ArchaeologyDigSiteFrame", "ScenarioPOIFrame",
    "UnitPositionFrame", "OffScreenFrame", "EventFrame", "EventButton", "DropdownButton", "ContainedAlertFrame",
    "Texture", "FontString", "MaskTexture", "Line", "AnimationGroup", "Alpha", "Scale", "Translation",
    "Rotation", "Path", "FlipBook", "VertexColor", "TextureCoordTranslation", "LineScale", "LineTranslation",
}
# Child elements that create a region in a fixed slot (Button:GetNormalTexture() ...).
SPECIAL_REGIONS = {
    "NormalTexture": "Texture", "PushedTexture": "Texture", "HighlightTexture": "Texture",
    "DisabledTexture": "Texture", "CheckedTexture": "Texture", "DisabledCheckedTexture": "Texture",
    "BarTexture": "Texture", "ThumbTexture": "Texture", "SwipeTexture": "Texture", "EdgeTexture": "Texture",
    "BlingTexture": "Texture", "ButtonText": "FontString",
}
CONTAINERS = {"Layers", "Layer", "Frames", "Animations", "ScrollChild"}

LUA_FUNC = re.compile(r"^function\s+([A-Za-z_]\w*)\s*\(")
LUA_METHOD = re.compile(r"^function\s+([A-Za-z_]\w*)[.:]([A-Za-z_]\w*)\s*\(")
LUA_ASSIGN = re.compile(r"^([A-Za-z_]\w*)\s*=\s*(.*)$")
LUA_FIELD_FUNC = re.compile(r"^([A-Za-z_]\w*)\.([A-Za-z_]\w*)\s*=\s*function\b")
MIXIN_ARGS = re.compile(r"^(?:CreateFromMixins|Mixin)\s*\((.*)\)")


def condition_ok(text):
    allow = re.search(r"\[AllowLoadGameType ([^\]]+)\]", text)
    if allow and not GAME_TYPES & {t.strip() for t in allow.group(1).split(",")}:
        return False
    exclude = re.search(r"\[ExcludeLoadGameType ([^\]]+)\]", text)
    if exclude and GAME_TYPES & {t.strip() for t in exclude.group(1).split(",")}:
        return False
    return True


def header_ok(lines):
    for line in lines:
        m = re.match(r"^##\s*(AllowLoadGameType|ExcludeLoadGameType)\s*:\s*(.*)$", line)
        if not m:
            continue
        types = {t.strip() for t in m.group(2).split(",")}
        if m.group(1) == "AllowLoadGameType" and not GAME_TYPES & types:
            return False
        if m.group(1) == "ExcludeLoadGameType" and GAME_TYPES & types:
            return False
    return True


def resolve(base, rel):
    rel = rel.replace("[Family]", FAMILY).replace("[Game]", GAME).replace("\\", "/")
    path = os.path.normpath(os.path.join(base, rel))
    if os.path.exists(path):
        return path
    # The repository is case sensitive, the client is not.
    folder, name = os.path.split(path)
    if os.path.isdir(folder):
        for entry in os.listdir(folder):
            if entry.lower() == name.lower():
                return os.path.join(folder, entry)
    return None


class Collector:
    def __init__(self):
        self.globals = {}
        self.methods = {}
        self.mixins = {}
        self.templates = {}
        self.frames = {}
        self.owner = {}
        self.intrinsics = {}
        self.addons = {}
        self.numbers = {}
        self.lua_files = []
        self.seen = set()

    # Lua -------------------------------------------------------------------------------------
    def lua(self, path):
        if path in self.seen:
            return
        self.seen.add(path)
        self.lua_files.append(path)
        with open(path, encoding="utf-8", errors="replace") as handle:
            for line in handle:
                line = line.rstrip()
                m = LUA_METHOD.match(line) or LUA_FIELD_FUNC.match(line)
                if m:
                    self.methods.setdefault(m.group(1), set()).add(m.group(2))
                    self.globals.setdefault(m.group(1), "t")
                    continue
                m = LUA_FUNC.match(line)
                if m:
                    self.globals[m.group(1)] = "f"
                    continue
                m = LUA_ASSIGN.match(line)
                if m and not line.startswith("local "):
                    self.globals.setdefault(m.group(1), self.kind_of(m.group(1), m.group(2)))

    def kind_of(self, name, rhs):
        rhs = rhs.strip()
        mixin = MIXIN_ARGS.match(rhs)
        if mixin:
            args = [a.strip() for a in mixin.group(1).split(",")]
            self.mixins[name] = [a for a in args if re.match(r"^[A-Za-z_]\w*$", a)]
            return "t"
        if rhs.startswith("{"):
            return "t"
        if rhs.startswith('"') or rhs.startswith("'") or rhs.startswith("[["):
            return "s"
        m = re.match(r"^(-?[0-9]+(?:\.[0-9]+)?)\s*;?\s*(?:--.*)?$", rhs)
        if m:
            self.numbers[name] = float(m.group(1)) if "." in m.group(1) else int(m.group(1))
            return "n"
        if re.match(r"^-?[0-9]", rhs):
            return "n"
        if rhs.startswith("function"):
            return "f"
        if rhs.startswith("CreateFrame"):
            return "frame"
        return "v"

    # XML -------------------------------------------------------------------------------------
    def xml(self, path):
        if path in self.seen:
            return
        self.seen.add(path)
        try:
            with open(path, encoding="utf-8", errors="replace") as handle:
                text = re.sub(r'\sxmlns(:\w+)?="[^"]*"', "", handle.read(), count=0)
            text = re.sub(r'\s\w+:\w+="[^"]*"', "", text)
            text = re.sub(r"<(/?)\w+:", r"<\1", text)
            root = ET.fromstring(text)
        except ET.ParseError as err:
            sys.stderr.write(f"xml parse error {path}: {err}\n")
            return
        base = os.path.dirname(path)
        for element in root:
            tag = element.tag
            if tag in ("Include", "Script"):
                file = element.get("file")
                if file:
                    target = resolve(base, file)
                    if target:
                        (self.xml if target.lower().endswith(".xml") else self.lua)(target)
            elif tag in ("Font", "FontFamily"):
                if element.get("name"):
                    self.globals[element.get("name")] = "font"
            else:
                self.top_level(element)

    def widget_type(self, tag):
        if tag in WIDGET_TYPES:
            return tag, None
        if tag in self.intrinsics:
            return self.intrinsics[tag], tag
        return None, None

    def definition(self, element, root_name, parent_name):
        kind, intrinsic = self.widget_type(element.tag)
        node = {"t": kind}
        inherits = [i.strip() for i in (element.get("inherits") or "").split(",") if i.strip()]
        if intrinsic:
            inherits.insert(0, intrinsic)
        if inherits:
            node["inh"] = inherits
        mixins = [m.strip() for m in ((element.get("mixin") or "") + "," + (element.get("secureMixin") or "")).split(",")
                  if m.strip()]
        if mixins:
            node["mx"] = mixins
        for attr, key in (("parentKey", "pk"), ("parentArray", "pa")):
            if element.get(attr):
                node[key] = element.get(attr)
        name = element.get("name")
        if name:
            node["n"] = name
            full = name.replace("$parent", parent_name or "").replace("$Parent", parent_name or "")
            if root_name and "$" not in full and full != root_name:
                self.owner.setdefault(full, root_name)
            parent_name = full
        if element.get("hidden") == "true":
            node["hidden"] = True
        if element.get("text"):
            node["text"] = element.get("text")
        for attr in ("atlas", "file"):
            if element.get(attr):
                node[attr] = element.get(attr)
        children = []
        kv = {}
        self.children(element, children, kv, root_name, parent_name)
        if children:
            node["k"] = children
        if kv:
            node["kv"] = kv
        return node

    def children(self, element, children, kv, root_name, parent_name):
        for child in element:
            tag = child.tag
            if tag in CONTAINERS:
                self.children(child, children, kv, root_name, parent_name)
            elif tag == "KeyValues":
                for item in child:
                    if item.get("key") is not None:
                        kv[item.get("key")] = [item.get("value") or "", item.get("type") or "string"]
            elif tag in SPECIAL_REGIONS:
                node = self.definition(child, root_name, parent_name)
                node["t"] = SPECIAL_REGIONS[tag]
                node["slot"] = tag
                children.append(node)
            elif self.widget_type(tag)[0]:
                children.append(self.definition(child, root_name, parent_name))

    def top_level(self, element):
        kind, _ = self.widget_type(element.tag)
        if not kind:
            return
        name = element.get("name")
        if element.get("intrinsic") == "true" and name:
            self.intrinsics[name] = kind
        virtual = element.get("virtual") == "true" or element.get("intrinsic") == "true"
        root = None if virtual or not name or "$" in name else name
        node = self.definition(element, root, None)
        if not name:
            return
        if virtual:
            self.templates[name] = node
        elif "$" not in name:
            self.frames[name] = node
            self.globals[name] = "frame"

    # TOC -------------------------------------------------------------------------------------
    def addon(self, folder):
        name = os.path.basename(folder)
        tocs = [f for f in os.listdir(folder) if f.lower().endswith(".toc")]
        preferred = [f for f in tocs if f.lower() in (f"{name}_mainline.toc".lower(), f"{name}.toc".lower())]
        if not preferred:
            return
        toc = os.path.join(folder, sorted(preferred, key=lambda f: "_" not in f[len(name):])[0])
        with open(toc, encoding="utf-8", errors="replace") as handle:
            lines = [line.rstrip("\r\n") for line in handle]
        if not header_ok(lines):
            self.addons[name] = {"wrong": True}  # LoadAddOn -> WRONG_GAME_TYPE
            return
        # Login/character screen only (AllowLoad: Glue): never loaded in the game. Its stubs would
        # otherwise replace real templates, e.g. the empty ActionButtonTemplate in Blizzard_GlueStubs.
        if any(re.match(r"^##\s*AllowLoad\s*:\s*glue\b", line, re.I) for line in lines):
            return
        lod = any(re.match(r"^##\s*LoadOnDemand\s*:\s*1", line) for line in lines)
        self.addons[name] = {"lod": lod}
        for line in lines:
            stripped = line.strip()
            if not stripped or stripped.startswith("#") or not condition_ok(stripped):
                continue
            file = re.sub(r"\s*\[(?!Family\]|Game\])[^\]]*\]", "", stripped).strip()
            target = resolve(folder, file)
            if not target:
                continue
            if target.lower().endswith(".xml"):
                self.xml(target)
            elif target.lower().endswith(".lua"):
                self.lua(target)


def referenced_globals(files):
    """Globals Blizzard code reads but never defines: C API, GlobalStrings, client constants."""
    names = set()
    chunk = 200
    for start in range(0, len(files), chunk):
        result = subprocess.run(
            ["luacheck", "--std", "lua51", "--formatter", "plain", "--codes", "--no-color", "--only", "113",
             "--no-config", *files[start:start + chunk]],
            capture_output=True, text=True)
        for line in result.stdout.splitlines():
            m = re.search(r"accessing undefined variable '?([A-Za-z_]\w*)", line)
            if m:
                names.add(m.group(1))
    return names


def usage(files):
    """Names Blizzard code calls (C functions) and names it indexes (objects/frames created elsewhere)."""
    called, indexed = set(), set()
    call = re.compile(r"(?<![\w.:])([A-Za-z_]\w*)\s*\(")
    index = re.compile(r"(?<![\w.:])([A-Za-z_]\w*)\s*[:.\[]")
    for path in files:
        with open(path, encoding="utf-8", errors="replace") as handle:
            text = handle.read()
        called.update(call.findall(text))
        indexed.update(index.findall(text))
    return called, indexed


def lua_value(value, indent=""):
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return repr(value)
    if isinstance(value, str):
        return '"' + value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
    if isinstance(value, (list, tuple)):
        return "{" + ",".join(lua_value(v) for v in value) + "}"
    if isinstance(value, set):
        return lua_value(sorted(value))
    parts = []
    for key in sorted(value):
        lua_key = key if re.match(r"^[A-Za-z_]\w*$", key) and key not in LUA_KEYWORDS else "[" + lua_value(key) + "]"
        parts.append(lua_key + "=" + lua_value(value[key]))
    return "{" + ",".join(parts) + "}"


LUA_KEYWORDS = {"and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local",
                "nil", "not", "or", "repeat", "return", "then", "true", "until", "while"}


def main():
    source = sys.argv[1]
    addons_dir = os.path.join(source, "Interface", "AddOns")
    collector = Collector()
    # Shared/base addons first so intrinsic templates are known before they are used as tags.
    folders = sorted(os.listdir(addons_dir))
    first = [f for f in folders if f in ("Blizzard_SharedXMLBase", "Blizzard_SharedXML", "Blizzard_SharedXMLGame")]
    for folder in first + [f for f in folders if f not in first]:
        path = os.path.join(addons_dir, folder)
        if os.path.isdir(path) and folder != "Blizzard_APIDocumentationGenerated":
            collector.addon(path)
    called, indexed = usage(collector.lua_files)
    for name in referenced_globals(collector.lua_files):
        collector.globals.setdefault(name, "c" if name in called or name not in indexed else "co")
    # C functions are part of the client binary, not of an addon: names that only Blizzard code for other
    # game types reads (e.g. Blizzard_FlightMap is not loaded by Forever) are probably there too. Weaker kind.
    loaded = set(collector.lua_files)
    others = [os.path.join(d, f) for d, _, fs in os.walk(addons_dir) for f in fs
              if f.endswith(".lua") and os.path.join(d, f) not in loaded and "APIDocumentation" not in d]
    other_called, other_indexed = usage(others)
    for name in referenced_globals(others):
        collector.globals.setdefault(name, "cx" if name in other_called or name not in other_indexed else "cxo")

    sections = [
        ("globals", collector.globals),
        ("methods", {k: sorted(v) for k, v in collector.methods.items()}),
        ("mixins", collector.mixins),
        ("templates", collector.templates),
        ("frames", collector.frames),
        ("owner", collector.owner),
        ("addons", collector.addons),
        ("numbers", collector.numbers),
    ]
    out = sys.stdout
    out.write("-- GENERATED by tools/sim/gen/framexml.py from wow-ui-source (branch forever), files loaded by\n")
    out.write("-- game type camelot. Do not edit; regenerate with tools/sim/gen/generate.sh.\n")
    out.write("local data = {}\n")
    for name, table in sections:
        out.write(f"data.{name} = {{\n")
        for key in sorted(table):
            out.write(f"[{lua_value(key)}]={lua_value(table[key])},\n")
        out.write("}\n")
    out.write("return data\n")


if __name__ == "__main__":
    main()
