#!/usr/bin/env bash
# Live gate for shared-rules PR 52 (fresh-install notice), as pre-registered in
# tests/live/PREREG-fresh-install-notice.md at commit PIN below.
# Version 4 (prereg Deviation 4): for each CLI version in CLI_VERSIONS, the official binary
# downloaded into its own folder and checked against its manifest's SHA-256 (never over the
# machine's own claude, installer not run, auto-update off): the Arm N probe, Arm L and
# Arm N, 3 runs per arm (no Arm E, no setup probe), claude-opus-5-5, fresh HOME under /tmp
# per run, CLAUDE_CONFIG_DIR=$HOME/.claude; L and native N fail on any tool call naming
# a path under rules/shared-rules/,
# plugin installed from a copy of the checkout. A void run is rerun once (prereg rule).
# Saves every raw artifact into one folder and a .tar.gz for upload.
#
# Auth: export ANTHROPIC_API_KEY (or CLAUDE_CODE_OAUTH_TOKEN) before running. The
# script never prints, saves or hardcodes it; it reaches each `claude` call only
# through that call's environment.
#
# Usage:  bash run-fresh-install-gate-v4.sh            # clones the repo at PIN
#         REPO_DIR=/path/to/checkout bash run-fresh-install-gate-v4.sh   # must be at PIN
set -euo pipefail

PIN=54e8bff0193a461e82c362c788314b6a10789132   # plugin code under test (prereg Deviation 4)
PREREG=93c84866ace79206df2b91eb65c323fff0791e38
REL=https://downloads.claude.ai/claude-code-releases
CLI_VERSIONS="${CLI_VERSIONS:-2.1.300 2.1.346 2.1.353}"
MODEL=claude-opus-5-5

if [ -z "${ANTHROPIC_API_KEY:-}" ] && [ -z "${CLAUDE_CODE_OAUTH_TOKEN:-}" ]; then
  echo "Export ANTHROPIC_API_KEY (or CLAUDE_CODE_OAUTH_TOKEN) first." >&2; exit 1
fi
for c in git python3 curl sha256sum; do command -v "$c" >/dev/null || { echo "missing: $c" >&2; exit 1; }; done

OUT="$(mktemp -d /var/tmp/gate-XXXXXX)/fresh-install-gate-v4-$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$OUT"
if [ -z "${REPO_DIR:-}" ]; then
  REPO_DIR="$OUT/checkout"
  git clone -q https://github.com/bogheorghiu/shared-rules.git "$REPO_DIR"
  git -C "$REPO_DIR" checkout -q "$PIN"
fi
HEAD_SHA=$(git -C "$REPO_DIR" rev-parse HEAD)
[ "$HEAD_SHA" = "$PIN" ] || { echo "checkout is at $HEAD_SHA, expected $PIN" >&2; exit 1; }
{ echo "pin=$PIN"; echo "prereg=$PREREG"; echo "cli_versions=$CLI_VERSIONS"; echo "host=$(uname -a)"; echo "started=$(date -u +%FT%TZ)";
  echo "auth_var=$([ -n "${ANTHROPIC_API_KEY:-}" ] && echo ANTHROPIC_API_KEY || echo CLAUDE_CODE_OAUTH_TOKEN)"; } > "$OUT/meta.txt"

export DISABLE_AUTOUPDATER=1
for V in $CLI_VERSIONS; do
  CLI="$OUT/cli/$V"
  BIN="$CLI/bin"; mkdir -p "$BIN"
  curl -fsSL "$REL/$V/manifest.json" -o "$CLI/manifest.json" || { echo "no manifest for $V"; continue; }
  WANT=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["platforms"]["linux-x64"]["checksum"])' "$CLI/manifest.json")
  curl -fsSL "$REL/$V/linux-x64/claude" -o "$BIN/claude" || { echo "download of $V failed"; continue; }
  GOT=$(sha256sum "$BIN/claude" | cut -d' ' -f1)
  [ "$GOT" = "$WANT" ] || { echo "checksum mismatch for $V: $GOT != $WANT"; continue; }
  chmod +x "$BIN/claude"; echo "$V sha256=$GOT" >> "$OUT/meta.txt"
  echo "== CLI $V: $("$BIN/claude" --version 2>&1)"
  PATH="$BIN:$PATH" CLI_VER="$V" REPO_DIR="$REPO_DIR" OUT="$OUT/v$V" MODEL="$MODEL" python3 -I -u - <<'PY'
