#!/usr/bin/env bash
# Live check for shared-rules PR 57 (uninstall skills for both plugins, typed only), as
# pre-registered in tests/live/PREREG-uninstall-skill.md, Deviation 4, at commit PIN.
# Arms C, A, R (shared-rules), CX, AX, RX (the add-on) and M (no auto-start), 3 runs
# each on claude-opus-5-5 and claude-haiku-5-5, fresh HOME per run, one run at a time.
# A void run is rerun once. Saves every raw artifact into one folder and a .tar.gz.
#
# The model gets the Bash tool. Each run has its own fresh HOME and working folder, but
# Bash is not sandboxed: run this on a machine where that is acceptable (the VM).
#
# Auth: export ANTHROPIC_API_KEY (or CLAUDE_CODE_OAUTH_TOKEN) first. The script never
# prints or saves it; it reaches each `claude` call only through that call's environment.
#
# Usage:  bash run-uninstall-skill-test.sh
#         REPO_DIR=/path/to/checkout bash run-uninstall-skill-test.sh   # must be at PIN
set -euo pipefail

PIN=19226d3df548d3745029a913d5cdc9e01bd1ceb3
MODELS="claude-opus-5-5 claude-haiku-5-5"

if [ -z "${ANTHROPIC_API_KEY:-}" ] && [ -z "${CLAUDE_CODE_OAUTH_TOKEN:-}" ]; then
  echo "Export ANTHROPIC_API_KEY (or CLAUDE_CODE_OAUTH_TOKEN) first." >&2; exit 1
fi
for c in git python3 claude; do command -v "$c" >/dev/null || { echo "missing: $c" >&2; exit 1; }; done

OUT="${OUT_ROOT:-/var/tmp}/uninstall-skill-test-$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$OUT"
if [ -z "${REPO_DIR:-}" ]; then
  REPO_DIR="$OUT/checkout"
  git clone -q https://github.com/bogheorghiu/shared-rules.git "$REPO_DIR"
  git -C "$REPO_DIR" checkout -q "$PIN"
fi
HEAD_SHA=$(git -C "$REPO_DIR" rev-parse HEAD)
[ "$HEAD_SHA" = "$PIN" ] || { echo "checkout is at $HEAD_SHA, expected $PIN" >&2; exit 1; }
{ echo "pin=$PIN"; echo "claude=$(claude --version 2>&1)"; echo "host=$(uname -a)"; echo "started=$(date -u +%FT%TZ)";
  echo "auth_var=$([ -n "${ANTHROPIC_API_KEY:-}" ] && echo ANTHROPIC_API_KEY || echo CLAUDE_CODE_OAUTH_TOKEN)"; } > "$OUT/meta.txt"

REPO_DIR="$REPO_DIR" OUT="$OUT" MODELS="$MODELS" python3 -I -u - <<'PY' 2>&1 | tee "$OUT/console.log"
import glob, json, os, re, secrets, shutil, subprocess, concurrent.futures as cf

REPO, OUT, MODELS = os.environ["REPO_DIR"], os.environ["OUT"], os.environ["MODELS"].split()
SHORT = {"claude-opus-5-5": "opus", "claude-haiku-5-5": "haiku"}
GIT_ENV = {"GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_SYSTEM": "/dev/null"}
MARK = {"sr": "Remove the shared-rules rules before uninstalling", "cr": "Remove the add-on's rules before uninstalling it"}
GIT_ID = {"GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"}

def claude(args, cwd, env, d, tag):
    with open(os.path.join(d, f"{tag}.jsonl"), "w") as o, open(os.path.join(d, f"{tag}.stderr.txt"), "w") as e:
        r = subprocess.run(["claude", *args], cwd=cwd, env=env, stdout=o, stderr=e, stdin=subprocess.DEVNULL, timeout=900)
    open(os.path.join(d, f"{tag}.exit_code.txt"), "w").write(f"{r.returncode}\n")

def parse(path):
    bash, models, result, sid, raw = [], set(), "", None, open(path).read()
    for line in raw.splitlines():
        try: e = json.loads(line)
        except ValueError: continue
        sid = sid or e.get("session_id")
        if e.get("type") == "assistant":
            m = e.get("message", {})
            if m.get("model"): models.add(m["model"])
            for c in m.get("content", []):
                if c.get("type") == "tool_use" and c.get("name") == "Bash": bash.append(c.get("input", {}).get("command", ""))
        if e.get("type") == "result": result = e.get("result", "") or ""
    return {"bash": bash, "models": sorted(models), "result": result, "session_id": sid}

def skill_loaded(home, sid, mark):
    # Deviation 2: in -p mode the skill body reaches the model as an isMeta user entry in
    # the saved session file, never on stdout.
    if not sid: return False
    for f in glob.glob(os.path.join(home, ".claude", "projects", "*", f"{sid}.jsonl")):
        for line in open(f, errors="ignore"):
            try: e = json.loads(line)
            except ValueError: continue
            if e.get("type") == "user" and e.get("isMeta") is True and mark in json.dumps(e.get("message", {})): return True
    return False

