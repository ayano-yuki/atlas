# Operations Runbook

この文書は、ATLAS を「継続運用」する際の手順をまとめた実務向けガイドです。  
初回セットアップ中心の説明は `../README.md` と `../src/README.md` を参照してください。

## 1. 対象環境と前提

- Docker / Docker Compose が利用可能
- 基本構成ファイル:
  - `src/docker-compose.yml`
- Linux 追加制約（任意）:
  - `src/docker-compose.linux-hardening.yml`
  - `src/docker-compose.seccomp.yml`

## 2. 日常運用（最小フロー）

### 2.1 起動

```bash
docker compose -f src/docker-compose.yml up -d --build
docker compose -f src/docker-compose.yml ps
```

確認ポイント:

- `web` と `tor` が `Up`
- `tor` のログに `Bootstrapped 100% (done)` が出る

### 2.2 停止

```bash
docker compose -f src/docker-compose.yml down
```

注意:

- `down -v` は `tor-state` を削除し、`.onion` アドレスが変わる

### 2.3 稼働確認（定型化）

```bash
sh src/scripts/availability-check.sh
```

結果ファイル（既定）:

- `/tmp/atlas-checks/availability/availability-check-<timestamp>.txt`

最低限見る項目:

- `onion_valid=true`
- `tor_bootstrap_100=true`
- `web_http_ok=true`

## 3. 定期監査（週次または変更時）

### 3.1 ログ最小化監査

```bash
sh src/scripts/logging-audit.sh
```

確認ポイント:

- `nginx_access_log=OFF`
- `tor_safe_logging=ENABLED`
- `service=web ... max-size=512k max-file=2`
- `service=tor ... max-size=1m max-file=3`

### 3.2 供給網監査

```bash
sh src/scripts/supply-chain-audit.sh
sh src/scripts/check-pinned-image-updates.sh
```

確認ポイント:

- pinned 参照の digest が report に記録される
- `status=UPDATE_AVAILABLE` の場合だけ更新計画を起票する

### 3.3 コンテンツ整合性（immutable 配信時）

```bash
sh src/scripts/verify-site-integrity.sh
```

確認ポイント:

- `local_manifest_ok=true`
- `container_manifest_ok=true`
- `immutable_mount_ok=true`
- `cache_policy_ok=true`

## 4. 更新運用（イメージ pin 更新）

1. 差分確認:

```bash
sh src/scripts/check-pinned-image-updates.sh
```

2. 更新対象がある場合:

- `src/docker-compose.yml` の `web` image digest
- `src/tor/Dockerfile` の base image digest
- `src/hardening/update-policy.env` の `*_PINNED_REF`

3. 反映後の検証:

```bash
docker compose -f src/docker-compose.yml build --no-cache tor
docker compose -f src/docker-compose.yml up -d --build
sh src/scripts/availability-check.sh
sh src/scripts/logging-audit.sh
```

4. 必要に応じて追加検証:

```bash
sh src/scripts/verify-image-signatures.sh
```

## 5. Linux 追加制約の運用

### 5.1 AppArmor 適用

```bash
sh src/scripts/install-apparmor-profiles.sh
docker compose -f src/docker-compose.yml -f src/docker-compose.linux-hardening.yml up -d --build
```

### 5.2 egress 制御

```bash
sh src/scripts/apply-egress-policy.sh --dry-run
sh src/scripts/apply-egress-policy.sh
sh src/scripts/show-egress-policy.sh
```

ロールバック:

```bash
sh src/scripts/remove-egress-policy.sh
```

## 6. 証跡保全の最小ルール（合法用途）

- 監査スクリプトの出力ファイルは定期保存し、改変不可な保管先へ移す
- 障害対応時は `docker compose config` の出力も保存して差分追跡する
- `tor-state` volume をバックアップする場合は鍵管理ポリシーを明確化する

## 7. 変更管理テンプレート（簡易）

- 変更理由:
- 変更ファイル:
- 期待影響:
- 検証コマンド:
- 結果サマリ:
- ロールバック手順:
