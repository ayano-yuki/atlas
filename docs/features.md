# 機能一覧

このページでは、現在の構成で何ができるかを機能単位で整理します。

## 1. Hidden Service 配信

- `.onion` 経由で静的ページを配信
- `web` は外部公開せず、`tor` 経由のみ到達可能
- Hidden Service 鍵を永続化し、再起動後も同一アドレスを維持

実装箇所:

- `src/docker-compose.yml`
- `src/tor/torrc`

## 2. コンテナの基本ハードニング

- `web` は非rootイメージ
- `read_only`, `cap_drop: [ALL]`, `no-new-privileges`, `tmpfs`, `pids_limit` を適用
- `tor` は `no-new-privileges` と必要最小限の書き込み先に限定

実装箇所:

- `src/docker-compose.yml`
- `src/nginx/default.conf`

## 3. 配信コンテンツ保護

- immutable build でコンテンツをイメージ同梱可能
- `SHA256SUMS` による整合性チェック
- `Cache-Control: no-store` 系ヘッダでキャッシュ残存リスクを抑制

実装箇所:

- `src/docker-compose.immutable-content.yml`
- `src/web/Dockerfile`
- `src/scripts/generate-site-manifest.sh`
- `src/scripts/verify-site-integrity.sh`

## 4. 供給網チェック

- イメージ digest pinning
- SBOM 取得
- 署名検証スクリプト（cosign 導入環境向け）

実装箇所:

- `src/docker-compose.yml`
- `src/tor/Dockerfile`
- `src/scripts/supply-chain-audit.sh`
- `src/scripts/verify-image-signatures.sh`

## 5. 運用支援機能

- 可用性チェック（bootstrap / web応答 / onion形式）
- 更新差分チェック
- ログ最小化監査
- Linux向け egress 制御 / AppArmor 適用

実装箇所:

- `src/scripts/availability-check.sh`
- `src/scripts/check-pinned-image-updates.sh`
- `src/scripts/logging-audit.sh`
- `src/scripts/apply-egress-policy.sh`
- `src/scripts/install-apparmor-profiles.sh`
