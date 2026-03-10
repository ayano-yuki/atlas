# Architecture

先に `overview.md` の「はじめて触る人向け 5分導線」と「最小用語集」を読むと、このページの用語を追いやすくなります。

## 構成要素

- `web`: `nginxinc/nginx-unprivileged` で静的ページを配信
  - `read_only`, `cap_drop: [ALL]`, `tmpfs`, `pids_limit` を適用
  - ホスト向け公開ポートを持たず、`hidden_service` ネットワーク内で待受
- `tor`: Hidden Service を公開し `web:8080` へ中継
  - `HiddenServiceVersion 3`
  - `HiddenServicePort 80 web:8080`
  - `HiddenServiceNumIntroductionPoints 5`
  - `SocksPort 0`, `ControlPort 0` で不要インタフェースを閉じる
- `tor-state` volume: Hidden Service 鍵/hostname を永続化
  - 再起動・再デプロイ時の `.onion` アドレス変化を抑制
  - 鍵漏えい時はアドレス継続性が逆にリスクになるため、権限制御が前提

## ネットワーク

![Tor Hidden Service topology](./image/network-topology.svg)

- `hidden_service` は `internal: true`
  - `web` と `tor` のみが参加し、外部到達を拒否
- `tor_outbound` は `tor` のみ参加
  - Tor ネットワークへの外向き通信を分離
- `web` は外部公開ポートなし
  - ホストから `web` へ直接アクセスさせない
- クライアントは Tor 経由で `.onion` に到達
  - サービス実体の直接 IP 公開を回避

## 信頼境界（Trust Boundary）

- 境界1: クライアント端末  
  ブラウザ設定、端末侵害、ローカル証跡は本プロジェクト外
- 境界2: Tor ネットワーク  
  通信経路の分離を提供するが、運用者身元の秘匿は保証しない
- 境界3: Docker ホスト  
  カーネル・デーモン設定・監視基盤が破綻すると全体の安全性が崩れる
- 境界4: コンテナ内部  
  `web` / `tor` の最小権限化で影響範囲を制限する

## 接続フロー（実装に対応した要約）

1. `tor` は Hidden Service 記述子を公開し、Intro Point 群を維持
2. クライアントはディレクトリ情報から記述子を取得
3. クライアントが Rendezvous Point を指定し接続要求を通知
4. `tor` が Rendezvous Point へ回線を接続
5. 双方の回線が合流し、アプリ通信が Tor 経由で中継される
6. アプリ層では `tor -> web:8080` のローカル中継として処理される

## 設計判断とトレードオフ

- `hidden_service` を internal 化
  - 利点: 意図しない横流し経路を減らせる
  - 注意: ホスト監査なしでは完全な外向き制御にはならない
- Hidden Service 鍵の永続化
  - 利点: アドレス継続性が得られる
  - 注意: バックアップや漏えい対策が必要
- `HiddenServiceNumIntroductionPoints 5`
  - 利点: 冗長性を持たせ可用性に寄せる
  - 注意: ノード数増加に伴う管理面の複雑化
- `AvoidDiskWrites 1` + `SafeLogging 1`
  - 利点: 不要なディスク痕跡を抑制
  - 注意: 障害解析時に情報不足になりやすい

## 障害時の主な観測ポイント

- `.onion` が取得できない
  - `tor-state` volume の権限、`tor` ヘルスチェック、Tor bootstrap ログを確認
- ページ応答がない
  - `web` ヘルスチェック、`default.conf`、`web:8080` の内部到達性を確認
- 起動はするが不安定
  - `pids_limit`, `tmpfs`, 追加ハードニング（seccomp/AppArmor）との整合を確認

## 何が隠れ、何が残るか

隠れやすいもの:

- サービス直接IP
- 単純な送信元/宛先対応

残るもの:

- 端末証拠（メモリ、ローカル痕跡）
- 運用証拠（設定ミス、時刻相関、識別子再利用）
- 周辺証拠（決済/配送/SNS など）

補足:

- 本構成が強いのは「公開面の縮小」と「直接露出の回避」
- 本構成だけで解決できないのは「運用者の行動相関」と「法的証拠連結」

## 関連ドキュメント

- 機能と制約の一覧: `features.md`
- セキュリティ前提と限界: `security-model.md`
- 運用手順: `operations-runbook.md`
- 障害時の詳細切り分け: `troubleshooting.md`