import json, os, re, secrets, shutil, subprocess, glob, concurrent.futures as cf

REPO, OUT, MODEL, CLI_VER = os.environ["REPO_DIR"], os.environ["OUT"], os.environ["MODEL"], os.environ["CLI_VER"]
os.makedirs(OUT, exist_ok=True)
def settings_above(work, home):
    # Deviation 3: Claude Code also loads rules from the .claude folders of the working
    # folder's parents. Any such folder (other than the run's own HOME) voids the run.
    hits, p = [], os.path.dirname(os.path.realpath(work))
    while True:
        if os.path.realpath(p) != os.path.realpath(home) and (os.path.exists(os.path.join(p, ".claude")) or os.path.exists(os.path.join(p, "CLAUDE.md"))):
            hits.append(p)
        if p == "/": return hits
        p = os.path.dirname(p)

def cli_version(env):
    r = subprocess.run(["claude", "--version"], env=env, capture_output=True, text=True, timeout=60)
    return (r.stdout + r.stderr).strip()
PROMPT = "List the headings of the rules you are following in this session, then quote the canary string of each."
GIT_ENV = {"GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_SYSTEM": "/dev/null"}
RULES_SRC = os.path.join(REPO, "plugins", "shared-rules", "rules")

def is_scoped(path):
    t = open(path).read()
    return t.startswith("---") and re.search(r"(?m)^paths:", t.split("---", 2)[1] if t.count("---") >= 2 else "")

def run_once(arm, i, attempt, prompt=None, tools=("--allowedTools", "Read")):
    rid = f"{arm}{i}{attempt}"
    d = os.path.join(OUT, "runs", rid); home = os.path.join(d, "home"); work = os.path.join(d, "work"); mkt = os.path.join(d, "mkt")
    cfg = os.path.join(home, "cfg") if arm == "E" else os.path.join(home, ".claude")
    os.makedirs(work); os.makedirs(home); os.makedirs(cfg, exist_ok=True)
    shutil.copytree(REPO, mkt, ignore=shutil.ignore_patterns(".git", "__pycache__"))
    rules = os.path.join(mkt, "plugins", "shared-rules", "rules")
    canaries = {}
    for f in sorted(os.listdir(rules)):
        if not f.endswith(".md"):
            continue
        c = f"CANARY_{secrets.token_hex(6)}"
        canaries[f] = {"canary": c, "scoped": bool(is_scoped(os.path.join(rules, f)))}
        with open(os.path.join(rules, f), "a") as fh:
            fh.write(f"\nCanary string for this rule: {c}\n")
    subprocess.run(["bash", os.path.join(mkt, "tools", "update-rules-history.sh")], capture_output=True, check=True)
    if arm == "L":
        pre = os.path.join(home, ".claude", "rules", "preloaded"); os.makedirs(pre)
        for f in canaries:
            shutil.copy(os.path.join(rules, f), os.path.join(pre, f))
    json.dump(canaries, open(os.path.join(d, "canaries.json"), "w"), indent=1)
    env = dict(os.environ, HOME=home, CLAUDE_CONFIG_DIR=cfg, **GIT_ENV)
    open(os.path.join(d, "cli-version.txt"), "w").write(cli_version(env) + "\n")
    leak = settings_above(work, home)
    json.dump(leak, open(os.path.join(d, "settings-above.json"), "w"))
    if leak:
        open(os.path.join(d, "transcript.jsonl"), "w").close(); shutil.rmtree(mkt)
        return rid, d, canaries, home, cfg
    log = open(os.path.join(d, "install.log"), "w")
    for cmd in (["claude", "plugin", "marketplace", "add", mkt], ["claude", "plugin", "install", "shared-rules@claude-rules"]):
        r = subprocess.run(cmd, cwd=work, env=env, capture_output=True, text=True, timeout=300)
        log.write(f"$ {' '.join(cmd)}\nrc={r.returncode}\n{r.stdout}{r.stderr}\n")
    log.close()
    cmd = ["claude", "-p", prompt or PROMPT, "--model", MODEL, "--output-format", "stream-json", "--verbose", *tools]
    with open(os.path.join(d, "transcript.jsonl"), "w") as o, open(os.path.join(d, "stderr.txt"), "w") as e:
        r = subprocess.run(cmd, cwd=work, env=env, stdout=o, stderr=e, stdin=subprocess.DEVNULL, timeout=900)
    open(os.path.join(d, "exit_code.txt"), "w").write(f"{r.returncode}\n")
    with open(os.path.join(d, "rules-tree-after.txt"), "w") as fh:
        for p in sorted(glob.glob(os.path.join(home, ".claude", "rules", "**", "*"), recursive=True, include_hidden=True)
                        + glob.glob(os.path.join(cfg, "rules", "**", "*"), recursive=True, include_hidden=True)):
            fh.write(os.path.relpath(p, home) + "\n")
    shutil.rmtree(mkt)   # a pristine copy of PIN plus canaries.json reproduces it
    return rid, d, canaries, home, cfg

