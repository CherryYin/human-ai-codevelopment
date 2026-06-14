#!/usr/bin/env bash
# 一键装齐 Spec Kit + Obsidian 发散区 + 个人 PM 层插件。
#
# 做这两件事:
#   1. 装 specify CLI(走 uv),让我们能用 /speckit.* 斜杠命令;
#   2. 把 docs/ 配成 Obsidian vault,并预装 5 个社区插件:
#      Excalidraw / Templater / Dataview / Tasks / obsidian-mind-map。
#      Bases 是 Obsidian 1.9+ 核心插件,装好即可用,所以本脚本不单独装。
#      **Obsidian 1.9+ 必需** —— 低于此版本 Bases 不可用,个人 PM 层的 dashboard
#      视图无法渲染。详见 `pm/README.md` 与 `docs/frontmatter-conventions.md`。
#
# 用法:
#   bash scripts/install.sh                    # 装两件事,默认 vault = 仓库根
#   bash scripts/install.sh --vault ./docs     # vault 改到 docs/(只看到文档)
#   bash scripts/install.sh --skip-obsidian    # 只装 specify CLI
#   bash scripts/install.sh --skip-speckit     # 只装 Obsidian 插件
#   bash scripts/install.sh --upgrade          # 强升 specify CLI
#   bash scripts/install.sh --no-gitignore     # 别动 .gitignore
#   bash scripts/install.sh --dry-run          # 只打印计划,不真改
# 环境变量:
#   VAULT_PATH        覆盖默认 vault 路径(优先级低于 --vault)
#   SPEC_KIT_VERSION  默认 v0.10.2,改这个可装别的 tag
#   GH_MIRROR         如已设 git insteadOf 镜像,无需再动;否则脚本检测不通就报错让你手动配
#
# 依赖:bash ≥ 3.2 / curl / unzip / python3 / git / uv(仅 spec-kit 步骤要)
# 不做的事:
#   - 不自动跑 specify init(那是 per-project 初始化,不是 install 任务)
#   - 不静默改 git config 加 mirror(网络失败时打印明确报错 + 手动命令)
#   - 不删 obsidian-mind-map 等脚本不认识的插件
#   - 不预写 app.json / appearance.json(覆盖会丢用户偏好)

set -euo pipefail

# === constants ============================================================
SPEC_KIT_VERSION="${SPEC_KIT_VERSION:-v0.10.2}"
SPEC_KIT_REPO="github/spec-kit"
REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
VAULT="${VAULT_PATH:-$REPO_ROOT}"

# 插件表:owner/repo|id|branch。id 必须等于 manifest.json 里的 id 字段,
# 不是目录名(例:Dataview 是 "dataview" 不是 "obsidian-dataview")。
PLUGINS=(
  "zsviczian/obsidian-excalidraw-plugin|obsidian-excalidraw-plugin|master"
  "SilentVoid13/Templater|templater-obsidian|master"
  "blacksmithgu/obsidian-dataview|dataview|master"
  "obsidian-tasks-group/obsidian-tasks|obsidian-tasks|master"
  "lynchjames/obsidian-mind-map|obsidian-mind-map|master"
)

# === flags ================================================================
SKIP_SPECKIT=0
SKIP_OBSIDIAN=0
UPGRADE=0
NO_GITIGNORE=0
DRY_RUN=0

# === output ===============================================================
log() { printf '== %s\n' "$*" >&2; }
die() { printf '[err] %s\n' "$*" >&2; exit 1; }

# === helpers ==============================================================
ensure_cmd() {
  local cmd="$1" hint="${2:-}"
  command -v "$cmd" >/dev/null 2>&1 \
    || die "缺命令: $cmd。${hint:+请先 $hint}"
}

usage() {
  sed -n '2,/^set -euo/p' "$0" | sed 's/^# \{0,1\}//' | grep -v '^set -euo'
  exit 0
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --skip-speckit)   SKIP_SPECKIT=1; shift ;;
      --skip-obsidian)  SKIP_OBSIDIAN=1; shift ;;
      --upgrade)        UPGRADE=1; shift ;;
      --no-gitignore)   NO_GITIGNORE=1; shift ;;
      --dry-run)        DRY_RUN=1; shift ;;
      --vault)          [[ $# -ge 2 ]] || die "--vault 需要参数"; VAULT="$2"; shift 2 ;;
      -h|--help)        usage ;;
      *)                die "未知选项: $1(用 --help 看用法)" ;;
    esac
  done
}

