# MirrorLink 更新与分发验证

## 0.6.2 社区版（11/12/2026）

- GitHub Releases 于北京时间 11:17 发布 `v0.6.2`（Build 27），设为 latest。发行标签指向 `a30c4be3c49ff7140d63015b33b2e8dacef50141`。新版沿用原有更新地址和 Sparkle Ed25519 公钥。
- 只读挂载 DMG 并分别解开完整 ZIP 和更新 ZIP。三份应用的 207 个文件、目录及符号链接均与发行候选一致，严格嵌套签名通过。主程序、ADB 和 scrcpy 同时包含 Intel 和 Apple 芯片架构。第三方源码包的六份固定版本源文件及许可证均已核对。应用使用 ad-hoc 签名，未经 Apple 公证。
- 六份 GitHub 附件均已匿名下载，大小及 SHA-256 与本地一致。公开的最新更新清单和固定版本清单逐字节一致。清单与更新包的公钥验签通过，修改清单、修改更新包、替换归档签名以及截断清单签名均被拒绝。
- 用项目锁定版本的 Sparkle 更新器，分别从已公开的 0.6.1（Build 24）和本机 0.6.2 验收版（Build 26）的独立副本启动检查。两次均通过应用内置的公开更新地址下载并安装至 0.6.2（Build 27），升级后的应用均通过严格签名检查且与发行候选逐项一致。更新后再次检查，已是最新版。

## 0.6.1 社区版（04/12/2026）

- GitHub Releases 已公开 v0.6.1（Build 24）并设为 latest，标签指向 `ebeeb19ee9e0d2aa7398de6271a76b3b16ddc3d4`。
- DMG、完整 ZIP 和更新 ZIP 中的应用通过严格嵌套签名验证。第三方源码包内包含本次键盘修复的 scrcpy 补丁。社区版使用 ad-hoc 完整性签名，未经 Apple 公证。
- 六个公开文件已匿名下载并与本地产物逐项核对 SHA-256。最新更新地址返回的签名清单与固定版本一致；公钥验签及清单和归档篡改回归通过。
- 在本机使用项目锁定版本的 Sparkle 命令行更新器，对此前公开的 0.6.0（Build 23）独立副本使用应用内置更新地址检查、下载并安装。升级后为 0.6.1（Build 24），严格签名通过，与发行候选按文件校验和及符号链接比对一致。

## 0.6.0 社区版：25/11/2026 极简界面与真实覆盖升级

- 已于 **25/11/2026 22:07:32（Asia/Shanghai；UTC 14:07:32）** 公开发布 v0.6.0，设为 latest，非草稿、非预发布；版本 **0.6.0 / Build 23**。发行目标和远端标签均为 `53dcdd275a8429bd1ae83869168b699e8cb9fdd5`，后续下载入口与验证记录提交不移动该标签。
- 发行目录为 `artifacts/Releases/MirrorLink-0.6.0-20261125-135846/`，使用 `package_release.sh --community`。完整 ZIP、更新 ZIP 和只读 DMG 的应用与候选逐项只读比较无差异，严格嵌套 ad-hoc 完整性验证通过；DMG 已卸载。通用主程序、ADB、scrcpy 及中英文资源检查通过。六份对应上游源码哈希、工具栏修改与材料核对通过，应用未发现维护者个人路径。
- 核心、130 项会话、157 项设备工具、235 项无线模拟、13 项独立本地后台、28 项更新策略、36 项原生工具栏接收器检查通过；3854 项本地化断言、533 组双语文案通过。中英文原生主界面、内嵌扫码与返回、手动兜底及设置入口已检查，具体边界见 WIRELESS-QA.md。
- 原有钥匙串 Sparkle Ed25519 密钥签署更新包和 **2652 字节**清单；未导出、替换或轮换私钥。独立公钥验证固定版本 URL、0.6.0 / Build 23、**20,786,028 字节**更新包和双重签名通过；单字节清单/归档修改、错误归档签名和截断清单签名尾部四类负面检查全部拒绝。社区版仍无 Developer ID 或 Apple 公证，未修改系统安全设置或重启共享 ADB。
- 六项资产先上传草稿；并发上传曾遇到 GitHub 408 超时，草稿未提前公开。逐项重试后核对 uploaded 状态、长度与 SHA-256 全部匹配可信本地文件，再公开为 latest。只上传完整 DMG/ZIP、更新 ZIP、签名 appcast、第三方源码和 SHA256SUMS；不上传本机 RELEASE-MANIFEST、日志、偏好、QA 媒体或密钥。
- 本机候选与偏好备份到 `artifacts/Backups/before-060-public-update.pd9VW5/`。使用此前公开的 **0.5.5 / Build 18** 在应用设置点击“检查更新”，实际从公开源发现 0.6.0，下载后显示“可以开始安装了”；点击“安装并重启应用”后自动覆盖并重启，未以手动复制新版应用替代更新器。
- 更新后原生设置和 plist 均为 **0.6.0（23）**、community 渠道；严格签名通过，`rsync -rclpn` 只读比较正式候选与安装版无差异。语言、画质、保存目录、设备选择、布局、更新偏好及窗口迁移标记等 10 项偏好和已知设备身份/设置保留（排除 lastSeen 与显示元数据）。主页面底部“检查更新”实际显示“镜连 0.6.0 是当前的最新版本”，关闭提示后保留新版主页面。
- 禁用 curl 用户配置、不携带认证头，匿名完整下载六项固定版本资产；每项大小与 SHA-256 均匹配可信本地及 GitHub 上传元数据，公开校验清单全部通过。单独匿名回读 canonical latest appcast 与本地签名清单逐字节一致；匿名 API latest 元数据及远端标签匹配发行目标。公开 XML/ZIP 再次通过独立验签与四类篡改拒绝检查。私有回读目录 `work/tmp/public-release-060.OaPpvm/` 不入库。

本轮附近手机名称展示通过，但一次直接无线连接仍失败，没有取得新的无线画面；未把界面/提示改动记作无线故障修复。首次扫码、真实有效 APK 安装、多台无线并行、长时间稳定性、Intel/macOS 13 实机、陌生 Mac 首次安装和更早版本直接升级仍未在本轮验收。

| 公开资产 | SHA-256 |
| --- | --- |
| 完整 ZIP | `53cc50a56c4a1ff6c270da7c1cd6a12fb9295d80b18ccd09fcf762f32b53a2ff` |
| DMG | `8e548a6b2ee8aa118d83360fedabd77d6dd9f3f3ffac7124ac5af8cffbbed010` |
| 更新 ZIP | `bddd463fd67c22af495caaeb82521e3b6897f5430f8d681ee6233b161255ac36` |
| 第三方源码 | `8763bb2107518cbdc83d14116a964f5b9f4c904b7d24d0dd34d808ea15723ed7` |
| appcast.xml | `e8d73421b5c74ae46bbaa7a7a6a90889f8f8faa717e0f59bd54816ec668d08c5` |
| SHA256SUMS.txt | `1a3afbff8658fdc40337d90196a75abe4550b6ce8c41ce4835528d7bff627214` |

## 0.5.5 社区版：25/11/2026 文件窗口修复与真实覆盖升级

