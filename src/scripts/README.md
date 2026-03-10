# `src/scripts` の概要

このディレクトリには、`atlas` の Docker/Tor 構成に対する監査・検証・運用補助用のシェルスクリプトが入っています。  
主に `sh src/scripts/<script>.sh` で実行します。

## 前提

- 多くのスクリプトは `docker` / `docker compose` が必要です。
- 一部は Linux ホスト向けです（`iptables` / `AppArmor`）。
- 監査系スクリプトは既定で `/tmp/atlas-checks` 配下にレポートを出力します（第1引数で変更可）。

## スクリプト一覧

- `apply-egress-policy.sh`  
  ホストの `DOCKER-USER` チェーンに送信先制御ルールを追加し、Tor 経由以外の外向き通信を抑止します（`--dry-run` 対応）。
- `remove-egress-policy.sh`  
  `apply-egress-policy.sh` で作成した egress 制御チェーンを削除します（`--dry-run` 対応）。
- `show-egress-policy.sh`  
  いま適用されている egress 制御チェーンの `iptables` ルールを表示します。
- `install-apparmor-profiles.sh`  
  `src/security/apparmor/` の AppArmor プロファイル（`atlas-web`, `atlas-tor`）を読み込みます。
- `audit-docker-host.sh`  
  Docker ホストのハードニング状態（`docker info` など）を監査し、タイムスタンプ付きレポートを出力します。
- `logging-audit.sh`  
  ログ最小化ポリシー・実行時ログ設定を監査し、IP/onion をマスクしたログを出力します。
- `prune-logging-artifacts.sh`  
  ログ監査アーティファクトを保持日数に基づいて削除します。
- `availability-check.sh`  
  hidden service の可用性状態（コンテナ状態、onion 形式、Tor bootstrap、Web 応答）を点検します。
- `availability-restart-test.sh`  
  `tor` 再起動後に onion ホスト名が維持されるか、再 bootstrap が成功するかを検証します。
- `generate-site-manifest.sh`  
  `src/site` のファイルから決定的な `SHA256SUMS` を生成し、監査用にも保存します。
- `verify-site-integrity.sh`  
  マニフェスト整合性、コンテナ内整合性、immutable mount、キャッシュ制御を検証します。
- `supply-chain-audit.sh`  
  ピン留め済みイメージの digest 確認と SBOM 出力（可能な場合）を実行します。
- `verify-image-signatures.sh`  
  `cosign`（keyless）でピン留め済みイメージの署名検証を試行します。
- `check-pinned-image-updates.sh`  
  追跡タグの最新 digest と現在の pinned digest を比較し、更新有無をレポートします。
