"""Measure one fresh FeedBench run on the connected Orange Pi 5 Ultra."""
import argparse
from datetime import datetime
import json
import math
from pathlib import Path
import re
import time

from install import hdc

BUNDLE = 'org.opi.feedbench'


def shell(command):
    return hdc('shell', command)


def threads(pid, name):
    rows = shell(f'ps -T -p {pid}').splitlines()
    return [int(row.split()[1]) for row in rows if row.split()[-1] == name]


def counters(raw, tids, cores):
    pattern = (r'hw-(cpu-cycles|instructions) id:\d+\(c(\d+):p(\d+)\) '
               r'timeEnabled:(\d+) timeRunning:(\d+) value:(\d+)')
    values = {}
    for event, cpu, tid, enabled, running, value in re.findall(pattern, raw):
        values[int(tid), int(cpu), event] = int(enabled), int(running), int(value)
    result = []
    for tid, name in tids.items():
        counts = {}
        running = 0
        enabled = 0
        for cpu, model in enumerate(cores):
            ce, cr, cycles = values[tid, cpu, 'cpu-cycles']
            ie, ir, instructions = values[tid, cpu, 'instructions']
            running += cr
            enabled = max(enabled, ce)
            if cycles == 0 and instructions == 0:
                continue
            if not (ce and ie and cr and ir and cycles and instructions):
                raise ValueError(f'Incomplete event group on TID {tid}, CPU {cpu}')
            counts.setdefault(model, [0, 0])
            counts[model][0] += cycles
            counts[model][1] += instructions
        # Per-CPU enabled time includes descheduled CPUs. Sum actual runtime once per TID.
        entry = dict(name=name, tid=tid, coverage=round(running / enabled, 4) if enabled else None, by_core={})
        for model, (cycles, instructions) in counts.items():
            entry['by_core'][model] = dict(cycles=cycles, instructions=instructions, ipc=round(instructions / cycles, 4))
        result.append(entry)
    return result


