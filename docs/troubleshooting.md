# Troubleshooting

この文書は、ATLAS の運用で発生しやすい問題を症状別に切り分けるためのガイドです。  
通常運用手順は `operations-runbook.md` を参照してください。

## 1. `tor` / `web` が `Up` にならない

確認コマンド:

```bash
docker compose -f src/docker-compose.yml ps
docker compose -f src/docker-compose.yml logs --no-color --tail=200 tor web
docker compose -f src/docker-compose.yml config
```

主な原因:

- Compose 設定ミス
- `tor` の bootstrap 失敗
- `web` の設定ファイル不整合

対応:

- `config` が通る状態に戻す
- `tor` ログの最初のエラー行を基準に修正
- `src/nginx/default.conf` の構文エラーを確認

## 2. `.onion` hostname が取得できない

確認コマンド:

```bash
docker compose -f src/docker-compose.yml exec tor ls -la /var/lib/tor/hidden_service
docker compose -f src/docker-compose.yml exec tor cat /var/lib/tor/hidden_service/hostname
docker compose -f src/docker-compose.yml logs --no-color tor --tail=300
```

主な原因:

- `tor-state` volume の権限不整合
- bootstrap 未完了
- `tor` が異常終了を繰り返している

対応:

- `Bootstrapped 100% (done)` の有無を先に確認
- `hostname` が空の場合は `tor` 再起動後に再確認
- volume 削除は最終手段（`.onion` 変更を伴う）

## 3. `web_http_ok=false` になる

確認コマンド:

```bash
docker compose -f src/docker-compose.yml exec web /bin/sh -c "wget -qO- http://127.0.0.1:8080/ | head -n 5"
docker compose -f src/docker-compose.yml exec tor getent hosts web
```

主な原因:

- `web` コンテナの未起動/不健康
- `src/site/index.html` が欠落または壊れている
- `hidden_service` ネットワーク上の名前解決不整合

対応:

- `web` の healthcheck 状態を優先確認
- `src/site/index.html` の先頭行が `<!doctype html>` か確認
- `docker compose down` -> `up -d --build` で再作成

## 4. `verify-site-integrity.sh` が失敗する

確認コマンド:

```bash
sh src/scripts/generate-site-manifest.sh
sh src/scripts/verify-site-integrity.sh
```

失敗時の見方:

- `local_manifest_ok=false`:
  - `src/site/SHA256SUMS` と実ファイルが不一致
- `container_manifest_ok=false`:
  - コンテナ内配信物がローカルと不一致
- `immutable_mount_ok=false`:
  - immutable overlay 起動で bind mount が残っている

対応:

- `SHA256SUMS` を再生成して差分レビュー
- immutable overlay 指定を再確認:
  - `-f src/docker-compose.yml -f src/docker-compose.immutable-content.yml`

## 5. `check-pinned-image-updates.sh` で常に更新扱いになる

確認コマンド:

```bash
sh src/scripts/check-pinned-image-updates.sh
```

主な原因:

- `src/hardening/update-policy.env` の `*_PINNED_REF` が古い
- `docker pull` に失敗し最新 digest を取得できていない

対応:

- ネットワーク到達性を確認
- `recommended_pin=` を採用する場合は関連ファイルを同時更新
  - `src/docker-compose.yml`
  - `src/tor/Dockerfile`
  - `src/hardening/update-policy.env`

## 6. Linux で egress 制御が適用できない

確認コマンド:

```bash
sh src/scripts/apply-egress-policy.sh --dry-run
sh src/scripts/show-egress-policy.sh
```

主な原因:

- `iptables` 実行権限不足
- `tor` / `web` 未起動で IP 解決不可
- Docker ネットワーク名の想定不一致（`PROJECT_NAME` 差異）

対応:

- root または `sudo` で実行
- 先に `docker compose ... up -d` でコンテナ起動
- `PROJECT_NAME` を明示して再実行

## 7. AppArmor 適用時に起動失敗する（Linux）

確認コマンド:

```bash
sh src/scripts/install-apparmor-profiles.sh
docker compose -f src/docker-compose.yml -f src/docker-compose.linux-hardening.yml config
docker compose -f src/docker-compose.yml -f src/docker-compose.linux-hardening.yml up -d --build
```

主な原因:

- `apparmor_parser` 未導入
- プロファイル未ロード
- カーネル/ディストリ固有の互換性問題

対応:

- まず `config` が通ることを確認
- 問題切り分け時は overlay を外して基本構成で再確認