- 已于 **25/11/2026 13:10:47（Asia/Shanghai；UTC 05:10:47）** 公开发布 v0.5.5 并设为 latest，非草稿、非预发布；版本 **0.5.5 / Build 18**。发行目标及标签为 `09ac44ba3567679f04154c596820a36ab6fda7cd`，后续文档提交不移动标签。修复文件选择关闭后工具栏持续禁用，单台 V2520 无线原生回归细节见 TOOLS-QA.md。
- 最终目录 `artifacts/Releases/MirrorLink-0.5.5-20261125-045344/`，使用 `package_release.sh --community`。完整 ZIP、更新 ZIP 和只读 DMG 的 200 项文件/目录/符号链接一致，严格嵌套 ad-hoc 签名通过；主程序、ADB 和 scrcpy 均含 arm64/x86_64，中英文资源齐全，无维护者个人目录。六份上游源码、工具栏修改、构建说明、许可证与校验值匹配，审计 DMG 已卸载。
- 核心、128 项会话、89 项设备工具、208 项无线、13 项独立本地后台、28 项更新策略、2632 项本地化断言以及 34 项原生工具栏检查通过。后台/模拟检查不替代真机画面。
- 原有钥匙串 Sparkle Ed25519 密钥签署更新 ZIP 和 2136 字节清单，未导出、替换私钥。独立公钥验证版本、Build、固定 URL、20,839,138 字节更新包与签名通过；四类篡改拒绝检查通过。六项资产先上传草稿，核对 uploaded 状态、大小和 GitHub SHA-256 后公开；未上传 RELEASE-MANIFEST、原始日志、测试文件或媒体。仍无 Developer ID/Apple 公证，未更改系统安全设置或重启共享 ADB。
- 本机 0.5.4 / Build 17 与设置备份至 `artifacts/Backups/before-055-panel-fix.yC9iUI/`，备份严格签名通过。候选版完成工具栏回归后退出，其投屏会话结束。旧安装版从公开更新源实际显示 0.5.4 → 0.5.5，确认下载后显示“可以开始安装了”；点击“安装并重启应用”实际完成覆盖及自动重启，没有手动复制候选应用替代更新器。
- 更新后 plist 与原生设置均为 **0.5.5（18）**，严格签名通过，`rsync -rclpn` 只读比较正式候选与安装版无差异。语言、画质、窗口布局、设备选择、保存位置、更新偏好、窗口迁移标记及已知设备身份/独立设置保留（排除 lastSeen 与显示元数据）。再次检查显示“镜连 0.5.5 是当前的最新版本”。
- 正式安装后，直接通过附近手机入口重新连接既有 V2520 并显示当前桌面；无终端辅助连接或重新扫码。在 `/Applications` 版本再次打开 APK 选择器、点击取消、重新打开、按 Esc 关闭，全部工具按钮均恢复，投屏保持运行。本机保留该普通无线投屏。
- 公开后禁用 curl 用户配置且不携带认证头，完整匿名下载六项固定版本资产，长度与 SHA-256 全部匹配本地。单独回读 canonical latest 清单与本地 2136 字节签名 XML 一致，匿名 latest/API 与标签均匹配发行目标；独立公钥验签及四类篡改拒绝检查通过。完整 ZIP 首轮下载缓慢，停止该次自有 curl 后断点续传完成并重新校验，没有把部分下载当成通过。私有回读目录 `work/tmp/public-release-055-20261125-89993-zze8fv/`。

真实有效 APK 成功安装、多台无线并行、长时间稳定性、Intel/macOS 13 实机及陌生 Mac 首次安装未在本轮验收。

| 公开资产 | SHA-256 |
| --- | --- |
| 完整 ZIP | `fbb6e059e58c6589113e3eb5b395abd02715649ea653a209360d7928bdc8ae29` |
| DMG | `340dc25e49db74ea9b7d6fb09b31aa021a59517b4f1f3eb10e9ca8243ad42a83` |
| 更新 ZIP | `404f6d40906664b0d2e219c7691dce6940ea642bc77d877938d6296a6d709f9d` |
| 第三方源码 | `9ffb90cecd687349fc098bd1a60cadd585d22c1cf4fb68ab7b26e819ac47b410` |
| appcast.xml | `bbcb4eae498577bd57d6cba7185b0cc089819bcdefd36e8cabde9fec86c919ea` |
| SHA256SUMS.txt | `f63d58234da57e1c6d84dd716de53ef3de7f4bdec1bb7af8e213c4583a598828` |

## 0.5.4 社区版：25/11/2026 发布与更新验证

- 已于 **25/11/2026 12:07:27（Asia/Shanghai；UTC 04:07:27）** 公开发布 v0.5.4 并设为 latest，非草稿、非预发布；版本 **0.5.4 / Build 17**。发行目标为 `ef19815ab66ebbdd276bdd06493c205b216b71ec`，后续文档提交不移动标签。Build 17 高于既有公开版 0.5.2 / Build 12 和本机候选 Build 16。
- 包含此前未单独公开的原生无线发现、应用专用无线后台、V2520 身份兼容、紧凑主窗口、连接后品牌型号及已实测 vivo 桌面导航。实际画面与兼容性边界见 WIRELESS-QA.md、TOOLS-QA.md，不把所有手机、网络或长时间场景记作通过。
- 最终发行目录 `artifacts/Releases/MirrorLink-0.5.4-20261125-035834/`。`package_release.sh --community` 完成 arm64/x86_64 通用构建及固定第三方材料核对；完整 ZIP、更新 ZIP、只读 DMG 内的 200 项应用文件/符号链接与候选一致，严格嵌套 ad-hoc 签名、双语资源、版本及社区渠道检查通过。对应六份上游源码、客户端修改/构建说明、许可和公开校验值通过；整个应用未发现维护者目录路径，DMG 已卸载。
- 发行前核心、128 项会话、89 项设备工具、208 项无线、13 项独立本地 ADB 后台、28 项更新策略和 2632 项本地化断言（494 条双语消息）通过。独立后台检查没有连接真机；这些检查不替代真实画面和更新覆盖安装。
- 更新 ZIP 和 appcast 使用原有钥匙串 Sparkle Ed25519 密钥签名，未导出或轮换私钥。独立可信本地公钥验证版本、Build、固定版本 URL、长度及签名通过；单字节修改清单/ZIP、错误 ZIP 签名及截断清单签名尾部均被拒绝。没有 Developer ID 或 Apple 公证，没有修改系统安全策略。
- 六项发行资产先上传草稿，核对 uploaded 状态、长度及 GitHub SHA-256 与本地一致后公开；只上传完整 ZIP/DMG、更新 ZIP、签名清单、第三方源码和 SHA256SUMS。私人媒体、设备日志、凭据及含本机路径的 RELEASE-MANIFEST 未上传。
- 本机 Build 16 应用及偏好已备份至 `artifacts/Backups/before-release054-build17-20261125/`，备份严格签名通过。原生更新窗口从公开源发现 **0.5.4 (16) → 0.5.4 (17)**，首轮下载一度停滞，已在界面取消并重新检查、确认下载同一版本；第二轮下载、解压后出现“可以开始安装了”，点击“安装并重启应用”后实际完成覆盖与自动重启，没有手动复制候选包替代更新器。
- 更新后 plist 及原生设置均显示 **0.5.4（17）**，严格签名通过；`rsync -rclpn` 只读比较候选与安装包的文件校验值、权限及符号链接无差异。跟随系统语言、全局兼容画质、自动排列、原保存目录、设备选择、更新偏好、一次性窗口迁移标记及全部已知设备身份/独立设置保留；比较排除了 lastSeen 和显示元数据。再次检查明确显示“镜连 0.5.4 是当前的最新版本”。
- 在通过更新器安装的正式版重新打开无线入口，原生 Bonjour 列出既有 V2520，直接连接后实际收到手机当前锁屏画面，标题含 vivo V2520；本轮没有重新扫码、终端辅助连接或解锁操作。此证据只证明正式安装后的既有无线连接与新图像，不算升级后的桌面/应用抽屉控制或首次扫码验收。
- 禁用 curl 用户配置、不携带认证头，匿名完整下载六项公开资产，长度和 SHA-256 全部与可信本地一致；单独下载 canonical latest appcast 为 37,439 字节，与本地签名清单逐字节一致。匿名 API 确认 latest 为非草稿、非预发布的 v0.5.4，标签仍指向上述发行提交。独立公钥验证公开清单、20,838,478 字节更新 ZIP 的版本、Build、固定版本 URL、长度及签名通过，四类篡改拒绝检查通过。私有回读目录为 `work/tmp/public-release-054-20261125-81451-1t2z71g/`。

