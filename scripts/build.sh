#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="${ROOT_DIR}/dist"
WORK_DIR="${WORK_DIR:-/tmp/edgeone-apps-build}"

echo "=== 0. Cleaning ${DIST_DIR} ==="
rm -rf "${DIST_DIR}"
mkdir -p "${DIST_DIR}/md" "${DIST_DIR}/drawio" "${DIST_DIR}/mbti" "${DIST_DIR}/prompt" "${DIST_DIR}/mind" "${DIST_DIR}/ps" "${WORK_DIR}"

clone_fresh() {
  local name="$1"
  local url="$2"
  local dir="${WORK_DIR}/${name}"
  rm -rf "${dir}"
  git clone --depth 1 "${url}" "${dir}"
}

# 1. Portal
echo "=== 1. Copying portal assets ==="
cp -r "${ROOT_DIR}/portal/." "${DIST_DIR}/"

# 2. mdeditor (/md/)
echo "=== 2. Building mdeditor (/md/) ==="
clone_fresh "mdeditor" "https://github.com/chenxuan520/mdeditor.git"
MDEDITOR_DIR="${WORK_DIR}/mdeditor"
MDEDITOR_SHA="$(git -C "${MDEDITOR_DIR}" rev-parse HEAD)"
(
  cd "${MDEDITOR_DIR}"
  npm ci --legacy-peer-deps || npm install --legacy-peer-deps
  ELECTRON=true npx vite build
)
cp -r "${MDEDITOR_DIR}/dist/." "${DIST_DIR}/md/"

# 3. drawio (/drawio/, pure static, zero build)
echo "=== 3. Syncing drawio (/drawio/) ==="
clone_fresh "drawio" "https://github.com/chenxuan520/drawio.git"
DRAWIO_DIR="${WORK_DIR}/drawio"
DRAWIO_SHA="$(git -C "${DRAWIO_DIR}" rev-parse HEAD)"
rsync -a --exclude='.git' --exclude='.github' --exclude='.gitignore' --exclude='README.md' "${DRAWIO_DIR}/" "${DIST_DIR}/drawio/"

# 4. mbti (/mbti/, Next.js static export with basePath='/mbti')
echo "=== 4. Building mbti (/mbti/) ==="
clone_fresh "mbti" "https://github.com/chenxuan520/mbti.git"
MBTI_DIR="${WORK_DIR}/mbti"
MBTI_SHA="$(git -C "${MBTI_DIR}" rev-parse HEAD)"
node -e '
  const fs = require("fs");
  const path = require("path");
  const dir = process.argv[1];
  const cfgPath = path.join(dir, "next.config.js");
  let cfg = fs.readFileSync(cfgPath, "utf8");
  if (!cfg.includes("basePath")) {
    cfg = cfg.replace(
      "trailingSlash: true,",
      "trailingSlash: true,\n  basePath: \"/mbti\",\n  assetPrefix: \"/mbti/\","
    );
    fs.writeFileSync(cfgPath, cfg);
  }
  function walk(d) {
    if (!fs.existsSync(d)) return;
    for (const ent of fs.readdirSync(d, { withFileTypes: true })) {
      const full = path.join(d, ent.name);
      if (ent.isDirectory()) walk(full);
      else if (/\.(tsx|ts|jsx|js)$/.test(ent.name)) {
        let txt = fs.readFileSync(full, "utf8");
        const next = txt
          .replaceAll("\"/images/", "\"/mbti/images/")
          .replaceAll("\x27/images/", "\x27/mbti/images/")
          .replaceAll("`/images/", "`/mbti/images/")
          .replaceAll("\"/favicon.ico\"", "\"/mbti/favicon.ico\"");
        if (next !== txt) fs.writeFileSync(full, next);
      }
    }
  }
  walk(path.join(dir, "pages"));
  walk(path.join(dir, "components"));
' "${MBTI_DIR}"
(
  cd "${MBTI_DIR}"
  npm ci --legacy-peer-deps || npm install --legacy-peer-deps
  NODE_OPTIONS="${NODE_OPTIONS:-} --openssl-legacy-provider" npm run static || npm run static
)
cp -r "${MBTI_DIR}/out/." "${DIST_DIR}/mbti/"

