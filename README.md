# Tor Hidden Service LP (Docker)

教育目的で、Tor Hidden Service (`.onion`) から配信する技術者向けLPを構築するサンプルです。  
違法行為の実行・隠蔽を支援する目的ではありません。

## 構成

- `web` : `nginx:alpine` で静的LPを配信
- `tor` : Hidden Service を公開 (`web:80` を `.onion` にマッピング)
- `tor-data` : Hidden Service 鍵・`hostname` の永続化

## セットアップ

```bash
docker compose build
docker compose up -d
```

`.onion` アドレス確認:

```bash
docker compose exec tor cat /var/lib/tor/hidden_service/hostname
```

## 停止

```bash
docker compose down
```

鍵を含む永続ボリュームも削除する場合:

```bash
docker compose down -v
```

## ドキュメント

- LP本体（最小表示）: `site/index.html`
- 技術解説（集約先）: `docs/index.md`
- ネットワーク図（SVG）: `docs/network-topology.svg`
- 要件整理: `docs/requirements.md`
