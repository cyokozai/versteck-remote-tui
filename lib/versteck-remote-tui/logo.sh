# shellcheck shell=bash
# ASCII のロゴ。正本は docs/assets/logo/versteck.txt で、ずれは tests/logo.bats が見る。
# バックスラッシュを含むので、引用符付きの heredoc のまま出す（printf の書式に流さない）。

VRT_LOGO_LARGE_WIDTH=44

vrt_logo_large() {
  cat <<'EOF'
   /\
  /  \
 /    \
/__/\__\__________________|_____________|___
\##\/##/  .--. .--. .--. -+-  .--. .--. |  /
 \####/   |--' |    `--.  |   |--' |    | /
  \##/    |    |       |  |   |    |    | \
   \/     `--' '    `--'  `-- `--' `--' |  \
EOF
}

vrt_logo_small() {
  cat <<'EOF'
 /\
/__\_______
\\//ersteck
 \/
EOF
}

# 端末の幅。COLUMNS、無ければ tput cols、どちらも取れなければ 80
vrt_terminal_width() {
  local w=${COLUMNS:-}
  [[ $w =~ ^[1-9][0-9]*$ ]] || w=$(tput cols 2>/dev/null)
  [[ $w =~ ^[1-9][0-9]*$ ]] || w=80
  printf '%s\n' "$w"
}

# 端末の幅に合うロゴを出す
vrt_logo() {
  if (($(vrt_terminal_width) >= VRT_LOGO_LARGE_WIDTH)); then
    vrt_logo_large
  else
    vrt_logo_small
  fi
}
