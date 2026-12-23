# HyperOS 通话辅助（Cross-SIM IWLAN）解锁

[![License: Fuck Anthropic](https://img.shields.io/badge/License-Fuck%20Anthropic-red)](Fuck%20Anthropic%20LICENSE)

让小米 HyperOS 国行机在**没有 Wi-Fi** 时，SIM2 的 VoWiFi 借 SIM1 的移动数据注册上线（通话辅助 / 备用通话 / Backup Calling / C_IWLAN）。无需 root。

> Xiaomi HyperOS cross-SIM backup calling without root: make SIM2 VoWiFi register over SIM1 mobile data when no Wi-Fi is available. Fixes `cross_sim_calling_enabled` not being written by Xiaomi's call-assistance toggle, CarrierConfig cross-sim keys, and Qualcomm `cmd phone ciwlan enable`. Tested with ESTKme Max+ eUICC + Tello eSIM on Xiaomi 17 (China ROM). Keywords: HyperOS, Xiaomi, VoWiFi, Wi-Fi Calling, backup calling, cross-SIM, IWLAN, C_IWLAN, eSIM, eUICC, Tello, Pixel IMS, Shizuku, CarrierConfig.

## 实测操作环境

- **手机**：小米 17 标准版，国行版（无内置 eSIM 硬件），HyperOS，高通平台，未 root、未解锁 bootloader。IMS 服务为高通 `org.codeaurora.ims`。
- **SIM1（slot 0，subId=1）**：中国移动实体卡，默认数据卡，5G NR SA 在网，开启「智能双卡」。
- **SIM2（slot 1，subId=5）**：ESTKme Max+ 物理 eUICC 适配卡（双 Thales EID，SGP.22 2.3.0），Tello eSIM 写在 SE 1，经 EasyEUICC 写入。Tello 为美国 T-Mobile MVNO，$5/月套餐（无数据、300 分钟、无限短信），数据漫游关闭，靠 VoWiFi 收发。HyperOS 隐藏了该卡的 WLAN 通话开关，拨 `*#*#869434#*#*` 关闭 VoWiFi 运营商检查后出现。
- **电脑**：Windows 10，Android platform-tools（adb），USB 调试连接手机；所有 .bat 脚本为纯 ASCII（中文编码脚本在该机 cmd 下会乱码）。
- **手机端工具**：Shizuku（已启动并授权）+ Pixel IMS（SIM2 开「启用备用通话」）；Termux 仅用于前期 ping 诊断，非必需。
- **网络状态（验证时）**：Wi-Fi 关闭、VPN 关闭，SIM1 移动数据正常；SIM2 无蜂窝服务（WWAN 注册被拒），仅靠跨卡 IWLAN 注册。
- **验证结果**：2026-12-21 19:41（UTC+8）`cmd phone ciwlan enable -s 1` 后约 20 秒，`dumpsys connectivity` 出现 `MOBILE[IWLAN] CONNECTED extra: ims`（subId=5，T-Mobile IPv6 地址），SIM2 显示 WLAN 通话，可收发短信。

## 为什么默认不生效

三层开关缺一不可，而 HyperOS 只暴露了其中一层：

1. **CarrierConfig**：`carrier_cross_sim_ims_available_bool` 和 `enable_cross_sim_calling_on_opportunistic_data_bool` 在 SIM2 上默认为 `false`。小米的「通话辅助」开关不改这两个值。
2. **siminfo 原生字段**：Android 的 `cross_sim_calling_enabled`（`dumpsys isub` 里显示为 `crossSimCallingEnabled`）。小米的「通话辅助」开关只写自家的 `cross_sim_call_*` 全局键，**不写这个原生字段**，且 `com.android.phone` 在每次 SIM 重载时把它写回 0。
3. **高通 C_IWLAN 触发**：IMS 是高通的 `org.codeaurora.ims`，不是 AOSP 的 ImsManager 路径。即使前两层都打开，系统也不会自动发起跨卡 IWLAN，必须用高通的 shell 命令显式开启。

## 方法

### 前置

- 电脑装 Android platform-tools（adb），手机开 USB 调试并连接。
- 手机装 [Shizuku](https://github.com/RikkaApps/Shizuku/releases) 和 [Pixel IMS](https://github.com/kyujin-cho/pixel-volte-patch/releases)，Shizuku 启动并授权 Pixel IMS。
- SIM2 已能正常 VoWiFi 注册（有 Wi-Fi 时在线）；如开关被隐藏，拨号盘输入 `*#*#869434#*#*` 关闭 VoWiFi 运营商检查（提示 carrier check disabled 为正确状态）。
- 设置里打开「智能双卡」和 SIM2 的「通话辅助」「WLAN 通话」。

### 第一步：打开 CarrierConfig（Pixel IMS）

Pixel IMS 里选 SIM2，打开「启用备用通话」（Enable backup calling）。这会写入非持久化 override（`persistent=false`），**重启后失效，需重开一次**。

验证：`adb shell dumpsys carrier_config` 里 SIM2 的 override 应包含两个 cross-sim 键均为 `true`。

### 第二步：写 siminfo 原生字段（xsim.jar）

`xsim.jar` 是个 dex 小工具（预编译版见本仓库 Releases，也可用 `build.sh` 自行构建），通过 `app_process` 以 shell 身份运行，反射调用 isub binder 的 `setSubscriptionProperty`，写入：

- `cross_sim_calling_enabled = 1`
- `wfc_ims_enabled = 1`
- `wfc_ims_mode = 2`（Wi-Fi 优先）
- `wfc_ims_roaming_enabled = 1`

```bat
adb push xsim.jar /data/local/tmp/xsim.jar
adb shell CLASSPATH=/data/local/tmp/xsim.jar app_process / Main 5
```

参数 `5` 是 SIM2 的 subId，用 `adb shell dumpsys isub` 查自己手机的值（看 slot 1 对应的 subId）。

注意：`ImsMmTelManager.setCrossSimCallingEnabled()` 在 `app_process` 环境下会 NPE（TelephonyServiceManager 未初始化），所以直接调 isub binder 绕过。

### 第三步：触发 C_IWLAN（关键）

关掉 Wi-Fi，然后：

```bat
adb shell cmd phone ciwlan enable -s 1
```

`-s 1` 是 SIM2 的 slot 号（slot 从 0 开始）。这条命令同时会把 `cross_sim_calling_enabled` 同步写为 1。

等约 20 秒验证：

```bat
adb shell dumpsys connectivity | findstr /i "IWLAN"
```

出现 `MOBILE[IWLAN] CONNECTED extra: ims` 且 subId 为 SIM2，即成功。手机上 SIM2 应显示 WLAN 通话。

## 一键恢复

重启或 SIM 重载后设置可能丢失。`scripts/restore.bat`（Windows）/ `scripts/restore.sh`（macOS/Linux）把第二、三步合成一次双击；若仍无 IWLAN，先在 Pixel IMS 里把 SIM2 备用通话关开一次（重写第一步），再跑 restore。

```bat
scripts\restore.bat [SUB_ID] [SLOT_ID]
```
```sh
./scripts/restore.sh [SUB_ID] [SLOT_ID]
```

### 让它重启后自动恢复（接近固定）

CarrierConfig override 的 persistent 标志只给系统应用，shell 权限写不进去（`cmd phone cc set-value` 直接 Permission denied），不 root 无法真正写死。能做的是自动重应用：

1. Pixel IMS 里打开「Re-apply settings automatically when Android forgets them」（默认开，在每个 SIM 的设置页）。Shizuku 运行后它会自动把备用通话等开关重新应用。注意：旧版本改的开关不被记住，要把开关再拨动一次才会被保存。
2. Shizuku 设置里开「开机自启」（需先完成无线调试配对），否则重启后还得手动启动 Shizuku。
3. Shizuku 和 Pixel IMS 都设为电池「无限制」，并在最近任务里锁定，避免 HyperOS 杀后台。

2026-12-23 实测：无 Wi-Fi 时 VoWiFi 掉线，restore 脚本已重建 IWLAN（`MOBILE[IWLAN] CONNECTED`）但电话服务仍未注册，原因是 Pixel IMS 的「备用通话」被自动关掉了；重新打开后恢复。所以掉线时先查这个开关，再跑 restore。

## 原理与代码

- `src/Main.java`：xsim.jar 源码（Fuck Anthropic License）。核心就是反射拿到 `isub` binder，调用 `setSubscriptionProperty`。
- `build.sh`：用 JDK 17 + android.jar + d8 重新构建 xsim.jar。
- `cmd phone ciwlan` 是高通 QTI 在 Telephony 里加的 shell 命令（`svc ciwlan enable/disable [-s SLOT_ID]` 等价），用于 ADB 开关 C_IWLAN。

## 注意

- 无需 root，但改的是系统电话设置，风险自负。
- CarrierConfig override 非持久化；`cross_sim_calling_enabled` 可能被 `com.android.phone` 在 SIM 重载时写回 0。失效时按一键恢复重跑。
- 借用的是 SIM1 的数据流量，VoWiFi 本身流量很小。
- 本方法只解决「无 Wi-Fi 时借另一张卡数据注册」；SIM2 本身的 VoWiFi 必须先能在 Wi-Fi 下正常注册。

## License

Fuck Anthropic License
