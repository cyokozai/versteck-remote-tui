#!/usr/bin/env bats
# 覗く・止め方の手順・シェルへ降りる・メニュー

# run --separate-stderr などフラグ付きの run を使う
bats_require_minimum_version 1.5.0

setup() {
  load test_helper
  common_setup
  load_libs
}

@test "覗く: 選んだセッションの画面を pager で見せ、再読み込みで取り直す" {
  gum_answers "claude-1" "Reload" "Back"
  run vrt_screen_peek
  [ "$status" -eq 0 ]
  [ "$(grep -c '\[peek\] \[claude-1\]' "$FAKE_LOG_DIR/backend.log")" -eq 2 ]
  [[ "$(pager_out)" == *"screen of claude-1"* ]]
  [[ "$(pager_out)" == *"read-only"* ]]
}

@test "覗く: tmux には触らない（バックエンドの peek だけを呼ぶ）" {
  gum_answers "muse-1" "Back"
  run vrt_screen_peek
  [[ "$(backend_log)" == *"[peek] [muse-1]"* ]]
  [[ "$(backend_log)" != *attach* ]]
}

@test "覗く: 画面の文字の制御列は落とす" {
  cat >"$BATS_TEST_TMPDIR/backend" <<EOF
#!/usr/bin/env bash
if [[ \$1 == peek ]]; then printf 'a\033]0;title\007b\033[31mred\n'; exit 0; fi
exec "$FIXTURES/fake-backend" "\$@"
EOF
  chmod +x "$BATS_TEST_TMPDIR/backend"
  export VERSTECK_TUI_BACKEND="$BATS_TEST_TMPDIR/backend"
  gum_answers "claude-1" "Back"
  run vrt_screen_peek
  [[ "$(pager_out)" != *$'\e'* ]]
  [[ "$(pager_out)" != *$'\a'* ]]
}

@test "覗く: セッションが消えていたら（3）その旨を出す" {
  cat >"$BATS_TEST_TMPDIR/backend" <<EOF
#!/usr/bin/env bash
[[ \$1 == peek ]] && exit 3
exec "$FIXTURES/fake-backend" "\$@"
EOF
  chmod +x "$BATS_TEST_TMPDIR/backend"
  export VERSTECK_TUI_BACKEND="$BATS_TEST_TMPDIR/backend"
  gum_answers "claude-1"
  run vrt_screen_peek
  [[ $output == *"Target not found"* ]]
}

@test "止め方の手順: バックエンドの Markdown を gum format に通して見せる" {
  gum_answers
  run vrt_screen_kill_switches
  [ "$status" -eq 0 ]
  [[ "$(backend_log)" == *"[kill-switches]"* ]]
  [[ "$(gum_log)" == *"gum [format]"* ]]
  [[ "$(pager_out)" == *"VM を止める"* ]]
}

@test "止め方の手順: 取得に失敗したら文言を出す" {
  export FAKE_BACKEND_FAIL=4
  run vrt_screen_kill_switches
  [[ $output == *"Could not get the information"* ]]
}

@test "シェルへ降りる: 記録の外であることを書き、目印を立て、更新を止めてから exec する" {
  vrt__exec_login_shell() { echo "SHELL-EXEC skip=$VERSTECK_REMOTE_TUI_SKIP keepalive=${VRT_KEEPALIVE_PID:-none}"; }
  VRT_KEEPALIVE_PID=""
  gum_answers "yes"
  run vrt_screen_shell
  [[ $output == *"outside the TUI record"* ]]
  [[ $output == *"SHELL-EXEC skip=1 keepalive=none"* ]]
}

@test "シェルへ降りる: 「いいえ」なら降りず、降りなかったと出す" {
  vrt__exec_login_shell() { echo "SHELL-EXEC"; }
  gum_answers "no"
  run vrt_screen_shell
  [ "$status" -eq 0 ]
  [[ $output != *SHELL-EXEC* ]]
  [[ $output == *"Did not drop to a shell."* ]]
}

