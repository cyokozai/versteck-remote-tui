#!/usr/bin/env bats
# セッション名の検査（docs/interface.md の文字種）

setup() {
  load test_helper
  common_setup
  load_libs
}

@test "通る名前" {
  local n
  for n in a claude-1 muse_2 agent.3 A9 "$(printf 'a%.0s' {1..64})"; do
    vrt_valid_session_name "$n" || { echo "通らなかった: $n"; return 1; }
  done
}

@test "通らない名前" {
  local n
  for n in "" "-x" "--all" "." ".." "../etc" "a b" "a;b" 'a$(id)' 'a`id`' "a/b" "あ" \
    $'a\nb' "$(printf 'a%.0s' {1..65})"; do
    if vrt_valid_session_name "$n"; then echo "通ってしまった: $n"; return 1; fi
  done
}

@test "選択肢の固定の項目と同じ名前は通らない（完全一致のときだけ）" {
  if vrt_valid_session_name "Back"; then echo "通ってしまった: Back"; return 1; fi
  local n
  for n in back BACK Backup Back-1 Stop; do
    vrt_valid_session_name "$n" || { echo "通らなかった: $n"; return 1; }
  done
}

# 名前は 1 行ずつ読むので、制御文字を含む名前を jq の側で落とさないと、分かれたり別の名前に化けたりする
@test "一覧の読み込み: 改行を含む名前は分けずに弾き、件数に数える" {
  vrt_load_sessions '{"sessions":[{"name":"x\nclaude-1"},{"name":"muse-1"}]}'
  [ "${VRT_SESSION_NAMES[*]}" = "muse-1" ]
  [ "$VRT_SESSION_TOTAL" -eq 2 ]
  [ "$VRT_SESSION_REJECTED" -eq 1 ]
}

@test "一覧の読み込み: 制御文字（NUL・CR・末尾の改行・タブ・ESC・DEL）を含む名前は弾く" {
  local esc
  for esc in '\u0000' '\r' '\n' '\t' '\u001b' '\u007f'; do
    for name in "claude${esc}-1" "claude-1${esc}"; do
      vrt_load_sessions "{\"sessions\":[{\"name\":\"$name\"},{\"name\":\"muse-1\"}]}"
      [[ ${VRT_SESSION_NAMES[*]} == "muse-1" && $VRT_SESSION_REJECTED -eq 1 ]] ||
        { echo "$name: names=${VRT_SESSION_NAMES[*]} rejected=$VRT_SESSION_REJECTED"; return 1; }
    done
  done
}