# === step 1: network ======================================================
# 不静默改 git config。失败就报错 + 手动命令,用户自己选。
check_network() {
  log "检查 github.com 连通性"
  if git ls-remote --tags --exit-code "https://github.com/$SPEC_KIT_REPO.git" >/dev/null 2>&1; then
    log "github.com 直连 OK"
    return 0
  fi
  cat >&2 <<EOF

[!] github.com 不通。这通常是国内网络环境。

  解决方案(任选其一):
    1) 配 git mirror(影响所有 git 命令,推荐):
       git config --global url."https://gh-proxy.com/https://github.com/".insteadOf "https://github.com/"
       然后重跑:  bash $0

    2) 走 HTTP 代理(替换 7890 为你的代理端口):
       git config --global http.proxy  http://127.0.0.1:7890
       git config --global https.proxy http://127.0.0.1:7890

    3) 镜像挂了换备用:
       git config --global url."https://ghfast.top/https://github.com/".insteadOf "https://github.com/"

EOF
  exit 2
}

# === step 2: spec-kit =====================================================
ensure_spec_kit() {
  ensure_cmd uv "跑: curl -LsSf https://astral.sh/uv/install.sh | sh"

  # uv 把工具装到 ~/.local/bin,新 shell 不在 PATH。临时加一下。
  export PATH="$HOME/.local/bin:$PATH"

  # 已装?
  if uv tool list 2>/dev/null | grep -q '^specify-cli '; then
    if [[ "$UPGRADE" -eq 1 ]]; then
      log "升级 specify-cli ..."
      [[ "$DRY_RUN" -eq 1 ]] && { log "(dry-run) 跳过"; return 0; }
      uv tool install --reinstall specify-cli \
        --from "git+https://github.com/$SPEC_KIT_REPO.git@$SPEC_KIT_VERSION"
    else
      log "specify-cli 已装,跳过(用 --upgrade 强升)"
    fi
  else
    log "安装 specify-cli @ $SPEC_KIT_VERSION ..."
    [[ "$DRY_RUN" -eq 1 ]] && { log "(dry-run) 跳过"; return 0; }
    uv tool install specify-cli \
      --from "git+https://github.com/$SPEC_KIT_REPO.git@$SPEC_KIT_VERSION"
  fi

  # verify
  if command -v specify >/dev/null 2>&1; then
    log "specify CLI 可用: $(specify --version 2>&1 | head -n1 || echo unknown)"
  else
    log "[warn] specify 不在 PATH。运行: export PATH=\"\$HOME/.local/bin:\$PATH\""
  fi
}

# === step 3: vault dir ====================================================
ensure_vault_dir() {
  log "vault 路径: $VAULT"
  [[ "$DRY_RUN" -eq 1 ]] && { log "(dry-run) 跳过 mkdir"; return 0; }
  mkdir -p "$VAULT/.obsidian/plugins"

  # community-plugins.json 不存在/空时初始化为 []
  local cp="$VAULT/.obsidian/community-plugins.json"
  if [[ ! -s "$cp" ]]; then
    echo '[]' > "$cp"
    log "初始化 $cp"
  fi
}

# === step 4: install one plugin ===========================================
# 用 codeload.github.com 下载 zip(带宽友好,无需 GitHub API 鉴权)。
# 解压出 main.js / manifest.json / styles.css 三件套;缺啥不补啥。
install_plugin() {
  local entry="$1"
  IFS='|' read -r repo id branch <<<"$entry"
  local dest="$VAULT/.obsidian/plugins/$id"

  if [[ -f "$dest/main.js" && -f "$dest/manifest.json" ]]; then
    log "[$id] 已装,跳过(用 rm -rf $dest 后重跑可强升)"
    add_community_plugin "$id" "$VAULT/.obsidian/community-plugins.json"
    return 0
  fi

  log "[$id] 下载 $repo@$branch ..."
  [[ "$DRY_RUN" -eq 1 ]] && { log "(dry-run) 跳过"; return 0; }

  local tmp; tmp="$(mktemp -d)"
  # shellcheck disable=SC2064  # 我们就是要 trap 在 expand 之后的目录上
  trap "rm -rf '$tmp'" RETURN

  local archive="$tmp/${id}.zip"
  local url="https://codeload.github.com/${repo}/zip/refs/heads/${branch}"
  if ! curl -fsSL --retry 3 -o "$archive" "$url"; then
    die "[$id] 下载失败: $url"
  fi

  unzip -q -o "$archive" -d "$tmp/unpack"
  local src
  src="$(find "$tmp/unpack" -mindepth 1 -maxdepth 1 -type d | head -n1)"
  [[ -n "$src" ]] || die "[$id] 解压结构异常"

  mkdir -p "$dest"
  local copied=0
  for f in main.js manifest.json styles.css; do
    if [[ -f "$src/$f" ]]; then
      cp "$src/$f" "$dest/$f"
      copied=$((copied + 1))
    fi
  done
  [[ $copied -ge 2 ]] || die "[$id] 关键文件缺失(只复制了 $copied 个)"
  log "[$id] 安装完成(写入 $copied 个文件)"

  add_community_plugin "$id" "$VAULT/.obsidian/community-plugins.json"
}

