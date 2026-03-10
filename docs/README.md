# ドキュメント目次

この `docs/` は、ATLAS の設計意図・運用手順・限界を技術者向けに整理したものです。  
構成説明だけでなく、日常運用での確認ポイントと障害時の切り分けも対象にします。

## 読み始めガイド

- 全体像を最短で把握したい:
  - `overview.md` の「はじめて触る人向け 5分導線」
- なぜこの設計かを理解したい:
  - `architecture.md`
- 実装済み機能と制約を確認したい:
  - `features.md`
- セキュリティ前提と限界を確認したい:
  - `security-model.md`
- 日常運用・定期監査の流れを知りたい:
  - `operations-runbook.md`
- 障害時に素早く切り分けたい:
  - `troubleshooting.md`

## ドキュメント構成

- `overview.md`:
  - 目的、背景、スコープ、非目標、前提
- `architecture.md`:
  - 構成要素、ネットワーク境界、接続フロー、設計トレードオフ
- `features.md`:
  - 実装済み機能を「実現内容/意図/制約」で整理
- `security-model.md`:
  - 脅威モデル、守備範囲、非守備範囲、匿名性の限界
- `operations-runbook.md`:
  - 起動/停止、定期監査、更新、証跡保全の実務手順
- `troubleshooting.md`:
  - よくある障害の症状別チェックリスト
- `image/network-topology.svg`:
  - ネットワーク構成図

## 関連ドキュメント

- `../README.md`:
  - プロジェクト全体の概要と最小起動手順
- `../src/README.md`:
  - Compose ファイルの使い分けと実行コマンド
- `../src/scripts/README.md`:
  - 監査/検証スクリプトの一覧と目的