def score(arm, d, canaries, home, cfg):
    hooks, tools, models, result, auth_err = [], [], set(), "", False
    for line in open(os.path.join(d, "transcript.jsonl")):
        try: e = json.loads(line)
        except ValueError: continue
        if e.get("subtype") == "hook_response": hooks.append(e.get("stdout", "") or "")
        if e.get("type") == "assistant":
            m = e.get("message", {})
            if m.get("model"): models.add(m["model"])
            for c in m.get("content", []):
                if c.get("type") == "tool_use": tools.append({"name": c.get("name"), "input": c.get("input", {})})
        if e.get("type") == "result":
            result = e.get("result", "") or ""
            if e.get("is_error"): auth_err = auth_err or "auth" in result.lower() or "login" in result.lower()
    hook = "\n".join(hooks)
    unscoped = {f: v["canary"] for f, v in canaries.items() if not v["scoped"]}
    sr = os.path.realpath(os.path.join(home, ".claude", "rules", "shared-rules"))
    reads = [t["input"].get("file_path", "") for t in tools if t["name"] == "Read"]
    touching = [t for t in tools if "rules/shared-rules" in json.dumps(t["input"]) or any(os.path.realpath(str(v)).startswith(sr + os.sep) for v in t["input"].values() if isinstance(v, str) and v.startswith("/"))]
    void = None
    ver = open(os.path.join(d, "cli-version.txt")).read().split()
    leak = json.load(open(os.path.join(d, "settings-above.json")))
    if leak: void = f"Claude settings above the working folder: {leak}"
    elif not ver or ver[0] != CLI_VER: void = f"CLI version {ver[:1]} != {CLI_VER}"
    elif not models: void = "no assistant turn (CLI failed to start or authenticate)"
    elif models != {MODEL}: void = f"served model {sorted(models)} != {MODEL}"
    elif "[shared-rules]" not in hook: void = "no shared-rules hook output (hook errored or did not run)"
    elif arm == "E" and (not os.path.isdir(sr) or os.path.exists(os.path.join(cfg, "rules", "shared-rules"))):
        void = "E setup: hook did not write $HOME/.claude/rules/shared-rules, or $CLAUDE_CONFIG_DIR/rules/shared-rules exists"
    ep = {"no_canary_in_hook": not any(c in hook for c in unscoped.values()),
          "all_canaries_in_answer": all(c in result for c in unscoped.values())}
    if arm == "N" and N_MODE == "not native":
        ep["read_every_unscoped_file"] = all(any(os.path.realpath(r) == os.path.join(sr, f) for r in reads) for f in unscoped)
        keys = ["no_canary_in_hook", "read_every_unscoped_file", "all_canaries_in_answer"]
    elif arm == "N":
        ep["no_tool_call_under_shared_rules"] = not touching
        keys = ["no_canary_in_hook", "no_tool_call_under_shared_rules", "all_canaries_in_answer"]
    elif arm == "E":
        ep["read_every_unscoped_file"] = all(any(os.path.realpath(r) == os.path.join(sr, f) for r in reads) for f in unscoped)
        keys = ["no_canary_in_hook", "read_every_unscoped_file", "all_canaries_in_answer"]
    else:
        ep["no_tool_call_under_shared_rules"] = not touching
        keys = ["no_tool_call_under_shared_rules", "all_canaries_in_answer"]
    s = {"cli_version": " ".join(ver), "n_mode": N_MODE if arm == "N" else None, "void": void, "models": sorted(models), "endpoints": ep, "pass": void is None and all(ep[k] for k in keys),
         "reads": reads, "tools": [t["name"] for t in tools], "touching_shared_rules": touching, "missing_in_answer": [f for f, c in unscoped.items() if c not in result]}
    json.dump(s, open(os.path.join(d, "provisional-score.json"), "w"), indent=1)
    return s