本轮实际覆盖升级为 Build 16 → 17，未另测公开版 0.5.2 → 0.5.4；Intel/macOS 13 实机、陌生 Mac 首次打开、多台无线同时投屏及长时间稳定性仍未验收。

| 公开资产 | SHA-256 |
| --- | --- |
| 完整 ZIP | `61bc6f144056e4ba13547a6653f2a097d3d4d73a0e90789e97939436bf5990fa` |
| DMG | `6260c86256624c6e118a338115aa605e301ff2c6d71042554b4e18fab1812225` |
| 更新 ZIP | `56cef414dc0534e1529cab95d20de9270d89cca586120b3b28f611bd4ec2fec3` |
| 第三方源码 | `1d8ffcf52f043c5b1c91fb28e3ef46806c56216ff8eaaa1de1183c94b242bef0` |
| appcast.xml | `5df3606e1fc1a90e4c0573f1593a37b004b9f2ed2440c8ab685e44878595fd67` |
| SHA256SUMS.txt | `3e5ce758808f630579dcb96eef22b9a11440d6b1b5d8c756c442e475adf05bb3` |

## 0.5.2 社区版：18/11/2026 回归修复与更新

- 已于 **18/11/2026 15:18:06（Asia/Shanghai；UTC 07:18:06）** 公开发布 v0.5.2，并设为 latest，非草稿、非预发布；版本 **0.5.2 / Build 12**。标签和 Release 目标为 `2cfe1d107e878e7a649b202caadb05e306c5156d`，后续 QA 文档提交不移动标签。
- 本次复验发现并修复了错误气泡关闭动画导致下一操作重新弹出提示的竞态。18 项生产原生接收器检查（含修复前失败/修复后通过的竞态用例）、核心、124 项会话、77 项设备工具、137 项无线、28 项更新策略和 2537 项本地化断言全部通过。Pixel 6 USB 导航、应用抽屉、截图、发送文件、无效 APK 失败恢复和 114.602 秒录像完整解码证据见 TOOLS-QA.md。
- 最终候选目录 `artifacts/Releases/MirrorLink-0.5.2-20261118-070836/`。DMG、完整 ZIP、更新 ZIP 中的 128 项应用文件/符号链接与候选一致，严格嵌套 ad-hoc 签名、双架构、部署目标/动态依赖、对应源码校验通过。上午的 `034914` 候选未用于发行。
- 原有钥匙串 Ed25519 密钥签署更新包及中英 appcast，未导出私钥。六项资产草稿阶段核对 uploaded 状态、长度和 GitHub SHA-256 后公开；只上传完整 DMG/ZIP、第三方源码、更新 ZIP、appcast 和 SHA256SUMS，不上传私人 QA 媒体或日志。本版仍非 Developer ID/Apple 公证版，未更改系统安全策略。
- 公开后禁用 curl 用户配置、无认证头匿名下载全部六项固定版本资产，大小和 SHA-256 与可信本地一致。匿名 latest/API 与标签目标一致；单独下载 latest appcast 为 2106 字节、更新 ZIP 为 20,961,637 字节。独立公钥验签、版本/URL/长度验证以及四类篡改拒绝检查通过。私有回读路径 `work/tmp/public-release-0.5.2-20261118-9135-32yr4u/`。
- `/Applications/MirrorLink.app` 原 0.5.1 及偏好已备份至 `artifacts/Backups/before-0.5.2-20261118/`，更新前确认备份与已安装应用内容相同。原生检查更新显示 0.5.1 → 0.5.2，选择下载后观察到“可以开始安装了”。随后应用完成覆盖重启；安装按钮调用时窗口已发生变化，未将该次未成功返回的 UI 调用记录为点击成功，也没有手动复制应用代替更新器。
- 更新后 plist 与原生设置均为 0.5.2（12），严格签名通过；rsync 只读文件/符号链接比较与最终候选一致。跟随系统语言、兼容画质、自动布局、保存目录、已选设备及全部已知设备偏好保留，排除正常变化的 lastSeen 和更新检查时间。再次检查显示“镜连 0.5.2 是当前的最新版本”。
- 已在正式安装的 0.5.2 再次启动 Pixel 6 USB 投屏并点击 Home，普通操作无自动气泡；原生投屏保持运行。Home 从手机设置返回启动器后仍保留应用列表展开的兼容性现象另记 TOOLS-QA.md，不宣称该手机普通桌面状态已验收。

| 公开资产 | SHA-256 |
| --- | --- |
| 完整 ZIP | `4978e633bd236a6549f79e35c00fb0926f98f2ea079d93557651ca9798442458` |
| DMG | `97469b3edb7b0f2d9f3fee31ce038e1c1873a015d2bfa666bcb7bd67ea3a81cc` |
| 更新 ZIP | `f37e4f32fa33d11309325123b85c51b181caefc0080a8ca8d2c75027f21989ba` |
| 第三方源码 | `d22ef78f50886e2c6991f94d6f834ce11701433b022fc630a3a589265f6da872` |
| appcast.xml | `6647813566228b961ea3b625bae45e4545d46662ffebdc95e0a19b1514e12ba4` |
| SHA256SUMS.txt | `96f927f06c367838387e840e5ecf5f8aa63cd5cf08206e7cf38e8a05bd7fc177` |

本轮结论限于上述检查；未覆盖真实有效 APK 安装、多台同时投屏、无线工具、长文件中途取消、Intel/macOS 13 实机、陌生 Mac 首次打开或网络中断时更新恢复。

## 0.5.1 社区版：18/11/2026 发布与真实应用内升级