# 5. llm_prompt (/prompt/)
echo "=== 5. Building llm_prompt (/prompt/) ==="
clone_fresh "llm_prompt" "https://github.com/chenxuan520/llm_prompt.git"
PROMPT_DIR="${WORK_DIR}/llm_prompt"
PROMPT_SHA="$(git -C "${PROMPT_DIR}" rev-parse HEAD)"
(
  cd "${PROMPT_DIR}"
  python3 ./generate_prompt_site.py
)
cp -r "${PROMPT_DIR}/static/." "${DIST_DIR}/prompt/"

# 6. kitmind (/mind/, from gitee chenxuan520/kitmind, pure static)
echo "=== 6. Syncing kitmind (/mind/) ==="
clone_fresh "kitmind" "https://gitee.com/chenxuan520/kitmind.git"
KITMIND_DIR="${WORK_DIR}/kitmind"
KITMIND_SHA="$(git -C "${KITMIND_DIR}" rev-parse HEAD)"
rsync -a --exclude='.git' --exclude='.gitignore' --exclude='AGENTS.md' "${KITMIND_DIR}/" "${DIST_DIR}/mind/"

# 7. miniPaint (/ps/, v4.14.2 prebuilt static runtime)
echo "=== 7. Syncing miniPaint v4.14.2 (/ps/) ==="
MINIPAINT_DIR="${WORK_DIR}/miniPaint"
rm -rf "${MINIPAINT_DIR}"
git clone --depth 1 --branch v4.14.2 "https://github.com/viliusle/miniPaint.git" "${MINIPAINT_DIR}"
MINIPAINT_SHA="$(git -C "${MINIPAINT_DIR}" rev-parse HEAD)"
cp "${MINIPAINT_DIR}/index.html" "${MINIPAINT_DIR}/MIT-LICENSE.txt" "${DIST_DIR}/ps/"
cp -r "${MINIPAINT_DIR}/dist" "${MINIPAINT_DIR}/images" "${DIST_DIR}/ps/"

# 8. Write build-meta.json
echo "=== 8. Writing dist/build-meta.json ==="
PORTAL_SHA="$(git -C "${ROOT_DIR}" rev-parse HEAD 2>/dev/null || echo 'local')"
BUILT_AT="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
cat > "${DIST_DIR}/build-meta.json" <<JSON
{
  "builtAt": "${BUILT_AT}",
  "portal": "${PORTAL_SHA}",
  "repos": {
    "mdeditor": "${MDEDITOR_SHA}",
    "drawio": "${DRAWIO_SHA}",
    "mbti": "${MBTI_SHA}",
    "llm_prompt": "${PROMPT_SHA}",
    "kitmind": "${KITMIND_SHA}",
    "minipaint": "${MINIPAINT_SHA}"
  }
}
JSON

# 9. Verify EdgeOne constraints
echo "=== 9. Verifying output constraints ==="
OVERSIZED="$(find "${DIST_DIR}" -type f -size +25M)"
if [ -n "${OVERSIZED}" ]; then
  echo "Error: found files exceeding EdgeOne 25MB limit:" >&2
  echo "${OVERSIZED}" >&2
  exit 1
fi
FILE_COUNT="$(find "${DIST_DIR}" -type f | wc -l | tr -d ' ')"
if [ "${FILE_COUNT}" -gt 20000 ]; then
  echo "Error: file count (${FILE_COUNT}) exceeds 20,000 limit." >&2
  exit 1
fi
echo "Total files: ${FILE_COUNT}"
du -sh "${DIST_DIR}/md" "${DIST_DIR}/drawio" "${DIST_DIR}/mbti" "${DIST_DIR}/prompt" "${DIST_DIR}/mind" "${DIST_DIR}/ps" "${DIST_DIR}"
cat "${DIST_DIR}/build-meta.json"

if command -v edgeone >/dev/null 2>&1; then
  echo "=== 10. Validating edgeone.json ==="
  (cd "${ROOT_DIR}" && edgeone validate)
fi

echo "Build complete: ${DIST_DIR}"
