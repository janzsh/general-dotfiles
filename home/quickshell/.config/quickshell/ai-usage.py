#!/usr/bin/env python3
"""Colector de consumo de tokens para AiUsage.qml. Imprime un JSON por stdout.

Claude Code: suma el campo `usage` de cada mensaje del asistente en
~/.claude/projects/**/*.jsonl (deduplicado por id de mensaje). Cada día lleva además
el total por proyecto (repositorio git de la carpeta de trabajo) y por modelo.
Antigravity (agy): suma los contadores por turno (`PLANNER_RESPONSE`) en
~/.gemini/antigravity-cli/brain/*/.system_generated/logs/transcript.jsonl; el
proyecto sale de la carpeta de cada conversación (cache/conversation_metadata.json).
"""
import glob, json, os, sys
from collections import Counter, defaultdict
from functools import lru_cache
from urllib.parse import unquote, urlparse
from datetime import datetime, timedelta

HOME = os.path.expanduser("~")
DAYS = 14
now = datetime.now()
since = (now - timedelta(days=DAYS - 1)).replace(hour=0, minute=0, second=0, microsecond=0)


def day_key(dt):
    return dt.strftime("%Y-%m-%d")


def parse_ts(ts):
    return datetime.fromisoformat(ts.replace("Z", "+00:00")).astimezone().replace(tzinfo=None)


def empty():
    return {"in": 0, "out": 0, "cr": 0, "cw": 0, "msgs": 0}


def add(acc, u):
    acc["in"] += u.get("input_tokens", 0) or 0
    acc["out"] += u.get("output_tokens", 0) or 0
    acc["cr"] += u.get("cache_read_input_tokens", 0) or 0
    acc["cw"] += u.get("cache_creation_input_tokens", 0) or 0
    acc["msgs"] += 1


def build_series(days):
    return [dict(day=day_key(since + timedelta(days=i)), **days.get(day_key(since + timedelta(days=i)), empty())) for i in range(DAYS)]


@lru_cache(maxsize=None)
def repo(path):
    """Nombre del repositorio que contiene `path`, o None si no está en ninguno."""
    d = path
    while d not in ("/", ""):
        if os.path.isdir(d + "/.git"):
            return os.path.basename(d)
        if os.path.isfile(d + "/.git"):         # worktree: cuenta como su repositorio
            main = open(d + "/.git").read().split("gitdir:")[-1].strip().split("/.git/")[0]
            return os.path.basename(main)
        d = os.path.dirname(d)
    return None


def project(cwd, start):
    """Proyecto de un mensaje; si trabaja desde una carpeta temporal, el de la
    carpeta donde empezó la sesión."""
    for path in (cwd, start):
        if path and repo(path):
            return repo(path)
    path = start or cwd or ""
    return "Carpeta personal" if path == HOME else os.path.basename(path) or "Otros"


def claude():
    days = defaultdict(empty)
    projects = defaultdict(Counter)
    models = defaultdict(Counter)
    window = empty()                # actividad durante las últimas 5 h
    seen = set()
    t5 = now - timedelta(hours=5)
    for f in glob.glob(HOME + "/.claude/projects/*/**/*.jsonl", recursive=True):
        try:
            if datetime.fromtimestamp(os.path.getmtime(f)) < since:
                continue
            start = None            # primera carpeta de trabajo de la sesión
            with open(f, errors="replace") as fh:
                for line in fh:
                    if start is None and '"cwd"' in line:
                        try:
                            start = json.loads(line).get("cwd")
                        except ValueError:
                            pass
                    if '"usage"' not in line:
                        continue
                    try:
                        o = json.loads(line)
                    except ValueError:
                        continue
                    m = o.get("message") or {}
                    u = m.get("usage")
                    ts = o.get("timestamp")
                    if not u or not ts or o.get("type") != "assistant":
                        continue
                    key = (m.get("id"), o.get("requestId"))
                    if key in seen:
                        continue
                    seen.add(key)
                    dt = parse_ts(ts)
                    if dt < since:
                        continue
                    day = day_key(dt)
                    add(days[day], u)
                    used = empty()
                    add(used, u)
                    n = used["in"] + used["out"] + used["cr"] + used["cw"]
                    if n:
                        projects[day][project(o.get("cwd"), start)] += n
                        models[day][m.get("model") or "?"] += n
                    if dt >= t5:
                        add(window, u)
        except OSError:
            continue
    return {
        "days": [dict(d, projects=projects[d["day"]], models=models[d["day"]]) for d in build_series(days)],
        "window5h": window,
    }


def agy_folders():
    """Carpeta de trabajo de cada conversación de Antigravity: {id: ruta}."""
    try:
        with open(HOME + "/.gemini/antigravity-cli/cache/conversation_metadata.json") as fh:
            convs = json.load(fh)["conversations"]
        return {cid: unquote(urlparse((c["summary"].get("WorkspaceURIs") or [""])[0]).path) for cid, c in convs.items()}
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        return {}


def agy():
    days = defaultdict(empty)
    projects = defaultdict(Counter)
    models = defaultdict(Counter)
    folders = agy_folders()
    window = empty()
    t5 = now - timedelta(hours=5)
    for f in glob.glob(HOME + "/.gemini/antigravity-cli/brain/*/.system_generated/logs/transcript.jsonl"):
        seen_steps = set()
        folder = folders.get(f.split("/brain/")[1].split("/")[0])
        name = project(folder, folder) if folder else "Sin carpeta"
        try:
            if datetime.fromtimestamp(os.path.getmtime(f)) < since:
                continue
            with open(f, errors="replace") as fh:
                for line in fh:
                    if '"PLANNER_RESPONSE"' not in line:
                        continue
                    try:
                        o = json.loads(line)
                    except ValueError:
                        continue
                    ts = o.get("created_at")
                    if o.get("type") != "PLANNER_RESPONSE" or not ts:
                        continue
                    si = o.get("step_index")
                    if si is not None:
                        if si in seen_steps:
                            continue
                        seen_steps.add(si)
                    try:
                        dt = parse_ts(ts)
                    except (ValueError, TypeError):
                        continue
                    if dt < since:
                        continue
                    u = {
                        "input_tokens": o.get("input_tokens", 0) or 0,
                        "output_tokens": o.get("output_tokens", 0) or 0,
                        "cache_read_input_tokens": o.get("cache_read_tokens", 0) or 0,
                    }
                    day = day_key(dt)
                    add(days[day], u)
                    n = sum(u.values())
                    if n:
                        projects[day][name] += n
                        models[day][o.get("model") or "?"] += n
                    if dt >= t5:
                        add(window, u)
        except OSError:
            continue
    # Sesión: el último log manda. "not logged in" al arrancar es transitorio;
    # cuenta "authenticated successfully" posterior (auth vía keyring).
    logged = False
    try:
        txt = open(sorted(glob.glob(HOME + "/.gemini/antigravity-cli/log/cli-*.log"))[-1], errors="replace").read()
        logged = txt.rfind("authenticated successfully") > txt.rfind("not logged in")
    except (IndexError, OSError):
        pass
    return {
        "days": [dict(d, projects=projects[d["day"]], models=models[d["day"]]) for d in build_series(days)],
        "window5h": window, "loggedIn": logged,
    }


json.dump({"updated": now.isoformat(timespec="seconds"), "claude": claude(), "agy": agy()}, sys.stdout)
