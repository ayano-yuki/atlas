# ATLAS

Tor Hidden Service (`.onion`) から配信する技術者向けLPを構築するサンプルです。  
違法行為の実行・隠蔽を支援する目的ではありません。

## 構成

- `web` : `nginxinc/nginx-unprivileged` で静的LPを配信
- `tor` : Hidden Service を公開 (`web:8080` を `.onion:80` にマッピング)
- `tor-state` : Tor状態と Hidden Service 鍵・`hostname` の永続化

## セットアップ

```bash
docker compose -f src/docker-compose.yml build
docker compose -f src/docker-compose.yml up -d
```

Linuxで追加ハードニングを適用する場合:

```bash
sh src/scripts/install-apparmor-profiles.sh
docker compose -f src/docker-compose.yml -f src/docker-compose.linux-hardening.yml up -d --build
```

seccomp制約を追加する場合:

```bash
docker compose -f src/docker-compose.yml -f src/docker-compose.seccomp.yml up -d --build
```

コンテンツを immutable build で配信する場合:

```bash
docker compose -f src/docker-compose.yml -f src/docker-compose.immutable-content.yml up -d --build
```

`.onion` アドレス確認:

```bash
docker compose -f src/docker-compose.yml exec tor cat /var/lib/tor/hidden_service/hostname
```

## 停止

```bash
docker compose -f src/docker-compose.yml down
```

鍵を含む永続ボリュームも削除する場合:

```bash
docker compose -f src/docker-compose.yml down -v
```

## ハードニング方針（合法用途）

- `web` は非rootイメージを使用
- `web` に `no-new-privileges` と `cap_drop: [ALL]` を適用
- `tor` は `no-new-privileges` と書き込み先制限を適用（起動安定性のため capability は維持）
- `read_only` + `tmpfs` で書き込み面を制限
- `web` のアクセスログを無効化し、レスポンスヘッダを最小化

この設定でも法執行リスクはゼロになりません。理由は `docs/security-model.md` を参照してください。