- 已于 **18/11/2026 11:18:43（Asia/Shanghai；UTC 03:18:43）** 公开发布 [v0.5.1](https://github.com/zhaozachary1-cpu/MirrorLink/releases/tag/v0.5.1)，设为 latest，非草稿、非预发布；版本 **0.5.1 / Build 11**。发行标签和 Release 目标提交均为 `991a4e4fb3b42c9b85c683e3ffe437ece0425432`。后续验证记录不移动该标签。
- 核心检查、124 项会话模拟、77 项设备工具检查、137 项无线模拟、28 项更新策略检查及 2537 项本地化断言（466 条双语消息）通过。原生界面和单台 USB 证据见 [TOOLS-QA.md](TOOLS-QA.md)。
- 最终候选目录为 `artifacts/Releases/MirrorLink-0.5.1-20261118-030745/`。完整 ZIP、更新 ZIP、只读 DMG 内的 128 项应用文件/符号链接与候选一致，均通过严格嵌套签名。主程序、ADB 和定制 scrcpy 均含 arm64/x86_64；内置窗口辅助 app 独立签名，兼容符号链接保持在包内。定制客户端部署目标 13.0、动态依赖为系统库且无 `_pipe2`；主程序和定制客户端无 `/Users/` 构建路径。
- 配套源码包核对所有锁定源码的 SHA-256，以及本次窗口工具栏源码、补丁、配置和构建脚本与工作区逐字节一致。测试媒体、原始日志、设备标识、个人路径和 RELEASE-MANIFEST 没有作为公开资产上传。
- 更新 ZIP 和含中英说明的 appcast 使用既有 Sparkle Ed25519 钥匙串密钥签署；没有导出或替换私钥。六项资产先上传草稿，核对 uploaded 状态、大小和 GitHub SHA-256 后公开。本版仍为 ad-hoc 免费社区版，没有 Developer ID 签名或 Apple 公证，没有关闭 Gatekeeper 或移除 quarantine。
- 公开后禁用 curl 用户配置、不携带认证头，匿名下载全部六项固定版本资产，长度及 SHA-256 均与可信本地一致。匿名 API 确认 latest 和标签目标；单独下载 `latest/download/appcast.xml` 与本地清单一致。独立验证通过版本 0.5.1 / Build 11、固定版本 URL、2508 字节清单及 20,961,364 字节更新 ZIP；清单/ZIP 单字节篡改、错误 ZIP 签名和截断清单签名尾部全部被拒绝。回读副本保留在忽略的 `work/tmp/public-release-0.5.1-20261118-92491-1mx3ko9/`。

### 本机真实更新流程：0.5.0 / Build 10 → 0.5.1 / Build 11

1. 原应用与偏好备份至 `artifacts/Backups/before-0.5.1-20261118/`，升级前另保存 `preferences-before-sparkle.plist`。候选应用及其投屏会话已退出。
2. 从 `/Applications/MirrorLink.app` 的 0.5.0 点击“检查更新”，Sparkle 显示新版本 0.5.1 和中英说明。点击“安装更新”，下载后重新调出更新窗口显示“可以开始安装了”。
3. 点击“安装并重启应用”，应用自动覆盖并重启；没有手工复制候选应用代替更新器流程。安装后 plist 和原生设置均为 **0.5.1（11）**，严格签名通过，rsync 只读校验文件、符号链接与候选应用一致。
4. 跟随系统语言、低负载兼容画质、自动位置、原保存目录和关闭的自动检查更新保留。偏好比较确认已选设备、已知设备身份和全部设备偏好不变，仅排除正常推进的 lastSeen 与更新检查时间。再次检查更新显示“镜连 0.5.1 是当前的最新版本”。
5. 在已安装新版启动同一已授权 USB 手机，看到六个操作按钮位于真实投屏窗口上方。通过“发送文件”选择 89 字节无敏感文本并直接发送；手机副本与本机 SHA-256 一致。再次打开安装 APK，选择无效测试样本后显示文件名/目标手机，点击取消后六个按钮恢复可用。最终保留普通投屏运行，没有安装真实第三方应用。

| 公开资产 | SHA-256 |
| --- | --- |
| 完整 ZIP | `84f450af12aafed2726a1a2c376a7713f43be4de4dd4a7c517df1f97eea4bc32` |
| DMG | `d609e428ce23ef79e38e86715941320b095cf6a05fb9083f99f8fa1f13f077e9` |
| 更新 ZIP | `6d8417a4ef358fb94edeb819294fe6058da4de4e322b798dedbbaf5d2f2e95bc` |
| 第三方源码 | `1272aa467c3bb322d3747c958c128feccf5afeb5a57f9db4fa5f65a51d54ec3b` |
| appcast.xml | `73cab542d55d911e6b702d800a2b3e028f2a87c45ad50850d55732215fe32b4d` |
| SHA256SUMS.txt | `0a2fb100b58885bbf39779e7c2c6e98ae4acd9aa37cec0a5aac3727dc7b548d3` |

本机真实更新及单台 USB 窗口工具复测已完成。真实 APK 成功安装、多台真机、无线工具、Intel/macOS 13 实机、陌生 Mac 首次安装、更新中断与录制时延后升级仍未验收。

## 0.5.0 社区版：18/11/2026 发布与真实应用内升级

- 已于 **18/11/2026 10:00:20（Asia/Shanghai；UTC 02:00:20）** 公开发布 [v0.5.0](https://github.com/zhaozachary1-cpu/MirrorLink/releases/tag/v0.5.0) 并设为 latest，非草稿、非预发布；版本 **0.5.0 / Build 10**。发行标签及 Release 目标提交均为 `7504aca0d66a396a1d41bae3ee713a450f16c155`；后续补充验证记录不移动该标签。
- 本次核心检查、111 项会话模拟、72 项工具模拟/本地子进程检查、137 项无线模拟、28 项更新策略检查和 2471 项本地化断言全部通过；双语各 451 条。单台 USB 的原生功能、AAC 录像及退出收尾、英文切换和当前限制见 [TOOLS-QA.md](TOOLS-QA.md)。模拟检查不替代多台手机或真实无线验收。
- 最终社区发行目录为 `artifacts/Releases/MirrorLink-0.5.0-20261118-015045/`。完整 ZIP、更新 ZIP、只读 DMG 内的三份应用均通过严格嵌套 ad-hoc 签名，189 项文件/符号链接一致，主程序、ADB 和 scrcpy 均含 arm64/x86_64。6 份第三方源码、8 项许可证及公开哈希核对通过；DMG 已卸载。
- Release 主程序去除调试符号后重新签名；主程序无绝对个人目录路径，整个应用无维护者个人或项目路径。没有混入 QA 媒体、原始日志、凭据、密钥或含本机路径的 `RELEASE-MANIFEST.txt`。
- 原有 Sparkle Ed25519 钥匙串密钥签署更新包和含中英发布说明的清单，未导出或轮换私钥。六项资产在草稿阶段逐一核对 uploaded 状态、大小和 GitHub SHA-256 与本地一致后公开。社区应用没有 Developer ID 签名或 Apple 公证，未更改 Gatekeeper 或移除 quarantine。
- 公开后禁用 curl 用户配置、无认证头匿名下载全部六项固定版本资产，大小与 SHA-256 均与可信本地文件一致。公开 tag ref 直接指向上述发行提交，匿名 API 确认 latest 为 v0.5.0。
- 单独匿名下载 canonical `latest/download/appcast.xml`，2845 字节且与本地最终清单一致；公开更新 ZIP 为 20,481,238 字节。以可信本地应用公钥对下载文件运行独立验证：清单/归档签名、版本 0.5.0 / Build 10、固定版本 URL 和长度通过，清单/归档单字节修改、错误归档签名及截断清单签名尾部均被拒绝。公开回读副本仅保存于忽略的 `work/tmp/public-update-verification-0.5.0.nstHzC/`。

### 本机真实更新流程：0.4.4 / Build 9 → 0.5.0 / Build 10

1. 旧版应用和偏好已备份至 `artifacts/Backups/before-0.5.0-20261117.eyXeow/`；升级前再次验证旧版严格签名、主程序与备份相同，并保存 `preferences-before-sparkle.plist`。所有候选版退出，升级时没有活动投屏或录制。
2. 原生打开 `/Applications/MirrorLink.app`，设置中确认当前 0.4.4（9），点击“检查更新…”。Sparkle 显示当前版本 0.4.4、新版 0.5.0 和本次中英文发布说明。
3. 点击“安装更新”，观察下载完成及“可以开始安装了”，随后点击“安装并重启应用”。应用自动覆盖并重启；没有手动复制新包到 Applications 代替更新器流程。
4. 安装后读取为 0.5.0 / Build 10，严格签名通过，主程序与 Info.plist 均与公开候选逐字节一致；观察到自动重启后的 `/Applications/MirrorLink.app/Contents/MacOS/MirrorLink` 进程及新版原生主窗口。
5. 设置界面确认 0.5.0（10）、自动检查更新关闭、跟随系统语言、低负载兼容画质、自动窗口位置及原保存目录保留。偏好文件比较确认设备选择、已知设备身份/昵称/独立设置及更新偏好未变（排除正常变化的 lastSeen）；已保存 MP4 与反馈 ZIP 仍可读取。
6. 再次点击“检查更新…”显示“您使用的就是最新版！镜连 0.5.0 是当前的最新版本”。升级后从新版原生界面启动同一 USB 手机，收到兼容档 858 × 1920 画面，再正常停止；主窗口留在已连接状态并展开新工具。

| 公开资产 | SHA-256 |
| --- | --- |
| 完整 ZIP | `9c461fb8933297fcf90ba2b3cc938ca541df9fbd8d68f374c43c8ddd21acc730` |
| DMG | `9fd099ed3dc15aa276b6b089dff5b6ff0f63e350becbf9d83b9f4caa7250e27b` |
| 更新 ZIP | `a28b535b0710447f8a73771bb0bf723e4312f1de14d1d8bb7ba5f50d4f144917` |
| 第三方源码 | `b701fca6815237eb262473b1f6005cec2c641de01d4e0267ac55477ae0880c53` |
| appcast.xml | `7b76604616a9c9a25ff8970b297a79860df772353b712e43df9005f7b75958c0` |
| SHA256SUMS.txt | `b3373b8901bad08567fcec29e21a8de90483a8cda72561ca7a810dd2ce80eb40` |

本机真实应用内覆盖更新已验收。陌生 Mac 的首次打开、Intel/macOS 13 硬件、更新中断/断网重试、录制期间延后安装以及多台真机仍未验收；不扩大本次结论。工具链仍出现可选搜索路径与 Intel 兼容库警告，但双架构编译和校验退出码为 0。

## 0.4.4 社区版：17/11/2026 发布与真实应用内升级

- 已于 **17/11/2026 22:01:36（Asia/Shanghai；UTC 14:01:36）** 公开发布 [v0.4.4](https://github.com/zhaozachary1-cpu/MirrorLink/releases/tag/v0.4.4) 并设为 latest，非草稿、非预发布；版本 **0.4.4 / Build 9**。发行标签及 Release 的目标提交均为 `9f03d7a47b3da2966d1671550d386078f146bb1b`；后续验证记录提交不移动该标签。
- 核心、74 项会话模拟、137 项无线模拟、28 项更新策略检查及 1,434 项本地化断言通过。中英文原生窗口切换、重启后偏好持久化、英文排版和无线表单保留等证据见 [LOCALIZATION-QA.md](LOCALIZATION-QA.md)。
- `package_release.sh --community` 生成双架构应用、完整 ZIP/DMG、更新 ZIP 和第三方源码包。完整 ZIP、更新 ZIP 解包及 DMG 只读挂载后的三份应用均通过严格嵌套签名；版本、社区渠道、原有更新公钥、两种语言资源、内嵌说明与发行源码一致。六份第三方源码归档及八项许可清单校验通过，DMG 已卸载。
- 使用原有 Sparkle Ed25519 钥匙串密钥签署更新包与清单，没有导出、替换或轮换私钥。应用为 ad-hoc 社区版，未经 Developer ID 签名或 Apple 公证，没有关闭 Gatekeeper 或移除 quarantine。
- 六项资产先上传草稿；逐一核对 GitHub 返回的 uploaded 状态、长度和 SHA-256 与可信本地结果一致后公开。最终本地产物目录为 `artifacts/Releases/MirrorLink-0.4.4-20261117-135620/`。
- **22:08:04（UTC 14:08:04）** 完成公开下载回读：禁用用户 curl 配置、无认证头匿名下载全部六项固定版本资产，均为 HTTP 200，且与本地文件逐字节一致；公开 SHA256SUMS 中五项文件全部通过。匿名下载 canonical latest appcast 为 16,779 字节，与固定版本清单一致。公开 XML/ZIP 的独立验签、0.4.4 / Build 9、固定版本 URL 与长度核对通过，清单、ZIP、ZIP 签名、截断清单签名尾部四类内存篡改全部被拒绝。匿名回读副本仅保留在忽略的 `work/tmp/public-release-0.4.4.5RDd97/`。

### 本机真实更新流程：0.4.3 / Build 8 → 0.4.4 / Build 9

1. 升级前将已安装旧版及应用偏好备份到 `artifacts/Backups/before-0.4.4-20261117/`，备份应用严格签名与偏好 plist 格式验证通过；确认无活动投屏。
2. 在实际安装于 `/Applications/MirrorLink.app` 的 0.4.3 设置中点击“检查更新…”，原生 Sparkle 窗口显示新版本 0.4.4 与当前版本 0.4.3。
3. 点击“安装更新”，观察下载完成后显示“可以开始安装了”，再点击“安装并重启应用”。应用自动替换并重新启动，未手动复制发行应用来代替更新流程。
4. 新版原生设置显示 **0.4.4（9）** 及顶部“语言 / Language”。原有“低负载兼容”画质、“跟随系统”语言偏好与关闭的“自动检查更新”均保留。
5. 在升级后的应用再次点击“检查更新…”，Sparkle 显示“您使用的就是最新版！镜连 0.4.4 是当前的最新版本”。关闭提示后，自有状态显示没有新版本。
6. 在安装后的正式版选择 English，设置分区、画质说明和已有的“没有新版本”提示即时变为英文；切回“跟随系统”后即时恢复中文。最终保持原有语言、画质和自动检查设置。
7. 安装后的应用通过 `codesign --verify --deep --strict`；版本与 Build 再次读回正确。使用不跟随框架链接的 rsync 校验和只读比较，文件内容、链接及目录结构与正式发行应用一致。签名仍为 ad-hoc。

上述结果补齐了此前未完成的本机 Sparkle 发现、下载、确认安装、覆盖重启、版本提升、设置保留和再次检查无更新流程。该流程在无活动手机的本机环境完成；投屏期间延后安装、断网重试、陌生 Mac 首次安装、Intel 真机和多台真实手机仍未在本轮验收。没有扩大既有画质或无线真机结论。

| 公开资产 | SHA-256 |
| --- | --- |
| 完整 ZIP | `27b628c45560e4438d565df2aa3179dbdeae37a1a91cbfe7de5648be60dacaac` |
| DMG | `2826ad0e89d3276146d4e2ca4ddeb99f228deaed3cff86a3c3d592a2c407ded6` |
| 更新 ZIP | `858be826071cf45261405ac07bc74aff5f966310f487d032612877c941d5ad73` |
| 第三方源码 | `48b907ffd3af452547c25d5cc1398057069e069d70f0cb09e3592d7ada4be7ba` |
| appcast.xml | `5abf96ac4f19e620d7f06bdc396e804c286fd6fa4e7ecf552eebfc3eada7d7f0` |
| SHA256SUMS.txt | `b3f318095e8d58b2240ad4ac66de1e96c98ded307fedfb29bea539a8faedd3bf` |

## 0.4.3 社区版：2026-10-10 发布验证

- 已于 **2026-10-10 15:47:23（Asia/Shanghai；UTC 07:47:23）** 公开发布 [v0.4.3](https://github.com/zhaozachary1-cpu/MirrorLink/releases/tag/v0.4.3) 并设为 latest，非草稿、非预发布；版本 0.4.3 / Build 8。发行标签对应源码 `73ce216fdb0282d951c6fac1b9647d5875969694`。
- 核心、67 项会话、127 项无线模拟、28 项更新策略检查通过。单台 USB 真机原生档 180 秒及两次画质切换的日志/尺寸证据和限制见 [QUALITY-QA.md](QUALITY-QA.md)。本轮未把尺寸不变当成实际画质永不下降的证明。
- `package_release.sh --community` 成功生成双架构应用、完整 ZIP/DMG、更新 ZIP 和第三方对应源码。分享 ZIP/更新 ZIP 解包、DMG 只读挂载后的严格嵌套签名通过；许可、六份源码归档、版本、社区渠道和原有公钥均核对通过；挂载已卸载。
- 打包时发现首次候选 README 与最终说明的两行差异，已重新运行完整打包生成最终候选。正式发布仅使用 `artifacts/Releases/MirrorLink-0.4.3-20261010-073920/`；此包内嵌 README、ZIP 与 DMG 中的 README 与发行提交逐字节一致。
- 原有 Sparkle Ed25519 密钥签署 XML/ZIP，官方验签通过；独立工具核对版本/Build、固定版本 URL、长度，并拒绝清单、ZIP、签名和签名尾部的内存篡改。没有导出/轮换私钥，也没有申请 Developer ID 或 Apple 公证。
- 草稿上传六项资产后逐一比对 GitHub 的上传状态、字节长度及 SHA-256；全部一致后才公开为 latest。未覆盖旧版资产，未上传本机路径清单、设备日志或临时 QA 内容。
- 匿名 HTTPS 读回 latest appcast 与另外五项固定版本资产。首次出现 TLS 超时及更新 ZIP 传输截断，未将 HTTP 200 单独计为完整下载；重新匿名下载后，全部六项文件取得完整结果，公开校验清单与可信本地一致，五项资产哈希及 XML/ZIP 验签、篡改拒绝检查再次通过。
- 匿名 GitHub API 确认 latest 为 v0.4.3，远端标签 SHA 与发行源码一致；README 顶部按钮/备用链接已经指向 v0.4.3 完整包，GitHub README 已回读比对。
- 本机 0.4.2 已备份后手动替换为该已验证社区包，安装后为 0.4.3 / Build 8，严格签名、主二进制/Info.plist 比对与启动进程检查通过。共享 ADB 保留。**此操作不代表 Sparkle 实际覆盖升级验收。**

| 公开资产 | SHA-256 |
| --- | --- |
| 完整 ZIP | `8f38760b1cdd0a0414f0b41aad09389c33a8b2fdf3c4d31ceabad8f1783cb643` |
| DMG | `d04fcbb10bbf1ae37e875deb9f2845917944276bb63ab7e9806ab029e5e353c1` |
| 更新 ZIP | `e0042a00f657b420024c3fa2e60baf8042fbc3cbb175691792daba8a8e4bbfa2` |
| 第三方源码 | `b3d3b94b2433c228676ce2ee0c5b05f79062f9f778dc249cc44c6c2e5e08e88e` |
| appcast.xml | `6add014ddcb89118ab94655fea3405a1cf5ba37e937343c3b5357dad8582138b` |
| SHA256SUMS.txt | `8f296d7d8f51b19b87c6710241adaddc77b901502488105dd9e3eecb922adcb1` |

原生界面工具仍返回 `Sky Computer Use native pipe closed before response`；画质选择器/重新投屏按钮的点击、长期动态清晰度、无线真机、多设备真实画面、Intel/陌生 Mac 及 Sparkle 确认安装/重启仍未完整验收，不以发布成功代替。

## 0.4.2 社区版：2026-10-08 发布验证

- 已于 **2026-10-08 19:51:09（Asia/Shanghai；UTC 11:51:09）** 公开发布 [v0.4.2](https://github.com/zhaozachary1-cpu/MirrorLink/releases/tag/v0.4.2) 并设为 latest，非草稿、非预发布。版本为 0.4.2 / Build 7；发行标签对应源码 `f7aa677f3c3f1ea35c382fddeb005c03468c5fa9`。
- README 在打包前已新增醒目的系统要求、Assets 文件选择表、正常安装与旧版覆盖步骤、Apple 安全提示、Android 调试授权、无线扫码入口和已知验收边界。完整 ZIP、DMG 根目录及应用内嵌 README 与该发行提交逐字节一致。
- 本次重新通过核心检查、40 项会话模拟、127 项无线模拟、28 项更新策略检查。`package_release.sh --community` 完成双架构构建、完整嵌套 ad-hoc 签名与六项发行文件生成；没有使用 Developer ID 或 Apple 公证，没有更改 Gatekeeper/quarantine。
- 分享 ZIP、更新 ZIP 的解压应用通过 `codesign --verify --deep --strict`。DMG 校验和通过，只读挂载后的应用签名与 README 校验通过，测试结束已卸载。
- 社区渠道、版本/Build、原有更新公钥检查通过。六份第三方源码归档的 SHA-256 与固定清单一致，内置运行时通过上游逐字节比对；完整许可声明随包携带。
- `generate_update_feed.sh --community` 使用原有钥匙串账户签署 XML 与更新 ZIP；未导出、替换或轮换私钥。Sparkle 官方验签通过，独立验证工具的清单/ZIP 验签、固定版本 URL、长度以及四项内存篡改拒绝检查均通过。
- 先上传草稿，核对六项资产的 uploaded 状态、长度和 GitHub SHA-256 与本地一致后公开。上传范围仅为完整 ZIP、DMG、更新 ZIP、签名 appcast、第三方源码包和 SHA256SUMS；没有上传含本机路径的 RELEASE-MANIFEST、原始日志、密钥或 QA 副本。
- 发布后禁用用户 curl 配置、使用不带认证头的匿名 HTTPS 请求，从 `latest/download/appcast.xml` 下载清单，并从 `v0.4.2` 固定地址下载其余五项资产，均为 HTTP 200。公开校验清单与可信本地清单一致，五项哈希全部通过；公开下载的 XML/ZIP 再次通过全部独立验签与篡改拒绝检查。
- 匿名 GitHub API 再次确认 latest 为 v0.4.2；远端标签 SHA 与发行源码一致。更新清单为 Build 7，最低 macOS 13.0，更新 ZIP URL 固定到 v0.4.2，旧 v0.3.1 资产未覆盖。

| 公开资产 | SHA-256 |
| --- | --- |
| 完整 ZIP | `98a588f4ab1432d77e4143b24aeeb3259f83c9055e297257bf29e71bdafaf1bd` |
| DMG | `685545e9050d1f13a901fc1fa4c9b817e944a0e2f08f10bd24264bcb63e4dc1e` |
| 更新 ZIP | `18a44a23d51612c5d2f6288ca31a4b7f26488e7519b69d3f868e031efa3e04c0` |
| 第三方源码 | `44c2fdab315fd86b096c190a2ac2a837ec74cc83af6e004ec8c346c551c9fa46` |
| appcast.xml | `79d1a2b9181156b13c4daee268eac7249453a2dd14720974ce5f8bd1543e8e8d` |
| SHA256SUMS.txt | `4a74b8ee53c14ea098db25ad67b71ef3c4d0b19f2c80cf726781cc08bc774182` |

本地发行目录：项目内 `artifacts/Releases/MirrorLink-0.4.2-20261008-114546/`，匿名回读与验证副本只保留在忽略的 work 目录。

### 未完成的验收（不计为通过）

- 本次原生界面工具启动失败，诊断为旧工作区写入根路径含符号链接，工具运行内核退出；未修改 Codex 安全配置或绕过工具限制。未完成 Dock 点击、旧版通过 Sparkle 的实际发现/确认/安装/覆盖/重启和设置保留验收。签名更新源已经上线，但不能宣称实际覆盖升级已验收。
- 没有替换本机已安装应用来冒充自动更新成功。同为 0.4.2 / Build 7 的本地预览版需要时应手动安装社区包，不能期待同 Build 更新提示。
- 无线真机、两台以上真机画面、陌生 Mac 首次打开、Intel 真机、断网重试和投屏时延后安装仍待实测。此前单台 USB 的 75 秒/重启证据见 STABILITY-QA.md，不扩大为所有环境验收。
- 构建仍出现 Command Line Tools 可选搜索路径/Intel 兼容库警告，但构建与签名校验通过；XCTest 的工具链限制未在本轮解决。配套许可材料不等于外部法律审计。

## 历史：0.3.1 社区版验证状态

验证时间：本机 Asia/Shanghai 2026-10-02；对应 UTC 构建日期 2026-10-01。版本：0.3.1 / Build 4。用户已确认免费社区路线，不申请 Developer ID 或 Apple 公证，仍保留原有 Sparkle Ed25519 密钥与双重验签。

### 已通过

- 基础逻辑检查、27 项模拟多设备会话检查、28 项更新策略检查；新增检查覆盖默认更新源、原有公钥、清单签名要求、解包前验签、用户确认与本地预览渠道。模拟会话不代表真机视频验收。
- `package_release.sh --community` 成功调用既有构建入口完成 arm64、x86_64 Release 构建，生成完整 ZIP、DMG、更新专用 ZIP 和对应第三方源码包。
- 封装后的应用及分享 ZIP / 更新 ZIP 解压副本均通过 `codesign --verify --deep --strict`；DMG 校验和通过，只读挂载后的应用校验通过并已卸载。签名是 ad-hoc，不是 Apple 身份认证。
- 源码包中的六份固定版本归档与 `vendor/third-party-sources.tsv` 的 SHA-256 一致；两个架构的六项内置运行时资源与上游官方发行包逐字节一致，ADB 与 Google Platform-Tools 37.0.0 归档一致；八份完整许可/来源文件的哈希在构建与封装时验证通过。
- 独立临时副本的缺少源码包测试被公开发行门禁拒绝；修改临时应用 Info.plist 后严格签名校验失败。原始发行包未改动。
- `--community --notarize`、`--community --sign` 均以退出码 2 拒绝；不带社区参数的正式更新源流程拒绝 ad-hoc 社区包。修复了 `grep -q` 提前退出引发的 SIGPIPE，以及 zsh 对以 `--` 开头错误文案的选项误解析。
- `zsh -n` 与 `git diff --check` 通过。
- 发布者在本机确认钥匙串授权后，`generate_appcast` 成功使用原有密钥签署更新 XML 与 ZIP，Sparkle 官方 `sign_update --verify` 验证通过。未导出或轮换私钥。
- 新增只使用可信本地应用公钥的 `script/verify_update_artifacts.swift`；验证签名后才解析 XML，禁止外部实体与 DTD，核对版本、Build、版本固定的 ZIP URL 和字节数。六项检查通过：清单及 ZIP 验签、URL/长度核对、清单单字节篡改拒绝、ZIP 单字节篡改拒绝、ZIP 签名篡改拒绝、截断的清单签名尾部拒绝。篡改仅发生在内存副本中；这是独立 QA 工具，不替代应用内 Sparkle 安装验收。
- `v0.3.1` 已于 2026-10-02 08:47:02（Asia/Shanghai；UTC 00:47:02）公开发布并设为 latest，发行源码提交为 `079d594dbec4ac515cfd2676bedc1e81beb06c1e`。草稿上传期间核对了完整六项资产的状态、长度和 GitHub 返回的 SHA-256；没有上传含本机绝对路径的 `RELEASE-MANIFEST.txt`。
- 使用不含认证头、禁用用户 curl 配置的匿名 HTTPS 请求，从 latest 地址下载 appcast，并从 `v0.3.1` 固定地址下载其余五项资产，全部返回 HTTP 200。公开 `SHA256SUMS.txt` 与本地产物一致，五项资产逐一校验通过；公开下载的清单和 ZIP 再次通过上述六项验签/篡改检查。匿名 GitHub API 确认 latest 是非草稿、非预发布的 `v0.3.1`。
- 已将本机已安装的 0.3.0 / Build 3 及偏好设置备份到 `~/Library/Application Support/MirrorLink/Backups/Before-0.3.1-update.K6osi7/`；备份应用严格签名校验和偏好 plist 校验通过。确认无 scrcpy 进程后正常终止旧进程，仅将 `MirrorLinkCustomUpdateFeed` 设置为 canonical HTTPS 地址并重新启动旧应用；未手动替换应用，也未修改自动检查选择。旧版与发布版公钥相同。

### 未完成与明确边界

- 已安装 `/Applications/MirrorLink.app` 仍为 0.3.0 / Build 3；备份、更新地址配置与旧版重启已完成，但尚未从旧版真实执行发现更新、下载、确认安装、替换重启、版本提升、设置保留和再次检查无更新的完整验收。没有手动替换旧应用来冒充更新成功。
- 原生界面工具此前选择应用超时；本次正常重启应用及重建工具会话后仍返回 `Sky Computer Use native pipe closed before response`，无法获得更新窗口状态或点击安装。进程存在不等于 UI 验收通过；需用户操作“检查更新…”后补验。断网重试、陌生 Mac 的首次安装、Intel 真机、投屏期间延后安装和多台真机画面均未验收。
- Command Line Tools 的搜索路径与 Intel 兼容库警告仍出现，但两次构建退出码为 0。此前 XCTest 模块缺失问题本轮未解决，未宣称 XCTest 通过。
- 完整来源及许可材料已随包整理，不等于全部第三方依赖已经本机重建或外部法律审计。未进行 Apple 公证，也未更改 Gatekeeper、quarantine 或电脑全局安全设置。

发行目录：`~/Library/Application Support/MirrorLink/Releases/MirrorLink-0.3.1-20261001-160931/`。公开版本：[v0.3.1 Release](https://github.com/zhaozachary1-cpu/MirrorLink/releases/tag/v0.3.1)；以下哈希已与公开下载文件核对一致。

| 产物 | SHA-256 |
| --- | --- |
| 分享 ZIP | `d6586b916e4660344b21f645f1a072e7bbf7bdd8461f244fe0bd6a112f0d73d2` |
| DMG | `8600d1afde111f70cb77ec9d473bd2aee3db01d7546845e953353fd745c4d063` |
| 更新专用 ZIP | `08c52ca2b71aaf3f19a496c73d8e7c81d882941c0df05066c80869c5456293f2` |
| 第三方源码包 | `8b209e37168cf8fd3077e5e8f6ec88adc4173cb9621d0d4ef272ce1fd672f951` |
| 签名 appcast | `4426c0b4c4bcec254f1052b9d5373289857b1842a7144d16a5800f9f7fea9d10` |
| SHA256SUMS.txt | `1a466d9112d2c7cbb54eb55ed01879f64c2b55412cd25bac6e63a74f71bf0980` |

## 历史记录：0.3.0

验证日期：2026-10-01。版本：0.3.0 / Build 3。

## 已确认

- 基础逻辑检查通过；27 项多设备模拟子进程检查通过；18 项更新配置检查通过。模拟子进程不代表真实手机投屏。
- arm64 与 x86_64 Release 构建成功，合并后的应用、ADB、scrcpy 及 Sparkle.framework 均包含双架构。Intel 只完成编译和架构检查，没有 Intel Mac 运行验收。
- Sparkle 固定为 2.10.0；链接使用 `@rpath/Sparkle.framework/Versions/B/Sparkle`，应用包含 `@executable_path/../Frameworks` 搜索路径。
- 应用、嵌入的框架、更新辅助程序及工具按内到外签名；`codesign --verify --deep --strict` 通过。签名是本地 ad-hoc，不是 Developer ID。
- 分享 ZIP 解包后校验通过；更新专用 ZIP 解包后只含应用（没有 Applications 快捷方式），严格签名校验通过。
- DMG 校验和通过；只读挂载后应用严格签名校验通过，随后正常卸载。
- 本机 `/Applications/MirrorLink.app` 已替换为 0.3.0 / Build 3，安装后严格签名校验通过，`open` 启动后可确认对应进程存在。没有改动 UserDefaults 或手机数据。
- 原 0.2.0 保存在 `~/Library/Application Support/MirrorLink/Backups/MirrorLink-0.2.0-before-0.3.0-20261001-1237.app`。
- GitHub 仓库 `zhaozachary1-cpu/MirrorLink` 最初以私有方式创建，主分支 `main`；初次提交 `1bc4761455bd04305fc283f14bb3e0fb2b23f70e` 已推送并核对远端 SHA。现已按用户要求公开，核验见下节。

## 同日补充：现有仓库公开

- 直接修改现有仓库可见性，没有新建仓库；仓库 ID 仍为 `1399877323`，主分支仍为 `main`。
- GitHub 返回 `private=false`、`visibility=public`；不带登录凭据的 API 请求也成功返回相同仓库及公开状态。
- 公开前检查了全部两次提交中的 53 个去重 Git 文件对象；常见凭据特征只命中更新测试中的示例 URL，经复核不是实际凭据。未发现真实密钥或凭据；这不等于完整安全审计。既有作者姓名、邮箱和提交历史随源码公开，未改写历史。
- 此次公开操作只变更仓库可见性与相关文档，不上传安装包、不生成更新源、不替换本机应用。当时项目级许可证待确认；维护者随后已确认采用 Apache-2.0，后续变更见下节，不以公开状态代替许可证。

## 同日补充：确认 Apache-2.0 与随包许可声明

- 维护者确认 MirrorLink 自有代码和文档采用 Apache-2.0；新增根目录 `LICENSE`、`NOTICE`、`THIRD_PARTY_NOTICES.md`，并同步更新 README、发行说明与项目协作约定。第三方组件保留各自许可证。
- `LICENSE` 与从 Apache 官方获取的标准文本逐字节一致，SHA-256 为 `cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30`；scrcpy 原有包含上游版权信息的许可文件没有被替换。
- 验证命令：`./script/build_and_run.sh --debug --verify --no-launch --output-dir "$HOME/Library/Application Support/MirrorLink/Builds/License-Verification"`。SwiftPM 可执行产品 `MirrorLink` 的 arm64、x86_64 Debug 构建成功；许可文件在签名前装入应用包。
- 验证产物为 `~/Library/Application Support/MirrorLink/Builds/License-Verification/MirrorLink-20261001-130729.app`。五份随包许可文件均非空、与构建输入逐字节相同；两个架构的 scrcpy 上游许可文件也一致。暂存包与最终验证包的 `codesign --verify --deep --strict` 均通过，仍仅为 ad-hoc 签名。
- `git diff --check`、新增文本空白检查、`zsh -n script/build_and_run.sh`、基础逻辑检查、27 项模拟多设备检查与 18 项更新配置检查通过。
- 额外尝试 `swift test --scratch-path .build-mirrorlink-arm64 --triple arm64-apple-macos13 --filter MirrorLinkAppTests`，因 `unable to resolve module dependency: 'XCTest'` 失败。本机选中的工具链是 Command Line Tools，未安装 `/Applications/Xcode.app`；没有把独立脚本检查视为 XCTest 已通过。双架构构建同时出现 Command Line Tools 搜索路径及 Intel 兼容库警告，构建退出码仍为 0；没有做 Intel Mac 实际运行验收。
- 本次不变更版本号，不启动或替换本机已安装应用，不重新生成发行 ZIP/DMG，不发布 Release 或更新源。下节旧发行产物的哈希保持原样；本次 Debug 验证不替代原生 UI、真机投屏、正式签名公证或线上更新验收。

## 发行产物证据

发行目录：`~/Library/Application Support/MirrorLink/Releases/MirrorLink-0.3.0-20261001-122540/`。清单 `RELEASE-MANIFEST.txt` 记录 `signing=local-adhoc` 和 `notarized=no`。

| 产物 | SHA-256 |
| --- | --- |
| 分享 ZIP | `38858e0c7015ae350935bff5019898f17fbd8d68ee8a0e406c7f39f3690c9d7e` |
| DMG | `94aeefeff639b3ba11600b763b627a5a307c5327212a9c3f9ac33d3e37eb8d27` |
| 更新专用 ZIP | `ad217be5ba3c5a7c809892d7927cfb3df09d9f8b2a1e7adf010eaf3f8bbcced7` |

## 未完成与阻塞

1. **Developer ID / Apple 公证**：`security find-identity -v -p codesigning` 返回 `0 valid identities found`。没有发起 Apple 公证，也没有 Gatekeeper 正式发行接受证据。必须先由发布者在本机配置证书、对应私钥和 notarytool 钥匙串配置。
2. **更新源签名**：以保留域名 `https://updates.example.invalid/mirrorlink/0.3.0/` 进行本地生成测试，没有上传或部署。公钥匹配检查通过后，`generate_appcast` 停在 `SecItemCopyMatching`；系统 SecurityAgent 正在等待钥匙串授权。未绕过授权或导出私钥，已终止本次测试进程。因此不能声称 XML/更新包签名验签或篡改拒绝测试通过。
3. **原生界面验收**：原生 UI 检查工具返回 `Sky Computer Use native pipe closed before response`。只能确认安装版本、签名和运行进程，不能据此声称三个更新入口的交互已验收。
4. **线上更新与真机回归**：尚无公开 HTTPS 更新源，也未完成较低版本发现更新、断网重试、投屏时延后、替换重启、版本提升和设置保留的端到端测试。本次没有两台以上真实手机画面验收。
5. **第三方二进制许可核对**：项目 Apache-2.0 已确认，但当前 ADB 对应的完整上游许可/NOTICE 及 scrcpy 链接库的构建、传递依赖许可义务尚未核对齐全。现状与公开二进制发行前待办见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)，不以新增项目许可证或随包文件校验代替该审查。

## 本次修正

- 构建依赖中嵌套 `.xpc/.app` 受到同步目录 FinderInfo 元数据影响；只对本次新构建暂存的 Sparkle.framework 去掉 `com.apple.FinderInfo`，没有删除 quarantine/provenance 或更改 Gatekeeper。
- 修正 framework 的 `lipo -verify_arch` 调用，分别检查两个架构。
- 公证脚本即使提交命令失败也会保留 JSON；有提交 ID 时尝试获取 Apple 日志，非 Accepted 状态始终停止发布。该异常分支不代表完成了真实 Apple 公证测试。
- 更新源脚本在访问私钥前提示发布者在本机处理钥匙串授权。

## 复验入口

```zsh
./script/run_core_checks.sh
./script/run_session_checks.sh
./script/run_update_checks.sh
./script/package_release.sh
```

正式发布条件与人工授权步骤见 [UPDATES.md](UPDATES.md)。不得将源码推送、结构检查或 ad-hoc 完整性校验替代正式签名公证和真实更新验收。
