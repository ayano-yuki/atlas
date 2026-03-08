# Overview

## 目的

このプロジェクトは、Docker 上で Tor Hidden Service を構成し、技術者向けに次を説明することを目的とします。

- Onion Service の通信モデル
- 匿名性向上と摘発リスクの関係
- 防御実装の範囲と限界

## スコープ

- Web は最小ページ（`ATLAS` 表示）を配信
- 技術説明はすべて `docs/` に集約
- 違法行為の実行・隠蔽を支援する内容は扱わない

## 読み方

- まず `architecture.md` で構成を把握
- 次に `features.md` で何が実装されているかを確認
- 最後に `verification.md` で動作確認を実施