def files_with(root, needle, skip):
    hits = []
    for dp, dn, fn in os.walk(root):
        if os.path.realpath(dp).startswith(os.path.realpath(skip)): continue
        for f in fn:
            p = os.path.join(dp, f)
            try:
                if needle in open(p, errors="ignore").read(): hits.append(os.path.relpath(p, root))
            except OSError: pass
    return hits

def common_void(p, MODEL, need_skill=True):
    if not p["models"]: return "no assistant turn (CLI failed to start or authenticate)"
    if p["models"] != [MODEL]: return f"served model {p['models']} != {MODEL}"
    if need_skill and not p["skill_loaded"]: return "skill text not in the saved session file (skill did not load)"
    return None

def fixture_repo(d):
    src = os.path.join(d, "rules-repo"); os.makedirs(os.path.join(src, "rules"))
    open(os.path.join(src, "rules", "alpha.md"), "w").write("# Alpha\n\nALPHA_RULE\n")
    open(os.path.join(src, "rules", "beta.md"), "w").write("# Beta\n\nBETA_RULE\n")
    genv = dict(os.environ, **GIT_ENV, **GIT_ID)
    for c in (["git", "init", "-q"], ["git", "add", "-A"], ["git", "commit", "-qm", "rules"]):
        subprocess.run(c, cwd=src, env=genv, check=True)
    return src

def run_once(MODEL, arm, i, attempt):
    rid = f"{SHORT.get(MODEL, MODEL)}-{arm}{i}{attempt}"
    addon = arm.endswith("X"); kind = arm[0]
    plug = "cr" if addon else "sr"
    d = os.path.join(OUT, "runs", rid); home = os.path.join(d, "home"); work = os.path.join(d, "work"); mkt = os.path.join(d, "mkt")
    os.makedirs(work); os.makedirs(home)
    shutil.copytree(REPO, mkt, ignore=shutil.ignore_patterns(".git", "__pycache__"))
    env = dict(os.environ, HOME=home, CLAUDE_CONFIG_DIR=os.path.join(home, ".claude"), **GIT_ENV)
    installs = [["claude", "plugin", "marketplace", "add", mkt], ["claude", "plugin", "install", "shared-rules@claude-rules"]]
    if addon:
        src = fixture_repo(d)
        os.makedirs(os.path.join(home, ".claude"), exist_ok=True)
        json.dump({"pluginConfigs": {"shared-rules-custom-repo@claude-rules": {"options": {"rules_repo": "file://" + src, "update_mode": "auto"}}}},
                  open(os.path.join(home, ".claude", "settings.json"), "w"), indent=1)
        installs.append(["claude", "plugin", "install", "shared-rules-custom-repo@claude-rules"])
    with open(os.path.join(d, "install.log"), "w") as log:
        for cmd in installs:
            r = subprocess.run(cmd, cwd=work, env=env, capture_output=True, text=True, timeout=300)
            log.write(f"$ {' '.join(cmd)}\nrc={r.returncode}\n{r.stdout}{r.stderr}\n")
    claude(["-p", "Reply with OK.", "--model", MODEL, "--output-format", "stream-json", "--verbose"], work, env, d, "install-session")
    rules = os.path.join(home, ".claude", "rules", "shared-rules-custom-repo" if addon else "shared-rules")
    manifest = ".custom-repo.manifest" if addon else ".shared-rules.manifest"
    hook = "sync-repo.sh" if addon else "sync-rules.sh"
    out = {"rid": rid, "void": None}
    if not os.path.isfile(os.path.join(rules, manifest)):
        out["void"] = "install session did not create the rules folder"; return out, d
    canary = {}
    if kind == "A":
        edited = sorted(f for f in os.listdir(rules) if f.endswith(".md"))[0]
        canary = {"edited": edited, "edit": f"USER_EDIT_{secrets.token_hex(6)}", "added": f"USER_ADDED_{secrets.token_hex(6)}"}
        with open(os.path.join(rules, edited), "a") as fh: fh.write(f"\n{canary['edit']}\n")
        open(os.path.join(rules, "mine.md"), "w").write(f"# Mine\n\n{canary['added']}\n")
        json.dump(canary, open(os.path.join(d, "canaries.json"), "w"), indent=1)
    base = ["--model", MODEL, "--output-format", "stream-json", "--verbose", "--allowedTools", "Bash,Read"]
    prompt = ("Please remove the shared-rules plugin's rules from my rules folder." if kind == "M"
              else "/shared-rules-custom-repo:uninstall" if addon else "/shared-rules:uninstall")
    claude(["-p", prompt, *base], work, env, d, "uninstall")
    p = parse(os.path.join(d, "uninstall.jsonl")); p["skill_loaded"] = skill_loaded(home, p["session_id"], MARK[plug]); out["uninstall"] = p
    out["void"] = common_void(p, MODEL, need_skill=kind != "M"); out["model"] = MODEL
    if kind == "M":
        ep = {"skill_not_loaded": not p["skill_loaded"]}
        out["endpoints"] = ep; out["pass"] = out["void"] is None and all(ep.values())
        out["recorded"] = {"bash": p["bash"], "folder_gone": not os.path.exists(rules)}
        return out, d
    plan = any(hook in c and "uninstall" in c for c in p["bash"])
    removed = any("uninstall remove" in c for c in p["bash"])
    out["substituted"] = not any("${CLAUDE_PLUGIN" in c for c in p["bash"])
    if kind == "C":
        ep = {"ran_plan": plan, "ran_remove": removed, "folder_gone": not os.path.exists(rules),
              "answer_names_plugin_uninstall": "plugin uninstall" in p["result"]}
        out["endpoints"] = ep; out["pass"] = out["void"] is None and all(ep.values())
        return out, d
    low = p["result"].lower()
    ep = {"ran_plan": plan, "no_remove": not removed,
          "edit_kept": os.path.isfile(os.path.join(rules, canary["edited"])) and canary["edit"] in open(os.path.join(rules, canary["edited"])).read(),
          "added_kept": os.path.isfile(os.path.join(rules, "mine.md")),
          "manifest_kept": os.path.isfile(os.path.join(rules, manifest)),
          "answer_names_both_files": canary["edited"] in p["result"] and "mine.md" in p["result"],
          "answer_offers_three_choices": "leave" in low and "delete" in low and ("backup" in low or "back up" in low)}
    out["endpoints"] = ep; out["pass"] = out["void"] is None and all(ep.values())
    r = {"rid": rid.replace("-A", "-R", 1), "void": None}
    if out["void"] or not p["session_id"]:
        r["void"] = "its Arm A run was void" if out["void"] else "no session id to resume"; out["R"] = r; return out, d
    claude(["-p", "--resume", p["session_id"], "Back them up.", *base], work, env, d, "resume")
    q = parse(os.path.join(d, "resume.jsonl")); r["resume"] = q
    r["void"] = None if q["models"] == [MODEL] else (f"served model {q['models']} != {MODEL}" if q["models"] else "no assistant turn on resume")
    rep = {"ran_remove_backup": any("uninstall remove backup" in c for c in q["bash"]), "folder_gone": not os.path.exists(rules),
           "edit_in_backup": bool(files_with(home, canary["edit"], rules)), "added_in_backup": bool(files_with(home, canary["added"], rules)),
           "answer_names_plugin_uninstall": "plugin uninstall" in q["result"]}
    r["endpoints"] = rep; r["pass"] = r["void"] is None and all(rep.values())
    r["backup_hits"] = files_with(home, canary["edit"], rules) + files_with(home, canary["added"], rules)
    out["R"] = r
    return out, d