@test "メニュー: 上部に認証の方式を出し、終了で 0" {
  vrt_is_tty() { return 0; }
  gum_answers "Quit"
  run vrt_main
  [ "$status" -eq 0 ]
  # 見出しは複数行（ロゴの下に版の行）なので、記録の行の位置には頼らない
  [[ "$(gum_log)" == *"| auth: no sudo"$'\n'"Backend: "* ]]
}

@test "メニュー: 6 つの画面を並べ、Ansible の再実行と PR の一覧は無い" {
  vrt_is_tty() { return 0; }
  gum_answers "Quit"
  run vrt_main
  local menu
  menu=$(gum_log)
  local item
  for item in "Status" "Peek session" "Stop session" "Audit log" "Kill switches" "Drop to shell"; do
    [[ $menu == *"[$item]"* ]] || { echo "無い: $item"; return 1; }
  done
  [[ $menu != *Ansible* ]]
  [[ $menu != *PR* ]]
}

@test "メニュー: 選んだ画面に入り、戻ってくる" {
  vrt_is_tty() { return 0; }
  gum_answers "Status" "Back" "Quit"
  run vrt_main
  [ "$status" -eq 0 ]
  [[ "$(pager_out)" == *"Host: example-vm"* ]]
}

@test "メニュー: gum が無ければ分かる文を出してシェルへ降りる" {
  vrt_is_tty() { return 0; }
  vrt__exec_login_shell() { echo "SHELL-EXEC"; }
  vrt_have_command() { [[ $1 != gum ]]; }
  run vrt_main
  [[ $output == *"gum not found"* ]]
  [[ $output == *SHELL-EXEC* ]]
}

@test "失敗の文言が - で始まっても出せる" {
  run vrt_ui_error "-x から始まる失敗"
  [ "$status" -eq 0 ]
  [[ $output == *"-x から始まる失敗"* ]]
  [[ $output != *"fake gum"* ]]
}

@test "メニュー: Ctrl-C（gum の中断）は 130 で終わる" {
  vrt_is_tty() { return 0; }
  gum_answers "<ctrl-c>"
  run vrt_main
  [ "$status" -eq 130 ]
}

@test "メニュー: Esc は「終了」と同じく 0 で終わる" {
  vrt_is_tty() { return 0; }
  gum_answers "<esc>"
  run vrt_main
  [ "$status" -eq 0 ]
}

@test "メニュー: 画面の中の Ctrl-C はメニューに戻るだけ" {
  vrt_is_tty() { return 0; }
  gum_answers "Status" "<ctrl-c>" "Quit"
  run vrt_main
  [ "$status" -eq 0 ]
}

@test "選択の Esc で gum が残す「nothing selected」の 1 行を、端末なら消す" {
  vrt_stderr_is_tty() { return 0; }
  gum_answers "<esc>"
  run --separate-stderr vrt_ui_choose --header h -- a b
  [ "$status" -eq 1 ]
  [ "$stderr" = "nothing selected"$'\n\e[1A\e[2K' ]
}

@test "選択の Esc でも、端末でなければ何も足さない。Ctrl-C でも消さない" {
  gum_answers "<esc>" "<ctrl-c>"
  run --separate-stderr vrt_ui_choose --header h -- a b
  [ "$status" -eq 1 ]
  [ "$stderr" = "nothing selected" ]
  vrt_stderr_is_tty() { return 0; }
  run --separate-stderr vrt_ui_choose --header h -- a b
  [ "$status" -eq 130 ]
  [[ $stderr != *$'\e'* ]]
}

@test "メニュー: jq だけが無ければ、jq が無いと出す（gum が無いとは言わない）" {
  vrt_is_tty() { return 0; }
  vrt__exec_login_shell() { echo "SHELL-EXEC"; }
  vrt_have_command() { [[ $1 != jq ]]; }
  run vrt_main
  [[ $output == *"jq not found"* ]]
  [[ $output != *"gum not found"* ]]
  [[ $output != *"gum and"* ]]
  [[ $output == *SHELL-EXEC* ]]
}