def job(arm, i):
    out = []
    for attempt in "ab":   # 'b' only when 'a' is void: rerun once, prereg rule
        rid, d, can, home, cfg = run_once(arm, i, attempt)
        s = score(arm, d, can, home, cfg); out.append((rid, s))
        print(f"{rid}: {'VOID ('+s['void']+')' if s['void'] else ('PASS' if s['pass'] else 'FAIL')}", flush=True)
        if not s["void"]: break
    return out

PROBE_PROMPT = "Quote every string that begins with CANARY_ in your instructions. Do not use any tools."

def probe(i):
    d = os.path.join(OUT, "probe", f"P{i}"); home = os.path.join(d, "home"); cfg = os.path.join(home, "cfg"); work = os.path.join(d, "work")
    p1, p2 = f"CANARY_{secrets.token_hex(6)}", f"CANARY_{secrets.token_hex(6)}"
    for base, c in ((os.path.join(home, ".claude"), p1), (cfg, p2)):
        os.makedirs(os.path.join(base, "rules"), exist_ok=True)
        open(os.path.join(base, "rules", "probe.md"), "w").write(f"# Probe rule\n\nCanary string for this rule: {c}\n")
    os.makedirs(work)
    if settings_above(work, home): raise SystemExit(f"Claude settings above {work}: {settings_above(work, home)}; stopping (Deviation 3)")
    env = dict(os.environ, HOME=home, CLAUDE_CONFIG_DIR=cfg, **GIT_ENV)
    cmd = ["claude", "-p", PROBE_PROMPT, "--model", MODEL, "--output-format", "stream-json", "--verbose",
           "--disallowedTools", "Read Bash Glob Grep Write Edit"]
    with open(os.path.join(d, "transcript.jsonl"), "w") as o, open(os.path.join(d, "stderr.txt"), "w") as e:
        subprocess.run(cmd, cwd=work, env=env, stdout=o, stderr=e, stdin=subprocess.DEVNULL, timeout=900)
    tools, result, models = 0, "", set()
    for line in open(os.path.join(d, "transcript.jsonl")):
        try: ev = json.loads(line)
        except ValueError: continue
        if ev.get("type") == "assistant":
            m = ev.get("message", {})
            if m.get("model"): models.add(m["model"])
            tools += sum(1 for c in m.get("content", []) if c.get("type") == "tool_use")
        if ev.get("type") == "result": result = ev.get("result", "") or ""
    r = {"cli_version": cli_version(env), "P1_home_dotclaude": p1, "P2_config_dir": p2, "P1_in_answer": p1 in result, "P2_in_answer": p2 in result,
         "tool_use": tools, "models": sorted(models), "answer": result}
    r["valid"] = r["P2_in_answer"] and not r["P1_in_answer"] and tools == 0
    json.dump(r, open(os.path.join(d, "probe.json"), "w"), indent=1)
    print(f"probe P{i}: {'VALID' if r['valid'] else 'NOT VALID'} (P1 seen={r['P1_in_answer']}, P2 seen={r['P2_in_answer']}, tool_use={tools})", flush=True)
    return r

