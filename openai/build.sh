#!/usr/bin/env bash
# Builds the ChatGPT (OpenAI Plugins) ZIP from this repo.
#   DEMO_RECORDING_URL=https://... ./openai/build.sh
# Output: openai/dist/overdeduct-openai-<version>.zip
# The Claude plugin (.claude-plugin/, .mcp.json) is untouched; this ZIP uses
# OpenAI's Agent Plugins layout: plugin.json + mcp.json at the root, skills/,
# assets/. Skill text says "the assistant" instead of "Claude" for ChatGPT.
set -euo pipefail
cd "$(dirname "$0")/.."

demo="${DEMO_RECORDING_URL:-}"
if [[ -z "$demo" ]]; then
  echo "Set DEMO_RECORDING_URL (reviewer-accessible HTTPS video URL). OpenAI requires it for MCP review." >&2
  exit 1
fi
[[ "$demo" == https://* ]] || { echo "DEMO_RECORDING_URL must be https://" >&2; exit 1; }

version=$(python3 -c 'import json;print(json.load(open("openai/plugin.json"))["version"])')
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

python3 - "$demo" "$stage/plugin.json" <<'PY'
import json, sys
demo, out = sys.argv[1], sys.argv[2]
p = json.load(open("openai/plugin.json"))
p["extensions"]["com.openai"]["review"]["demo_recording_url"] = demo
json.dump(p, open(out, "w"), indent=2, ensure_ascii=False)
PY
cp openai/mcp.json "$stage/mcp.json"
cp LICENSE "$stage/LICENSE"
mkdir -p "$stage/assets"
cp .claude-plugin/icon.png "$stage/assets/icon.png"
cp .claude-plugin/icon.png "$stage/assets/logo.png"
cp -R skills "$stage/skills"
# OpenAI 6.2(a): a plugin must not instruct the model to use another connector.
# find-evidence-in-email drives the person's Gmail/Outlook connector, so it stays
# out of the ChatGPT package (the Claude plugin keeps it), and the weekly review
# stops pointing at it.
rm -rf "$stage/skills/find-evidence-in-email"
sed -i '' -e 's/ If documents to find are the biggest group, offer to look for them in the person.s email (the find-evidence-in-email skill)\.//' "$stage/skills/weekly-deductions-review/SKILL.md"
if grep -rn -i -E "find-evidence-in-email|gmailSearch|outlookSearch|email connector" "$stage/skills"; then echo "ChatGPT skills still reference another connector" >&2; exit 1; fi
# App-neutral wording in skills.
find "$stage/skills" -name SKILL.md -exec sed -i '' -e 's/wants Claude to/wants the assistant to/g' -e 's/[[:<:]]Claude[[:>:]]/the assistant/g' {} +
if grep -rn "Claude" "$stage/skills"; then echo "Skill text still says Claude" >&2; exit 1; fi

# Sanity checks against OpenAI's limits.
python3 - "$stage" <<'PY'
import json, os, sys
s = sys.argv[1]
p = json.load(open(f"{s}/plugin.json")); o = p["extensions"]["com.openai"]; i = o["interface"]
assert len(i["displayName"]) <= 30 and len(i["shortDescription"]) <= 30, "name/subtitle > 30"
assert len(i["longDescription"]) <= 4000 and len(p["description"]) <= 1024
assert len(i["developerName"]) <= 80
assert len(i["defaultPrompt"]) <= 3 and all(len(x) <= 128 for x in i["defaultPrompt"])
assert len(i["capabilities"]) <= 20 and all(len(x) <= 120 for x in i["capabilities"])
t = o["review"]["test_cases"]
assert len(t["positive"]) == 5 and len(t["negative"]) == 3, "need exactly 5 positive / 3 negative"
for c in t["positive"]:
    assert all(c.get(k) for k in ("description", "prompt", "tools_triggered", "expected_behavior"))
for k in ("logo", "composerIcon"):
    assert os.path.isfile(os.path.join(s, i[k][2:])), f"missing {i[k]}"
assert os.path.isfile(os.path.join(s, o["onboardingSkill"][2:]))
lower = json.dumps(i).lower()
for bad in ("free plan", "pricing", "trial", "$49", "$99", "subscribe", "discount"):
    assert bad not in lower, f"listing mentions '{bad}' (OpenAI forbids pricing/promos)"
print("checks ok")
PY

mkdir -p openai/dist
out="openai/dist/overdeduct-openai-$version.zip"
rm -f "$out"
(cd "$stage" && find . -name .DS_Store -delete && zip -qrX "$OLDPWD/$out" .)
echo "Built $out"
unzip -l "$out"
