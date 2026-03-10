# Overview

## 目的

このプロジェクトは、Docker 上で Tor Hidden Service を構成し、技術者向けに次を説明することを目的とします。

- Onion Service の通信モデル
- 匿名性向上と法執行リスクの関係
- 防御実装の範囲と限界
- 運用監査を含む現実的なリスク低減の進め方

## 背景

Tor Hidden Service は「サービス公開時の直接露出を減らす」には有効ですが、匿名化の対象は主に通信経路です。  
実務上は、端末管理・運用ログ・外部サービス利用など、経路外の情報が追跡に使われるため、ネットワーク設定だけで安全性を語ると判断を誤ります。

本リポジトリは、以下を分離して扱います。

- 技術的にできること（通信経路の秘匿、公開面の縮小）
- 技術だけでは解決できないこと（人的運用、法的責任、周辺証拠連結）

## はじめて触る人向け 5分導線

「まず動く全体像だけ掴む」ための最短手順です。詳細設定の理解は後回しで問題ありません。

1. 構成が読めるか確認
   - `docker compose -f src/docker-compose.yml config`
   - `web` と `tor` が表示されれば次へ進みます。
2. 起動して状態を見る
   - `docker compose -f src/docker-compose.yml up -d --build`
   - `docker compose -f src/docker-compose.yml ps`
   - `web` と `tor` が `Up` なら起動成功です。
3. Tor が接続準備完了か確認
   - `docker compose -f src/docker-compose.yml logs --no-color tor --tail=200`
   - `Bootstrapped 100% (done)` が出れば準備完了です。
4. `.onion` と Web 応答を確認
   - `docker compose -f src/docker-compose.yml exec tor cat /var/lib/tor/hidden_service/hostname`
   - `docker compose -f src/docker-compose.yml exec web /bin/sh -c "wget -qO- http://127.0.0.1:8080/ | head -n 5"`
   - `56文字.onion` と `<!doctype html>` が見えれば最小動作は成功です。

補足:

- この4ステップが通ったら、次に `architecture.md` で「なぜその構成なのか」を読むと理解しやすくなります。
- コマンドの詳細は `src/README.md` にまとまっています。

## 最小用語集（この docs で頻出）

- Hidden Service / Onion Service:
  - `*.onion` でアクセスする Tor 内のサービス公開方式。通常の公開IPを直接見せにくくします。
- `torrc`:
  - Tor の設定ファイル。どのポートを中継するか等を定義します。
- Introduction Point:
  - Hidden Service 側が待ち受ける「接続受付の中継点」です。
- Rendezvous Point:
  - クライアントとサービスが合流して通信するための「待ち合わせ中継点」です。
- `internal: true` ネットワーク:
  - 外部に直接出られない Docker ネットワーク設定です。
- `read_only`:
  - コンテナのルートファイルシステムを書き込み不可にする設定です。
- `cap_drop: [ALL]`:
  - Linux capability を一度すべて外し、不要な特権を減らす設定です。
- `tmpfs`:
  - 一時データをディスクではなくメモリ側に置く設定です。
- `pids_limit`:
  - コンテナ内プロセス数の上限です。暴走時の影響を抑えます。
- digest pinning:
  - イメージをタグではなくハッシュ（digest）で固定する方法です。
- SBOM:
  - 利用ソフトウェア部品の一覧（Software Bill of Materials）です。
- cosign:
  - コンテナイメージ署名の検証に使うツールです。

## スコープ

- Web は最小ページ（`ATLAS` 表示）を配信
- 技術説明はすべて `docs/` に集約
- 違法行為の実行・隠蔽を支援する内容は扱わない

### スコープ内

- `web` / `tor` の 2 コンテナ構成
- `.onion` 公開に必要な `torrc` とネットワーク分離
- ログ最小化・供給網監査・可用性確認の補助スクリプト

### スコープ外

- 匿名化の完全保証
- 法制度差分や司法判断の網羅的整理
- 高度な匿名運用手法や違法利用の実践ノウハウ

## 想定読者

- Tor の基本概念（Guard / Middle / Intro / Rendezvous）を知っている技術者
- Docker Compose の基本操作を理解している運用者
- 「設定方法」だけでなく「設計上の限界」まで把握したいレビュア

## 本プロジェクトが提供する価値

- 直接公開ポートなしで静的ページを Hidden Service として公開できる
- 最小限のハードニング設定を再現しやすい形で提示している
- 監査スクリプトにより、運用時の確認項目を定型化できる
- 匿名性を過大評価しないための前提を文書化している

## 非目標（重要）

- 「Tor を使えば追跡不能」という主張の裏付け
- 取り締まり回避を目的とした助言
- 侵害行為の再現手順や攻撃手順の提供

## 設計上の前提

- 匿名性は連続値であり、達成度は環境と運用で変動する
- 単一の技術レイヤだけではリスクは閉じない
- 長期運用ほど、運用ミスやデータ再照合による再特定リスクが蓄積する

## 関連ドキュメント

- 全体目次: `README.md`
- 実装の構成詳細: `architecture.md`
- 日常運用手順: `operations-runbook.md`
- 障害切り分け: `troubleshooting.md`
