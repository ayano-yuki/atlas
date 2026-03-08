# Architecture

## 構成要素

- `web`: `nginxinc/nginx-unprivileged` で静的ページを配信
- `tor`: Hidden Service を公開し `web:8080` へ中継
- `tor-state` volume: Hidden Service 鍵/hostname を永続化

## ネットワーク

![Tor Hidden Service topology](./image/network-topology.svg)

- `web` は外部公開ポートを持たない
- クライアントは Tor 経由で `.onion` に到達
- サービス実体の直接IP公開を回避

## 接続フロー（簡略）

1. クライアントがサービス記述子を取得
2. Intro Point 情報を使って rendezvous を調停
3. Tor 回線上でサービス通信を中継

## 何が隠れ、何が残るか

隠れやすいもの:

- サービス直接IP
- 単純な送信元/宛先対応

残るもの:

- 端末証拠（メモリ、ローカル痕跡）
- 運用証拠（設定ミス、時刻相関、識別子再利用）
- 周辺証拠（決済/配送/SNS など）