# === step 5: add to community-plugins.json (idempotent, append-only) ======
# 用 python3 不用 jq —— python3 已经是 README prereq,减少依赖。
add_community_plugin() {
  local id="$1" file="$2"
  [[ "$DRY_RUN" -eq 1 ]] && { log "(dry-run) 跳过 append $id"; return 0; }

  ensure_cmd python3 "用 brew install python3 或装 uv 后跑 uv python install 3.12"
  python3 - "$id" "$file" <<'PY'
import json, sys
pid, path = sys.argv[1], sys.argv[2]
try:
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    if not isinstance(data, list):
        data = []
except (FileNotFoundError, json.JSONDecodeError):
    data = []
if pid not in data:
    data.append(pid)
with open(path, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False, indent=2)
    f.write("\n")
PY
}

# === step 6: per-plugin defaults ==========================================
# 仅 Excalidraw 需要预置保存目录;其他插件首次启动自写默认 data.json。
configure_plugin_defaults() {
  local excal="$VAULT/.obsidian/plugins/obsidian-excalidraw-plugin/data.json"
  if [[ ! -s "$excal" ]]; then
    [[ "$DRY_RUN" -eq 1 ]] && { log "(dry-run) 跳过 excalidraw data.json"; return 0; }
    mkdir -p "$(dirname "$excal")"
    cat > "$excal" <<'JSON'
{
  "folder": "sketches"
}
JSON
    log "[excalidraw] 默认 sketches/ 目录已写入"
  fi
}

# === step 7: .gitignore ====================================================
update_gitignore() {
  [[ "$NO_GITIGNORE" -eq 1 ]] && { log "跳过 .gitignore(--no-gitignore)"; return 0; }
  local gi="$REPO_ROOT/.gitignore"
  [[ -f "$gi" ]] || { log "[warn] 没找到 $gi,跳过"; return 0; }

  if grep -qxF '.obsidian/' "$gi"; then
    log ".gitignore 已有 .obsidian/ 规则,跳过"
    return 0
  fi

  [[ "$DRY_RUN" -eq 1 ]] && { log "(dry-run) 跳过 .gitignore 追加"; return 0; }

  printf '\n# Obsidian vault 内部状态(per-user,不入库)\n.obsidian/\n' >> "$gi"
  log ".gitignore 已加 .obsidian/ 规则"
}

# === step 8: verify =======================================================
verify() {
  log "==> 验证"
  local ok=0 fail=0

  # 1. specify
  if PATH="$HOME/.local/bin:$PATH" command -v specify >/dev/null 2>&1; then
    log "  [OK]   specify CLI: $(specify --version 2>&1 | head -n1)"
    ok=$((ok+1))
  else
    log "  [FAIL] specify 不在 PATH(~/.local/bin 未导出?)"
    fail=$((fail+1))
  fi

  # 2. 五个插件 manifest
  local ids=(obsidian-excalidraw-plugin templater-obsidian dataview obsidian-tasks obsidian-mind-map)
  local id
  for id in "${ids[@]+"${ids[@]}"}"; do
    if [[ -f "$VAULT/.obsidian/plugins/$id/manifest.json" ]]; then
      log "  [OK]   $id"
      ok=$((ok+1))
    else
      log "  [FAIL] $id manifest.json 缺失"
      fail=$((fail+1))
    fi
  done

  # 3. community-plugins.json
  if command -v python3 >/dev/null 2>&1 \
     && python3 -c "
import json,sys
p='$VAULT/.obsidian/community-plugins.json'
d=json.load(open(p))
need={'obsidian-excalidraw-plugin','templater-obsidian','dataview','obsidian-tasks','obsidian-mind-map'}
sys.exit(0 if need.issubset(set(d)) else 1)
" 2>/dev/null; then
    log "  [OK]   community-plugins.json 含五个新 id"
    ok=$((ok+1))
  else
    log "  [FAIL] community-plugins.json 缺 id"
    fail=$((fail+1))
  fi

  # 4. .gitignore
  if grep -qxF '.obsidian/' "$REPO_ROOT/.gitignore" 2>/dev/null; then
    log "  [OK]   .gitignore 已含 .obsidian/"
    ok=$((ok+1))
  else
    log "  [WARN] .gitignore 缺 .obsidian/(--no-gitignore 或文件未生成)"
    fail=$((fail+1))
  fi

  log "==> 验证结果: $ok OK / $fail FAIL"
  [[ $fail -eq 0 ]]
}

# === main =================================================================
main() {
  parse_args "$@"

  if [[ "$SKIP_SPECKIT" -eq 0 ]]; then
    check_network
    ensure_spec_kit
  else
    log "跳过 spec-kit(--skip-speckit)"
  fi

  if [[ "$SKIP_OBSIDIAN" -eq 0 ]]; then
    ensure_vault_dir
    local entry
    for entry in "${PLUGINS[@]+"${PLUGINS[@]}"}"; do
      install_plugin "$entry"
    done
    configure_plugin_defaults
  else
    log "跳过 Obsidian(--skip-obsidian)"
  fi

  update_gitignore

  log "==> 步骤完成"
  verify
}

main "$@"