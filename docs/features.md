# 機能一覧

用語が不明な場合は `overview.md` の「最小用語集」を先に参照してください。

このページでは、現在の構成で何ができるかを機能単位で整理します。

## 1. Hidden Service 配信

実現していること:

- `.onion` 経由で静的ページを配信
- `web` は外部公開せず、`tor` 経由のみ到達可能
- Hidden Service 鍵を永続化し、再起動後も同一アドレスを維持

実装意図:

- 「公開対象は `.onion` のみ」という境界を明確にし、公開面を縮小
- 再起動時のアドレス変更による運用不整合を回避

制約:

- 鍵永続化は漏えい時の影響を長期化させるため、ストレージ保護が必須
- Hidden Service のみで法執行リスクが解消されるわけではない

実装箇所:

- `src/docker-compose.yml`
- `src/tor/torrc`

## 2. コンテナの基本ハードニング

実現していること:

- `web` は非rootイメージ
- `read_only`, `cap_drop: [ALL]`, `no-new-privileges`, `tmpfs`, `pids_limit` を適用
- `tor` は `no-new-privileges` と必要最小限の書き込み先に限定

実装意図:

- コンテナ侵害時の横展開コストを上げる
- 永続書き込みを減らし、不要なデータ痕跡を抑制

制約:

- 制約を強くすると、デバッグや障害解析の観測性が下がる
- `tor` は機能要件上、一定の権限と外向き通信が必要

実装箇所:

- `src/docker-compose.yml`
- `src/nginx/default.conf`

## 3. 配信コンテンツ保護

実現していること:

- immutable build でコンテンツをイメージ同梱可能
- `SHA256SUMS` による整合性チェック
- `Cache-Control: no-store` 系ヘッダでキャッシュ残存リスクを抑制

実装意図:

- bind mount 依存を減らし、配信物の改ざん面を縮小
- ローカル/コンテナ双方で同一マニフェスト検証を実施

制約:

- コンテンツ更新にはイメージ再ビルドが必要
- ヘッダ制御だけではクライアント側保存を完全には防げない

実装箇所:

- `src/docker-compose.immutable-content.yml`
- `src/web/Dockerfile`
- `src/scripts/generate-site-manifest.sh`
- `src/scripts/verify-site-integrity.sh`

## 4. 供給網チェック

実現していること:

- イメージ digest pinning
- SBOM 取得（可能な環境で SPDX JSON 出力）
- 署名検証スクリプト（cosign 導入環境向け）

実装意図:

- 「どのイメージを使ったか」を追跡可能にする
- 更新時に digest 差分を明示し、計画的に差し替える

制約:

- pinning は「固定」であって「無条件に安全」ではない
- SBOM/署名検証の実効性は使用レジストリと運用手順に依存

実装箇所:

- `src/docker-compose.yml`
- `src/tor/Dockerfile`
- `src/scripts/supply-chain-audit.sh`
- `src/scripts/verify-image-signatures.sh`
- `src/scripts/check-pinned-image-updates.sh`

## 5. 運用支援機能

実現していること:

- 可用性チェック（bootstrap / web応答 / onion形式）
- 更新差分チェック（追跡タグ vs pin 済み digest）
- ログ最小化監査（静的設定 + ランタイム設定）
- Linux向け egress 制御 / AppArmor 適用

実装意図:

- 運用時の確認項目をスクリプト化し、属人化を減らす
- 「設定したつもり」の状態を継続的に検証する

制約:

- 一部スクリプトは Linux 前提（iptables, AppArmor）
- Windows + MSYS 環境では挙動差が出る項目がある
- 監査出力は補助情報であり、完全な証明ではない

実装箇所:

- `src/scripts/availability-check.sh`
- `src/scripts/check-pinned-image-updates.sh`
- `src/scripts/logging-audit.sh`
- `src/scripts/apply-egress-policy.sh`
- `src/scripts/remove-egress-policy.sh`
- `src/scripts/audit-docker-host.sh`
- `src/scripts/install-apparmor-profiles.sh`

## 6. 機能マップ（防御面の対応）

- 通信経路の直接露出低減:
  - `torrc`, internal network, non-published `web`
- コンテナ侵害時の影響抑制:
  - read-only rootfs, capability drop, pids limit, seccomp/AppArmor
- データ痕跡の最小化:
  - `access_log off`, `SafeLogging 1`, log rotation
- 検証可能性:
  - 可用性チェック、整合性チェック、供給網監査

補足:

- 本機能群は「防御面の改善」であり「匿名性の保証」ではない
- 詳細な前提と限界は `security-model.md` を参照

## 関連ドキュメント

- 設計思想と全体像: `overview.md`
- 構成設計と境界: `architecture.md`
- 日常運用と監査: `operations-runbook.md`
- 障害時の対応: `troubleshooting.md`