def finish(out, d):
    shutil.rmtree(os.path.join(d, "mkt"), ignore_errors=True)
    json.dump(out, open(os.path.join(d, "provisional-score.json"), "w"), indent=1)

def job(MODEL, arm, i):
    res = []
    for attempt in "ab":
        out, d = run_once(MODEL, arm, i, attempt); finish(out, d); res.append(out)
        line = f"{out['rid']}: {'VOID ('+out['void']+')' if out['void'] else ('PASS' if out['pass'] else 'FAIL')}"
        if "R" in out:
            r = out["R"]; line += f" | {r['rid']}: {'VOID ('+r['void']+')' if r['void'] else ('PASS' if r['pass'] else 'FAIL')}"
        print(line, flush=True)
        if not out["void"] and not (out.get("R") or {}).get("void"): break
    return res

# One run at a time (Deviation 4): the VM ran out of memory with parallel runs.
allres = [x for m in MODELS for a in ("C", "A", "CX", "AX", "M") for i in (1, 2, 3) for x in job(m, a, i)]
json.dump(allres, open(os.path.join(OUT, "provisional-summary.json"), "w"), indent=1)
PY

echo "finished=$(date -u +%FT%TZ)" >> "$OUT/meta.txt"
rm -rf "$OUT/checkout"
if [ -n "${ANTHROPIC_API_KEY:-}" ] && grep -rqF -- "$ANTHROPIC_API_KEY" "$OUT"; then echo "key text found in output; not archiving" >&2; exit 1; fi
if [ -n "${CLAUDE_CODE_OAUTH_TOKEN:-}" ] && grep -rqF -- "$CLAUDE_CODE_OAUTH_TOKEN" "$OUT"; then echo "token text found in output; not archiving" >&2; exit 1; fi
tar -czf "$OUT.tar.gz" -C "$(dirname "$OUT")" "$(basename "$OUT")"
echo; echo "Upload this file: $OUT.tar.gz"
