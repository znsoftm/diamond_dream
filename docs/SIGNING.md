# 发布签名与 CI 自动发版

## 固定发布密钥

| 项目 | 值 |
| --- | --- |
| keystore 文件（本地，不入库） | `android/app/diamond_dream_release.jks` |
| 别名 keyAlias | `diamond_dream` |
| 证书 SHA-256 | `53:00:84:8A:C8:31:AC:72:A8:97:1A:AD:5B:BC:D0:BA:A3:9B:AE:7A:D5:65:CA:7F:8B:BE:A9:56:12:44:B5:5C` |
| 证书 SHA-256（无冒号小写） | `5300848ac831ac72a8971aad5bbcd0baa39bae7ad565ca7f8bbea9561244b55c` |

`storePassword` / `keyPassword` 不写进仓库：本机放在 `android/key.properties`（已 .gitignore），
CI 里放在仓库 Actions secrets。

**这把 keystore 是唯一的发布签名**：换密钥会导致已装用户无法覆盖安装（Android 校验签名一致），
也会让自更新链路失效。请备份 `android/app/diamond_dream_release.jks` 与 `android/key.properties`。

## 仓库 Actions secrets（Settings → Secrets and variables → Actions）

| Secret 名 | 内容 |
| --- | --- |
| `KEYSTORE_BASE64` | `base64 -w0 android/app/diamond_dream_release.jks` 的单行文本 |
| `KEYSTORE_PASSWORD` | storePassword |
| `KEY_PASSWORD` | keyPassword |
| `KEY_ALIAS` | `diamond_dream` |

在线更新不需要额外 secret：仓库为 public，App 直接用匿名 GitHub API
`/repos/znsoftm/diamond_dream/releases/latest` 读取最新 Release。

## 发版

`workflow_dispatch`（Actions → Android Release APK → Run workflow，tag 留空则用 `pubspec.yaml` 的版本号），
或推送 `v*` tag。工作流会：

1. base64 解码 keystore → 写 `android/key.properties`（Release 用固定密钥签名）
2. `flutter build apk --release`
3. `apksigner verify --print-certs` 校验签名，并断言证书 SHA-256 等于上表的固定值（不一致直接失败，不发版）
4. 把 APK 改名 `diamond_dream-<tag>.apk` 上传到 GitHub Release

## 换密钥（不推荐）

同时更新 keystore、`KEYSTORE_BASE64`/`KEYSTORE_PASSWORD`/`KEY_PASSWORD`/`KEY_ALIAS`，
以及 `.github/workflows/android-release.yml` 里的 `EXPECTED_SHA256`。