def measure(args):
    params = vars(args).copy()
    seconds = params.pop('seconds')
    want = ' '.join(f'--pi {key} {value}' for key, value in params.items())
    system = shell('param get const.ohos.fullname')
    midrs = shell('cat /sys/devices/system/cpu/cpu*/regs/identification/midr_el1').split()
    cores = [{0xD05: 'A55', 0xD0B: 'A76'}[(int(x, 16) >> 4) & 0xfff] for x in midrs]
    shell(f'aa force-stop {BUNDLE}')
    print(shell(f'aa start -a EntryAbility -b {BUNDLE} {want}'), flush=True)
    time.sleep(5)  # Let short-lived startup render workers exit before binding TIDs.
    app = int(shell(f'pidof {BUNDLE}'))
    rs = int(shell('pidof render_service'))
    log_cmd = f'hilog -x -T FeedBench -P {app}'
    expected = 'READY ' + ' '.join(f'{key}={value}' for key, value in params.items())
    # At maximum load the first scene and video may take longer than five seconds.
    deadline = time.monotonic() + 25
    while True:
        before = shell(log_cmd)
        running = before.partition('PLAY clip=0')[2] if args.video else before
        if expected in before and running.count('TICK') >= 2:
            break
        if 'VIDEO_ERROR' in before or time.monotonic() >= deadline or shell(f'pidof {BUNDLE}') != str(app):
            raise RuntimeError('Workload failed to start: ' + before)
        time.sleep(0.5)
    win = shell("hidumper -s WindowManagerService -a '-a'")
    match = re.search(rf'^(feedbench\d+)\s+\d+\s+{app}\s+(\d+)\s', win, re.M)
    if not match or not re.search(rf'Focus window:\s+{match[2]}\b', win):
        raise RuntimeError('FeedBench is not focused. Check the display and lock screen.')
    surface, wid = match.groups()
    tree = shell(f"hidumper -s WindowManagerService -a '-w {wid} -render'")
    count = re.search(r'UINodeCount:\s*(\d+)', tree)
    ui_nodes = int(count[1]) if count else None
    if count is None:
        print('WindowManager omitted UINodeCount. Raw dump:', tree, flush=True)
    tids = {app: 'ArkUI', rs: 'render_service'}
    for pid, name in [(app, 'RSRenderThread'), (rs, 'RSUniRenderThre')]:
        for tid in threads(pid, name):
            tids[tid] = name
    unified = shell('if [ -f /etc/unirender.config ]; then cat /etc/unirender.config; fi') == 'ENABLED_FOR_ALL'
    source = 'composer' if unified else surface
    print(expected, 'UI nodes', ui_nodes, flush=True)
    cmd = (f"hiperf stat -t {','.join(map(str, tids))} -d {seconds} --per-thread --per-core "
           "--no-inherit --verbose -g hw-cpu-cycles:u,hw-instructions:u")
    clear = shell(f"hidumper -s 10 -a '{source} fpsClear'")
    before = shell(log_cmd)
    # This board timestamps presentation fences on CLOCK_MONOTONIC. A fence queued
    # before fpsClear can complete afterwards with an older presentation time.
    if unified:
        cmd = f"head -3 /proc/timer_list; {cmd}; head -3 /proc/timer_list"
    raw = shell(cmd)
    stamps = shell(f"hidumper -s 10 -a '{source} fps'")
    logs = shell(log_cmd)
    out = Path('results') / datetime.now().strftime('%Y%m%d-%H%M%S')
    out.mkdir(parents=True)
    print(out)
    (out / 'hiperf.txt').write_text(cmd + '\n' + raw, encoding='utf8')
    (out / 'app.txt').write_text(tree + '\n' + logs, encoding='utf8')
    (out / ('composer.txt' if unified else 'surface.txt')).write_text(clear + '\n' + stamps, encoding='utf8')
    if 'Timeout exit' not in raw or 'hw-cpu-cycles id:' not in raw:
        raise RuntimeError('hiperf did not complete. Check hiperf.txt.')
    if (re.search('VIDEO_ERROR|HIDDEN|PAUSE|SWIPE|TUNE|MODE browse=', logs) or logs.count('READY') > 1
            or shell(f'pidof {BUNDLE}') != str(app) or shell('pidof render_service') != str(rs)):
        raise RuntimeError('Playback error, interrupted run or process change. Check app.txt.')
    ticks = re.findall(r'TICK ms=(\d+) ticks=(\d+)', logs)
    start = re.findall(r'TICK ms=(\d+) ticks=(\d+)', before)[-1]
    ms, steps = (int(end) - int(begin) for begin, end in zip(start, ticks[-1]))
    if ms <= 0 or steps <= 0:
        raise RuntimeError('Workload stalled. Check app.txt.')
    if ms < (seconds - 1.5) * 1000:
        print('Short tick window:', ms, 'ms. Check app.txt before comparing with PMU counts.')
    samples = sorted(int(v) for v in stamps.splitlines() if v.isdigit() and int(v))
    if unified:
        first, last = map(int, re.findall(r'now at (\d+) nsecs', raw))
        samples = [v for v in samples if first <= v <= last]
    intervals = sorted((b - a) / 1e6 for a, b in zip(samples, samples[1:]))
    # Dump outside the PMU interval. The same node can occur in multiple dump sections.
    canvas = None
    if unified:
        ids = shell(r"hidumper -s 10 -a RSTree | grep -oE 'CANVAS_NODE\[[0-9]+'")
        canvas = len({n for n in map(int, re.findall(r'CANVAS_NODE\[(\d+)', ids)) if n >> 32 == app})
        if not canvas:
            raise RuntimeError('No FeedBench Canvas nodes in UniRender dump')
    stats = dict(system=system, options=params, seconds=seconds, ui_nodes=ui_nodes,
                 tick_hz=round(steps * 1000 / ms, 2), tick_window_ms=ms, ticks=steps,
                 rs_canvas=canvas, fps_source=source, surface_samples=0 if unified else len(samples),
                 surface_hz=None, p95_ms=None, cores=cores,
                 threads=counters(raw, tids, cores))
    hz = p95 = None
    if 'is cleared' in clear and intervals:
        hz = round(len(intervals) * 1000 / sum(intervals), 2)
        p95 = round(intervals[math.ceil(0.95 * len(intervals)) - 1], 2)
    if unified:
        stats.update(composer_samples=len(samples), composer_hz=hz, composer_p95_ms=p95)
    else:
        stats.update(surface_hz=hz, p95_ms=p95)
    (out / 'summary.json').write_text(json.dumps(stats, indent=2) + '\n', encoding='utf8')
    print('RS canvas', canvas, 'Tick Hz', stats['tick_hz'], source, 'Hz', hz, 'P95 ms', p95)
    for t in stats['threads']:
        print(t['name'], t['tid'], 'IPC', {k: v['ipc'] for k, v in t['by_core'].items()}, 'coverage', t['coverage'])


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--nodes', type=int, default=1024)
    parser.add_argument('--dirty', type=int)
    parser.add_argument('--hz', type=int, default=60)
    parser.add_argument('--spread', type=int, choices=[0, 1], default=1)
    parser.add_argument('--mixed', type=int, choices=[0, 1, 2], default=2)
    parser.add_argument('--video', type=int, choices=[0, 1], default=1)
    parser.add_argument('--seconds', type=int, default=5)
    args = parser.parse_args()
    if args.dirty is None:
        args.dirty = min(args.nodes, 128)
    if not (1 <= args.nodes <= 4096 and 0 <= args.dirty <= args.nodes and 1 <= args.hz <= 60):
        parser.error('Require 0 <= dirty <= nodes, nodes 1..4096 and hz 1..60')
    if not 3 <= args.seconds <= 45:
        parser.error('Choose a 3..45 second PMU window')
    try:
        measure(args)
    finally:
        shell(f'aa force-stop {BUNDLE}')
