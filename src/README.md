# src ディレクトリの説明

このディレクトリは、実行構成（Docker Compose、設定、スクリプト）を置く場所です。

## Docker Compose ファイルの役割

### `docker-compose.yml`（基本構成）

- `web`（Nginx）と `tor`（Hidden Service）を起動する本体定義
- `web` は外部公開せず、`tor` からのみ到達
- `tor-state` volume で `.onion` 鍵/hostname を永続化

### `docker-compose.seccomp.yml`（seccomp 追加）

- `web` / `tor` に seccomp プロファイルを追加適用する上書き定義
- syscall 制約を追加したい時に `-f` で重ねる

### `docker-compose.linux-hardening.yml`（Linux 向け追加制約）

- AppArmor プロファイルと CPU/メモリ制限を追加する上書き定義
- Linux 環境向け（AppArmor 前提）

### `docker-compose.immutable-content.yml`（コンテンツ固定配信）

- `web` をイメージビルド運用に切り替える上書き定義
- `volumes` をリセットし、bind mount なしで配信
- コンテンツ改ざん面を減らしたい時に利用

## 使い分け

- 基本起動:
  - `docker compose -f src/docker-compose.yml up -d --build`
- seccomp 追加:
  - `docker compose -f src/docker-compose.yml -f src/docker-compose.seccomp.yml up -d --build`
- Linux 追加 hardening:
  - `docker compose -f src/docker-compose.yml -f src/docker-compose.linux-hardening.yml up -d --build`
- immutable 配信:
  - `docker compose -f src/docker-compose.yml -f src/docker-compose.immutable-content.yml up -d --build`

## 動作確認（OK基準）

### 1. Compose 定義確認

コマンド:

```bash
docker compose -f src/docker-compose.yml config
```

OK の目安:

- エラーが出ず、`services:` 以下に `web` と `tor` が表示される

### 2. 起動確認

コマンド:

```bash
docker compose -f src/docker-compose.yml up -d --build
docker compose -f src/docker-compose.yml ps
```

OK の目安:

- `web` と `tor` が `Up`（可能なら `healthy`）

### 3. Tor 起動完了確認

コマンド:

```bash
docker compose -f src/docker-compose.yml logs --no-color tor --tail=200
```

OK の目安:

- `Bootstrapped 100% (done)` が含まれる

### 4. Hidden Service と Web 応答確認

コマンド:

```bash
docker compose -f src/docker-compose.yml exec tor cat /var/lib/tor/hidden_service/hostname
docker compose -f src/docker-compose.yml exec web /bin/sh -c "wget -qO- http://127.0.0.1:8080/ | head -n 5"
```

OK の目安:

- 1行目が `xxxxxxxx...(56文字).onion`
- 2つ目のコマンドで `<!doctype html>` が返る

### 5. 追加機能の確認（任意）

#### 5.1 immutable 配信

```bash
docker compose -f src/docker-compose.yml -f src/docker-compose.immutable-content.yml config
sh src/scripts/verify-site-integrity.sh
```

OK の目安:

- `config` が成功
- スクリプト結果に `local_manifest_ok=true` と `container_manifest_ok=true`

#### 5.2 seccomp

```bash
docker compose -f src/docker-compose.yml -f src/docker-compose.seccomp.yml config
```

OK の目安:

- エラーなく解決される

#### 5.3 可用性チェック

```bash
sh src/scripts/availability-check.sh
```

OK の目安:

- 結果に `tor_bootstrap_100=true` と `web_http_ok=true`

補足:

- `availability-restart-test.sh` は Windows + PowerShell + MSYS 環境で不安定な場合がある