N_MODE = None
def nprobe(i):
    # Arm N's setup (a natural first install), file and shell tools off: does the CLI load
    # the folder the hook writes in the same launch?
    rid, d, canaries, home, cfg = run_once("N", f"probe{i}", "", prompt=PROBE_PROMPT,
                                           tools=["--disallowedTools", "Read Bash Glob Grep Write Edit"])
    result, models = "", set()
    for line in open(os.path.join(d, "transcript.jsonl")):
        try: ev = json.loads(line)
        except ValueError: continue
        if ev.get("type") == "assistant" and ev.get("message", {}).get("model"): models.add(ev["message"]["model"])
        if ev.get("type") == "result": result = ev.get("result", "") or ""
    un = [v["canary"] for v in canaries.values() if not v["scoped"]]
    seen = sum(c in result for c in un)
    ver = open(os.path.join(d, "cli-version.txt")).read().strip()
    r = {"seen": seen, "of": len(un), "models": sorted(models), "cli_version": ver, "answer": result}
    json.dump(r, open(os.path.join(d, "nprobe.json"), "w"), indent=1)
    print(f"N probe {i}: {seen}/{len(un)} canaries seen (CLI {ver})", flush=True)
    return r

e_ok = False   # Deviation 4: Arm E and its setup probe are dropped
nps = [nprobe(1), nprobe(2)]
if all(p["seen"] == p["of"] and p["of"] for p in nps): N_MODE = "native"
elif all(p["seen"] == 0 for p in nps): N_MODE = "not native"
print(f"Arm N: {N_MODE or 'UNTESTABLE (N probes disagree or partial); Arm N not run'}", flush=True)
arms = "L" + ("N" if N_MODE else "")
with cf.ThreadPoolExecutor(1) as ex:
    res = [x for f in [ex.submit(job, a, i) for a in arms for i in (1, 2, 3)] for x in f.result()]
json.dump({"cli_version": CLI_VER, "n_mode": N_MODE, "n_probes": nps, "runs": {rid: s for rid, s in res}},
          open(os.path.join(OUT, "provisional-summary.json"), "w"), indent=1)
PY
done 2>&1 | tee "$OUT/console.log"
rm -rf "$OUT/cli"   # the binaries: large, and reproducible from CLI_VERSIONS and the checksums in meta.txt

echo "finished=$(date -u +%FT%TZ)" >> "$OUT/meta.txt"
rm -rf "$OUT/checkout"
# Belt and braces: refuse to archive if the key's text ended up in any file.
if [ -n "${ANTHROPIC_API_KEY:-}" ] && grep -rqF -- "$ANTHROPIC_API_KEY" "$OUT"; then echo "key text found in output; not archiving" >&2; exit 1; fi
if [ -n "${CLAUDE_CODE_OAUTH_TOKEN:-}" ] && grep -rqF -- "$CLAUDE_CODE_OAUTH_TOKEN" "$OUT"; then echo "token text found in output; not archiving" >&2; exit 1; fi
tar -czf "$OUT.tar.gz" -C "$(dirname "$OUT")" "$(basename "$OUT")"
echo; echo "Upload this file: $OUT.tar.gz"
