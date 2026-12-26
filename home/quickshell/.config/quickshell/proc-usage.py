#!/usr/bin/env python3
"""Qué programas usan CPU, RAM y GPU. Lo lanza CpuRamWidget.qml solo mientras su
panel está abierto; imprime una línea json cada 2 s:

  cpu  % del total del equipo (todos los hilos = 100)
  ram  MiB reales (PSS: la memoria compartida se reparte, no se cuenta dos veces)
  gpu  % de tiempo ocupando la GPU (solo procesos del usuario; amdgpu/fdinfo)

Los procesos de un mismo programa van sumados. De los de otros usuarios (root)
no se puede leer el PSS y se usa su memoria no compartida.
"""
import json, os, re, sys, time
from collections import Counter, defaultdict
from glob import glob

TICK = os.sysconf("SC_CLK_TCK")
PAGE = os.sysconf("SC_PAGE_SIZE")
NCPU = os.cpu_count() or 1
PSS_MIN = 20 << 20      # por debajo no compensa leer smaps
KTHREAD = 0x200000
ME = str(os.getpid())


def read(path):
    with open(path, errors="replace") as f:
        return f.read()


def num(path):
    try:
        return int(read(path))
    except (OSError, ValueError):
        return None


def base_name(pid, comm):
    """Nombre del programa por su ejecutable (los hilos/procesos hijos de un
    navegador se llaman 'Isolated Web Co' y similares, que no dice nada)."""
    try:
        exe = os.path.basename(os.readlink(f"/proc/{pid}/exe").removesuffix(" (deleted)"))
    except OSError:
        return comm
    if not re.search(r"[A-Za-z]", exe):
        return comm
    if re.match(r"(python|node|bun|java|ruby|perl)[\d.]*$", exe):
        args = [a for a in read(f"/proc/{pid}/cmdline").split("\0")[1:] if a and a[0] != "-"]
        return f"{exe} ({os.path.basename(args[0])[:24]})" if args else exe
    return exe.removesuffix("-bin")


names = {}      # (pid, arranque) -> nombre


def scan():
    procs = {}
    for pid in filter(str.isdigit, os.listdir("/proc")):
        if pid == ME:       # medirse a sí mismo solo mete ruido
            continue
        try:
            stat = read(f"/proc/{pid}/stat")
            comm = stat[stat.index("(") + 1:stat.rindex(")")]
            f = stat[stat.rindex(")") + 2:].split()
            key = (pid, f[19])
            if int(f[6]) & KTHREAD:
                name = "kernel"
            else:
                name = names.get(key) or base_name(pid, comm)
            res, shared = map(int, read(f"/proc/{pid}/statm").split()[1:3])
            procs[key] = dict(name=name, ppid=f[1], cpu=int(f[11]) + int(f[12]),
                              rss=res * PAGE, private=(res - shared) * PAGE)
        except (OSError, ValueError, IndexError):
            continue
    label_electron(procs)
    names.clear()
    names.update((k, p["name"]) for k, p in procs.items())
    return procs


def label_electron(procs):
    """Las apps Electron comparten ejecutable: se nombran por su carpeta de datos,
    que solo aparece en los procesos hijos."""
    by_pid = {k[0]: p for k, p in procs.items()}
    family = defaultdict(list)
    for (pid, _), p in procs.items():
        if not re.match(r"electron\d*$", p["name"]):
            continue
        root = pid
        while (up := by_pid.get(by_pid[root]["ppid"])) and re.match(r"electron\d*$", up["name"]):
            root = by_pid[root]["ppid"]
        family[root].append(pid)
    for pids in family.values():
        for pid in pids:
            try:
                m = re.search(r"--user-data-dir=(.+?)(?: --|\0|$)", read(f"/proc/{pid}/cmdline"))
            except OSError:
                continue
            if m:
                for q in pids:
                    by_pid[q]["name"] = os.path.basename(m[1].rstrip("/"))
                break


def ram(procs):
    out = Counter()
    for (pid, _), p in procs.items():
        size = p["private"]
        if p["rss"] >= PSS_MIN:
            try:
                size = int(re.search(r"^Pss:\s+(\d+)", read(f"/proc/{pid}/smaps_rollup"), re.M)[1]) << 10
            except (OSError, TypeError):
                pass
        out[p["name"]] += size
    return out