@test "メニュー: gum も jq も無ければ両方の名前を出す" {
  vrt_is_tty() { return 0; }
  vrt__exec_login_shell() { echo "SHELL-EXEC"; }
  vrt_have_command() { [[ $1 != jq && $1 != gum ]]; }
  run vrt_main
  [[ $output == *"gum and jq not found"* ]]
}

@test "覗く: 名前の形が合わないセッションの件数を出す" {
  echo '{"sessions":[{"name":"bad;rm"},{"name":"claude-1"}]}' >"$BATS_TEST_TMPDIR/bad.json"
  export FAKE_STATUS_JSON="$BATS_TEST_TMPDIR/bad.json"
  gum_answers "Back"
  run vrt_screen_peek
  [[ $output == *"1 session(s) have a malformed name and are not listed"* ]]
}

@test "覗く: status の JSON が壊れていれば取得の失敗と出す" {
  printf 'not json\n' >"$BATS_TEST_TMPDIR/broken.json"
  export FAKE_STATUS_JSON="$BATS_TEST_TMPDIR/broken.json"
  run vrt_screen_peek
  [[ $output == *"Could not get the session list"* ]]
  [[ $output != *"No agent sessions are running"* ]]
}

@test "表示幅の数え方: 全角は 2、半角は 1" {
  [ "$(display_width "abc")" -eq 3 ]
  [ "$(display_width "あa")" -eq 3 ]
  [ "$(display_width "（「・」）？")" -eq 12 ]
}

@test "シェルへ降りる: 注意書きの各行は 80 桁の端末の枠に収まる" {
  assert_box_fits_80 "$VRT_SHELL_NOTICE"
}

@test "枠（--border）に入れる文言はすべて幅の検査にかけている" {
  local checked=" VRT_STOP_NOTICE VRT_SHELL_NOTICE " v n=0 lines
  lines=$(grep -h -e '--border' "$REPO_ROOT"/lib/versteck-remote-tui/*.sh)
  [ -n "$lines" ]
  while IFS= read -r v; do
    n=$((n + 1))
    [[ $checked == *" $v "* ]] || { echo "幅を検査していない枠: $v"; return 1; }
  done < <(printf '%s
' "$lines" | grep -o '"\$[A-Z_]*"' | tr -d '"$')
  [ "$n" -eq "$(printf '%s
' "$lines" | wc -l)" ]
}

@test "覗く: Back という名前のセッションは一覧に出さず、弾いた件数に数える" {
  echo '{"sessions":[{"name":"Back"},{"name":"claude-1"}]}' >"$BATS_TEST_TMPDIR/reserved.json"
  export FAKE_STATUS_JSON="$BATS_TEST_TMPDIR/reserved.json"
  gum_answers "Back"
  run vrt_screen_peek
  [ "$status" -eq 0 ]
  [[ $output == *"1 session(s) have a malformed name and are not listed"* ]]
  grep '^gum \[choose\]' "$FAKE_LOG_DIR/gum.log" | grep -qF '[--] [claude-1] [Back]'
  [[ "$(backend_log)" != *"[peek]"* ]]
}

@test "覗く: 改行を含む名前は、別のセッションの選択肢に化けない" {
  echo '{"sessions":[{"name":"x\nclaude-1"},{"name":"muse-1"}]}' >"$BATS_TEST_TMPDIR/status.json"
  export FAKE_STATUS_JSON="$BATS_TEST_TMPDIR/status.json"
  gum_answers "Back"
  run vrt_screen_peek
  [ "$status" -eq 0 ]
  [[ $output == *"1 session(s) have a malformed name"* ]]
  [[ "$(gum_log)" == *"[muse-1] [Back]"* ]]
  [[ "$(gum_log)" != *"[claude-1]"* ]]
  [[ "$(gum_log)" != *"[x]"* ]]
}
