# Versteck のロゴ

## ファイル

`<地>` は背景の違いです。`clear` は透明、`light` は明るい地、`dark` は暗い地、`mono` は明るい地に 1 色で描いたものです。

| ファイル | 中身 | 用途 |
|---|---|---|
| `versteck-word-<地>.svg`（clear・light・dark・mono） | 印と `ersteck` の文字 | README や文書の見出し |
| `versteck-word-clear-ondark.svg` | 透明の地に明るい線。`clear` の色だけを置き換えたもの | 暗いテーマの README |
| `versteck-word-<幅>-<地>.png`（1200・600、clear・light・dark） | 上の PNG 版 | SVG を使えない場所 |
| `versteck-mark-<地>.svg`（clear・light・dark・mono） | 印だけ | アイコン |
| `versteck-mark-<大きさ>-<地>.png`（512・128・32、clear・light・dark） | 印だけの PNG 版。32 は線を太くしています | 512 と 128 はアイコン、32 はファビコン |
| `versteck.txt` | ASCII 版（大きめ・小さめ・印） | 端末や平文 |

`clear` の SVG と PNG は線が濃いので、暗い地には向きません。

## 由来

- 奥から光の当たる低いテントで、秘密基地を表します
- 地面に落ちる上下反転した影が `v` になります
- 入口から漏れる光が影を割ります
- `ersteck` は地面に書いた細い線です

もとになったのは ASCII 版です。図は ASCII 版から逆算して、1 マスを横 1・縦 2 として描きました。

## 差し色

| 地 | 色 |
|---|---|
| 明るい地 | `#2E6B5E` |
| 暗い地 | `#7FC2AC` |
