#!/usr/bin/env bats
# ロゴ: メインメニューの見出しと、端末で呼んだ version だけに出す

setup() {
  load test_helper
  common_setup
  load_libs
  LINE='versteck-remote-tui 0.0.0-dev (interface 1)'
  SOURCE_TXT="$REPO_ROOT/docs/assets/logo/versteck.txt"
}

# メニューを開いてすぐ Quit し、gum に渡した引数の記録を見る
open_menu() {
  gum_answers "Quit"
  run vrt_tui
  [ "$status" -eq 0 ]
}

header_starts_with() {
  [[ "$(gum_log)" == *"[--header=$1"$'\n'"versteck-remote-tui 0.0.0-dev | auth: no sudo"$'\n'"Backend: "* ]]
}

# versteck.txt の [<版> ...] の見出しの次の行から、次の見出しの前まで
section() {
  awk -v head="[$1 " 'index($0, "[") == 1 && / x [0-9]+\]$/ { p = index($0, head) == 1; next } p' "$SOURCE_TXT"
}

@test "ロゴは 7 ビットの ASCII で、large は 8 行・最長 44 桁、small は 4 行・最長 11 桁、行末の空白は無い" {
  local name rows cols out
  for name in large:8:44 small:4:11; do
    IFS=: read -r name rows cols <<<"$name"
    out=$("vrt_logo_$name")
    [ "$(wc -l <<<"$out")" -eq "$rows" ]
    [ "$(awk '{ if (length > m) m = length } END { print m }' <<<"$out")" -eq "$cols" ]
    [ -z "$(LC_ALL=C tr -d ' -~\n' <<<"$out")" ]
    ! grep -q ' $' <<<"$out"
  done
}

@test "幅 80 ではメニューの見出しの頭に large のロゴが入る" {
  local large
  large=$(vrt_logo_large)
  COLUMNS=80 open_menu
  header_starts_with "$large"
}

@test "幅 40 ではメニューの見出しの頭に small のロゴが入る" {
  local small
  small=$(vrt_logo_small)
  COLUMNS=40 open_menu
  header_starts_with "$small"
}

@test "幅 44 から large、43 は small" {
  [[ "$(vrt_logo_large)" == *'\####/'* ]]
  [[ "$(vrt_logo_small)" == *'ersteck'* ]]
  [ "$(COLUMNS=44 vrt_logo)" = "$(vrt_logo_large)" ]
  [ "$(COLUMNS=43 vrt_logo)" = "$(vrt_logo_small)" ]
}

@test "COLUMNS が無ければ tput cols の幅を使い、どちらも取れなければ 80 とみなす" {
  unset COLUMNS
  tput() { echo 40; }
  [ "$(vrt_terminal_width)" = 40 ]
  tput() { return 1; }
  [ "$(vrt_terminal_width)" = 80 ]
  COLUMNS=0
  [ "$(vrt_terminal_width)" = 80 ]
}

@test "端末でない標準出力の version は 1 行だけ" {
  run "$BIN" version
  [ "$status" -eq 0 ]
  [ "$output" = "$LINE" ]
}

@test "SSH_ORIGINAL_COMMAND=version は、端末でも 1 行だけ" {
  vrt_stdout_is_tty() { return 0; }
  SSH_ORIGINAL_COMMAND=version COLUMNS=80 run vrt_main
  [ "$status" -eq 0 ]
  [ "$output" = "$LINE" ]
}

@test "端末の version はロゴの下に同じ 1 行を出す（幅で large と small を選ぶ）" {
  vrt_stdout_is_tty() { return 0; }
  COLUMNS=80 run vrt_main version
  [ "$status" -eq 0 ]
  [ "$output" = "$(vrt_logo_large)"$'\n'"$LINE" ]
  COLUMNS=40 run vrt_main version
  [ "$output" = "$(vrt_logo_small)"$'\n'"$LINE" ]
}

@test "本物の擬似端末で呼んだ version にロゴが出る" {
  command -v script >/dev/null || skip "script が無い"
  run env COLUMNS=80 script -qec "$BIN version" /dev/null
  [ "$status" -eq 0 ]
  [ "${output//$'\r'/}" = "$(vrt_logo_large)"$'\n'"$LINE" ]
}

@test "端末でも status・help・audit にはロゴを出さない" {
  vrt_stdout_is_tty() { return 0; }
  local sub
  for sub in status help audit; do
    COLUMNS=80 run vrt_main "$sub"
    [ "$status" -eq 0 ]
    [[ $output != *'\##\/##/'* && $output != *'ersteck'$'\n'* ]]
  done
}

@test "本体のロゴは docs/assets/logo/versteck.txt の large・small と 1 文字も違わない" {
  [[ -f $SOURCE_TXT ]] || skip "docs/assets/logo/versteck.txt が無い"
  diff <(section large) <(vrt_logo_large)
  diff <(section small) <(vrt_logo_small)
}