def gpu_time(procs):
    """ns de motor de GPU por cliente DRM: {id: (programa, ns)}."""
    out = {}
    for (pid, _), p in procs.items():
        if p["name"] == "kernel":
            continue
        try:
            for fd in os.listdir(f"/proc/{pid}/fd"):
                if not os.readlink(f"/proc/{pid}/fd/{fd}").startswith("/dev/dri/"):
                    continue
                info = read(f"/proc/{pid}/fdinfo/{fd}")
                cid = re.search(r"^drm-client-id:\s*(\d+)", info, re.M)
                if cid and cid[1] not in out:
                    out[cid[1]] = (p["name"], sum(map(int, re.findall(r"^drm-engine-[\w-]+:\s*(\d+) ns", info, re.M))))
        except OSError:
            continue
    return out


def gpu_info():
    for busy in glob("/sys/class/drm/card*/device/gpu_busy_percent"):
        d = os.path.dirname(busy)
        hw = (glob(d + "/hwmon/hwmon*") or [""])[0]
        return dict(busy=num(busy), vram=num(d + "/mem_info_vram_used"), vramTotal=num(d + "/mem_info_vram_total"),
                    gtt=num(d + "/mem_info_gtt_used"), temp=num(hw + "/temp1_input"), freq=num(hw + "/freq1_input"))
    return None


def tmpfs():
    """Bytes de archivos guardados en carpetas que viven en la RAM."""
    seen, total = set(), 0
    for line in read("/proc/mounts").splitlines():
        kind, path = line.split()[2], line.split()[1]
        if kind != "tmpfs":
            continue
        try:
            dev, v = os.stat(path).st_dev, os.statvfs(path)
        except OSError:
            continue
        if dev not in seen:
            seen.add(dev)
            total += (v.f_blocks - v.f_bfree) * v.f_frsize
    return total


def system_ram():
    """MiB que no son de ningún programa: gráficos, kernel y el margen que Linux
    descuenta de MemAvailable sin que nadie lo use."""
    m = {k: int(v.split()[0]) for k, v in (l.split(":") for l in read("/proc/meminfo").splitlines())}
    gpu = m.get("GPUActive", 0) + m.get("GPUReclaim", 0)
    cache = m["Active(file)"] + m["Inactive(file)"] + m["SReclaimable"]
    known = m["AnonPages"] + m["Cached"] + m["Buffers"] + m.get("SwapCached", 0) + m["SReclaimable"] + gpu
    return dict(gpu=gpu / 1024, kernel=max(0, m["MemTotal"] - m["MemFree"] - known) / 1024,
                margin=max(0, m["MemFree"] + cache - m["MemAvailable"]) / 1024)


def top(counter, n, floor):
    return [dict(name=k, v=round(v, 2)) for k, v in counter.most_common(n) if v >= floor]


def main():
    t0, p0 = time.monotonic(), scan()
    g0 = gpu_time(p0)
    wait = 0.7          # la primera medida, cuanto antes
    while True:
        time.sleep(wait)
        wait = 2
        t1, p1 = time.monotonic(), scan()
        g1 = gpu_time(p1)
        dt = t1 - t0
        cpu, gpu = Counter(), Counter()
        for k, p in p1.items():
            if k in p0:
                cpu[p["name"]] += (p["cpu"] - p0[k]["cpu"]) / TICK / dt / NCPU * 100
        for cid, (name, ns) in g1.items():
            if cid in g0:
                gpu[name] += max(0, ns - g0[cid][1]) / 1e9 / dt * 100
        mem = ram(p1)
        print(json.dumps(dict(
            cpu=top(cpu, 5, 0.05), ram=top(Counter({k: v / 2**20 for k, v in mem.items()}), 5, 1),
            ramAll=sum(mem.values()) / 2**20, tmp=tmpfs() / 2**20, sys=system_ram(),
            gpu=top(gpu, 5, 0.1), gpuInfo=gpu_info())), flush=True)
        t0, p0, g0 = t1, p1, g1


try:
    main()
except (KeyboardInterrupt, BrokenPipeError):
    sys.exit(0)
