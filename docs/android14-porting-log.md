# OPPO Find 7 Android 14 适配日志

## 目标

为当前连接的 OPPO Find7s（PCB 22，Snapdragon 801，合并存储分区）适配
LineageOS 21 / Android 14。最终完成条件不是“能够开机”，而是本文验收矩阵中的
基本功能全部经过实机验证并正常运行。

本文是唯一续工入口。每个阶段都记录事实、命令结果、产物、风险、回退点和下一步。

## 安全边界与回退基线

- 当前稳定回退系统：LineageOS 18.1 / Android 11，已实机验证。
- 当前设备默认 DPI：560；底部电容键为多任务、Home、返回。该值与按键顺序均已
  从当前实机读取，不再沿用早先的估计值。
- 当前分区：合并存储布局，`system` 为 2,038,431,744 字节，`userdata`
  位于 p28；不自动修复或重写 GPT。
- TWRP：3.2.1-0，保持为救援入口。
- GPT 与关键分区备份：`backups/find7-gpt-20260720`、
  `backups/find7-critical-20260720`。
- Android 11 回退包：`artifacts/lineage-18.1-20260720-find7-v2`。
- Android 14 首次刷写前必须再次确认电量、USB 稳定、ZIP 哈希、boot/system
  尺寸和 updater 写入范围。
- 在 Android 14 达到可恢复启动前，不覆盖 TWRP、基带、TrustZone 或 GPT。

## 基本功能验收矩阵

以下项目必须以实机结果为准。仅编译成功、服务存在或日志没有报错，不能替代功能测试。

| 类别 | 验收项目 | 状态 |
| --- | --- | --- |
| 启动与安全 | 冷启动、连续重启、ADB、SELinux Enforcing、无关键服务崩溃循环 | 未开始 |
| 显示与输入 | 1440x2560 显示、560 DPI、亮度、旋转、触摸、电容三键、休眠唤醒 | 未开始 |
| 存储 | `/data`、内部存储、MTP、剩余空间、重启后数据保持 | 未开始 |
| 无线网络 | Wi-Fi 扫描、连接、DHCP、互联网、休眠后恢复、热点 | 未开始 |
| 蓝牙 | 开关、扫描、配对、音频或文件传输 | 未开始 |
| 蜂窝通信 | SIM、基带、信号、通话、短信、移动数据、IMEI 保持 | 未开始 |
| 音频 | 扬声器、听筒、麦克风、有线耳机、音量键、通话音频 | 未开始 |
| 相机与媒体 | 前后相机、拍照、录像、闪光灯、视频播放、硬件编解码 | 未开始 |
| 定位与传感器 | GPS 定位、加速度、陀螺仪、距离、光线、指南针 | 未开始 |
| 其他硬件 | 充电、电量、振动、通知灯、NFC、USB、手电筒 | 未开始 |
| 稳定性 | 待机、温控策略、内存/ZRAM、应用安装、多任务、至少一次长时运行 | 未开始 |

说明：旧 3.4 内核不具备现代设备的原生 FBE 路径。数据加密若无法在不破坏稳定性
的前提下实现，将被视为未完成项，而不是从目标中删除。

## 阶段记录

### 2026-07-20 01:31 +08:00：建立 Android 11 回退基线

- Android 11 v2 已无清数据刷入并完成两次启动验证。
- `ro.oppo.device=find7s`，`ro.sf.lcd_density=560`，SELinux Enforcing。
- LiveDisplay 四个 HIDL 实例正常注册，SystemUI 无 fatal。
- 记录：`outputs/flash-20260720-v2/validation.md`。
- 结论：后续 Android 14 失败时有已验证的恢复包和分区备份。

### 2026-07-20 02:00 +08:00：审阅用户指定的 XDA 参考方案

参考 1：Samsung Galaxy S5 `klte` 的 Android 14 / LineageOS 21：

- 线程：https://xdaforums.com/t/unofficial-lineageos-21-0-android-14.4649772/
- 同为 Snapdragon 801 / 32 位 ARM / Linux 3.4 代际。
- 主要平台来源为 `LineageOS-UL`，内核来源为
  `samsung-msm8974/kernel_samsung_msm8974`。
- 线程记录了 Android 14 QPR2 对旧内核设备的启动破坏；后续版本合并 QPR2、
  2024-04 安全补丁并恢复运行，说明必须使用 UL 平台改造，不能直接把 Android 11
  设备树放进标准 LineageOS 21。
- 该方案曾达到 SELinux Enforcing，可作为安全策略和 eBPF 回移参考。

参考 2：OnePlus One `bacon` 的 Android 14 / LineageOS 21：

- 线程：https://xdaforums.com/t/discontinued-rom-14-unofficial-bacon-lineageos-21-for-the-oneplus-one.4655957/
- 与 Find7 共享 OPPO `msm8974-common` 祖先，参考价值最高。
- 源码链接：
  - `https://github.com/rik0612c/android_device_oneplus_bacon`
  - `https://github.com/rik0612c/android_device_oppo_msm8974-common`
  - `https://github.com/rik0612c/android_device_oppo_common`
  - `https://github.com/rik0612c/android_kernel_oppo_msm8974`
  - `https://github.com/LineageOS-UL`
- 旧构建要求 system 至少 1500 MiB；本机 1.9 GiB system 已满足，无需改 GPT。
- 旧构建已知缺陷：LiveDisplay、SELinux permissive、内置相机、硬件加密；论坛还
  指出缺少 eBPF 的安全风险。不能直接把该 ROM 当作完成方案。
- 线程中针对 Find7 的回复确认：两者共用 common tree，但分区和 kernel defconfig
  不同；本机已经是合并存储布局，因此分区差异可在现有 Find7 树中解决。
- 论坛给出的 3.4 内核 eBPF 参考范围位于
  `acroreiser/kernel_samsung_msm8974`，从提交
  `3429d8148f4c5c9f2ac2da9ebf4054142413e118` 到
  `c6fec90d10e1aafba986df8251789e75d52ef17f`。需审计后移植，不能盲目 cherry-pick。

初步结论：以 `rik0612c` 的 OPPO common/device/kernel 差异为硬件起点，以当前
`LineageOS-UL` 平台和 Samsung msm8974 的 QPR2/eBPF/SELinux 改造为现代化来源，
再合并本项目已经验证的 Find7 分区、DPI、按键、ZRAM 和 LiveDisplay 修复。

### 2026-07-20：确认显示密度与电容键基线

- 实机 `adb shell wm density` 仅返回 `Physical density: 560`，没有 Override
  density；`settings` 中也没有 `display_density_forced` 用户覆盖。
- `adb shell getprop ro.sf.lcd_density` 返回 `560`。因此 Android 14 默认值固定为
  **560 DPI**，不是此前讨论过的 320 DPI。
- 实机使用 `/system/usr/keylayout/synaptics-rmi-ts.kl`，映射为：
  `key 139 APP_SWITCH VIRTUAL`、`key 172 HOME VIRTUAL`、
  `key 158 BACK VIRTUAL`。
- Android 14 设备树必须同时保留上述属性和 keylayout 文件；首启后再用
  `wm density`、`getprop ro.sf.lcd_density` 与三枚实体键逐一验证。

### 2026-07-20 07:12 +08:00：构建机与独立工作区审计

- 远端仍使用 `find7-builder`；容器实际配额为 32 CPU、60 GiB RAM，不按宿主机
  显示的 192 CPU / 377 GiB 估算并行度。
- `/dev/md127` 为 400 GiB XFS。Android 11 工程和产物保留不动；建立
  `/root/autodl-tmp/find7-android14` 后尚余约 226--228 GiB。
- Android 14 工作区包含 `src`、`out`、`ccache`、`tmp`、`logs`、`run`、
  `manifests`、`references`、`patches` 和 `backups`，不与 Android 11 共用输出目录。
- 清理了此前由本项目遗留、已运行约八小时的 TUNA `repo` 测试进程和临时目录；
  未终止其他用户进程。
- 工具基线：Ubuntu 22.04、Git 2.34.1、Git LFS 3.0.2、Python 3.10、
  ccache 4.5.1、repo 2.65。Android 构建使用源码自带 JDK。
- 同步策略：AOSP 优先 USTC、普通 LineageOS 优先 BFSU、`LineageOS-UL` 和
  `rik0612c` 等 GitHub 仓库使用 `/etc/network_turbo` 的 GitHub 代理；失败时回退
  官方远端。初始 sync 固定 `-j4`，ccache 上限 20 GiB。

### 2026-07-20 07:40 +08:00：固定 Android 14 参考源码

平台基线：

- `LineageOS-UL/android` `lineage-21.0`：
  `a156f53737d9a413581b125ad81a0d9d62f50036`。
- 其 manifest 基于 AOSP `android-14.0.0_r67`，通过 `losul.xml` 替换 ART、
  Bionic、framework、Bluetooth、Connectivity、QCOM msm8974 HAL、BPF、netd、
  sepolicy 等旧设备关键组件；不能换回普通 LineageOS 21 manifest。

OPPO/Find7 硬件基线：

- Find7 device：LineageOS `lineage-18.1`，`3b604051092ab36919ba516c761802aebf098663`。
- msm8974-common：rik `lineage-21`，`fb0542b7520a09aaa3b7c3562b5a7bc38e9868d3`。
- OPPO common：rik `lineage-20`，`89826846e2765478cd35508c6ae0d5d50a24424b`。
- OPPO kernel：rik `lineage-20`，`8c9b2fdcde89f0c73e173819a413c1cd18ea8b8d`。
- Sony TimeKeep：LineageOS `lineage-21`，`11c1535c71b97f0ab833e215a8121ed107235010`。
- OPPO blobs：TheMuppets `lineage-18.1`，
  `dd9a32d6eff750c292fdddc0a3cfba272b7fbf9c`。

`rik0612c` 的 msm8974-common 从当前 Android 11 common HEAD 线性增加 58 个提交，
覆盖 Android U 构建、旧 APEX/VINTF、HAL1 相机、Aperture、音频、GPS、蓝牙、
低内存和图形兼容，选作首轮 common tree。Find7 专属树继续使用已验证基线加补丁。

### 2026-07-20 08:00 +08:00：审计 S5 eBPF 与旧内核边界

- 论坛所述 eBPF 范围并非少量修复：从 `3429d814...` 到 `c6fec90d...` 共
  **515 个提交**，累计修改 158 个文件，约 20,688 行新增、2,390 行删除。
- 该范围同时回移 eBPF verifier/maps、ARM JIT、perf、SELinux BPF hooks、cgroup2
  兼容及 netfilter，不能在 OPPO 内核上一次性盲目 cherry-pick。
- S5 `lineage-21` device tree 自身仍设置 `ro.kernel.ebpf.supported=false`，并关闭
  tethering BPF offload。这证明 UL 可先以兼容模式启动 Android 14；完整 eBPF
  安全回移仍需单独编译、启动和网络回归。
- rik OPPO 内核包含 Android 12/13 所需的 random、binder、SELinux 和构建修复，
  但没有 `CONFIG_BPF`；首轮先以它建立可启动硬件基线，eBPF 不视为已解决。

### 2026-07-20 08:20 +08:00：建立可复现同步与补丁链

- 本地工程新增 `android14/remote` 与 `android14/patches`；远端部署到
  `/root/autodl-tmp/find7-android14`，本地/远端 SHA-256 已核对一致。
- `find7-a14.xml` 固定上述六个硬件仓库提交；基础 UL manifest HEAD 发生漂移时
  同步脚本会中止，要求重新审计。
- Find7 设备补丁已在 `3b604051` detached worktree 中按真实顺序应用通过：
  合并分区、1.9 GiB system、560 DPI、三键、ZRAM、LiveDisplay ODM manifest、
  Android 14 音频/蓝牙/RIL/libbase 兼容和 1440x2560 启动画布。
- GPT 记录确认合并布局 p28 为 27,516,108,800 字节；Android 14 BoardConfig 已改为
  该精确值，并从系统及 recovery fstab 删除 `encryptable=footer,length=-16384`。
  这是移除已被 Android 13+ 删除的 FDE 路径，不代表现代 FBE 已实现。
- 原 Android 11 内核 ZRAM 补丁因 rik defconfig 多出 `CONFIG_LOCALVERSION` 而不能
  直接应用；已制作 `kernel-find7-zram-rik-lineage20.patch`，并验证最终启用
  `CONFIG_SWAP`、`CONFIG_ZSMALLOC`、`CONFIG_ZRAM`、`CONFIG_ZRAM_LZ4_COMPRESS`。
- UL 仍提供 `vendor.lineage.livedisplay@2.0-service-sysfs`，因此增加 common tree
  服务包补丁，与 Find7 ODM manifest 成套恢复；不能只声明 VINTF 实例。
- 首次同步在四个 Chromium WebView 架构的 Git LFS smudge 阶段停住：LineageOS
  LFS API 可达，但远端构建机无法从 Cloudflare R2 下载对象。已改为 sync 全程
  `GIT_LFS_SKIP_SMUDGE=1`，只补构建所需 ARM APK。
- ARM WebView 对象已从本地下载到
  `work/lfs/7b35eee0823ddf68cf758d903aee724de4ab1326f458e283612caa682d496f7b`，
  大小 95,283,023 字节且 SHA-256 与 LFS OID 相同；远端标准 LFS object 路径也已
  复核。同步结束时脚本会执行 `git lfs checkout` 并再次校验。
- 同步任务 PID `365321` 已于 09:17:50 +08:00 正常退出（exit 0），日志为
  `/root/autodl-tmp/find7-android14/logs/sync-20260720-084016.log`。源码占用
  117 GiB，完成时磁盘尚余 109 GiB，cgroup 无 OOM。
- 已生成锁定 manifest：
  `/root/autodl-tmp/find7-android14/manifests/lineage-21-find7-20260720-091744.xml`，
  SHA-256 为 `f52fcdced1ea399e8319556c38bdedf1948fd490183c13cb2ebf1524c9095e08`。
- 初次尝试发现 TimeKeep 已由基础 manifest 声明；已将 local manifest 从重复
  `project` 改为固定提交的 `extend-project`，第二次同步已通过 manifest 校验。
- Android 14 补丁目录现为自包含的 14 个补丁，覆盖 Find7 device、OPPO common、
  kernel 和 framework Wi-Fi。状态文件除仓库内容哈希外还逐项记录补丁名与
  SHA-256；新增补丁时只允许在旧状态中的仓库哈希仍完全匹配时向前迁移。

### 2026-07-20 09:17 +08:00：完成源码同步与补丁落地

- `repo sync` 完整成功；四个 WebView 架构继续跳过 LFS smudge，实际构建所需的
  ARM `webview.apk` 已校验为 95,283,023 字节，OID/SHA-256 均为
  `7b35eee0823ddf68cf758d903aee724de4ab1326f458e283612caa682d496f7b`。
- 14 个补丁已在实际同步源码上应用，重复执行应用器返回
  `ALREADY patch set state matches`。当前总补丁集哈希为
  `e8a085a5eb9c0f353ecfb261f9e49f1fcc778e8012baa8985606f5ccdc0811dd`。
- `ro.sf.lcd_density` 由 Find7 init 对 `find7`、`find7s` 两个变体均覆盖为实机读取的
  `560`；keylayout 保持 `APP_SWITCH`、`HOME`、`BACK`，未改回 320 DPI。
- 构建脚本固定使用 `lineage_find7-ap2a-userdebug`。Android 14 QPR2 的 lunch 格式
  必须含 release 段；源码 `vendor/lineage/vars/aosp_target_release` 明确为 `ap2a`。

### 2026-07-20 10:09--10:43 +08:00：通过 Android 14 构建预检查

按首次失败顺序修复并记录如下：

1. `libwifi-hal-qcom` 缺少 32 位 vendor variant。UL framework 回退到旧 Make
   中间产物，但 A14 Qualcomm WLAN 已迁移到 Soong；新增
   `frameworks-wifi-qcom-soong.patch`，让 `libwifi-hal` 继承
   `hardware/qcom/wlan/legacy` 的 Soong defaults，并移除冲突的旧 qcom prebuilt。
2. Soong 拒绝新插件 `soong-oppo-msm8974-plugins`。该插件只为 msm8974 init 静态库
   注入设备实现；按 `build/make/Changes.md` 精确加入
   `BUILD_BROKEN_PLUGIN_VALIDATION := soong-oppo-msm8974-plugins`，没有全局放开校验。
3. 产品最初报告 14 个不存在的模块。rik common 顶层 `Android.mk` 只允许
   `bacon`，导致 Find7 的 lights、camera、GPS、音频 shim、init 和 Wi-Fi overlay
   均未参与 Make；守卫扩展为 `bacon find7` 后只剩 3 个已退役平台服务。
4. 参照 S5 的 LineageOS 21 common tree，将 ClearKey 从 HIDL 1.4 改为 AIDL
   `android.hardware.drm-service.clearkey`，USB 从已删除的 1.0 basic 改为
   `android.hardware.usb@1.3-service.basic`，并移除平台已不再提供的独立 Lineage
   Trust HAL。ClearKey 和 USB 服务均自带 VINTF fragment。

最终命令 `FIND7_A14_BUILD_TARGET=nothing FIND7_A14_BUILD_JOBS=16
/root/autodl-tmp/find7-android14/start-build.sh` 正常退出（exit 0），日志为
`/root/autodl-tmp/find7-android14/logs/build-nothing-20260720-104031.log`，耗时
2 分 33 秒。此结果确认 AP2A 产品配置、Soong 图、legacy Make 模块和 packaging
规则均可生成，但尚未证明所有 C/C++/Java 模块及镜像能完整编译。

预检查后空间状态：源码 117 GiB、`out` 5.8 GiB、ccache 1.2 MiB，400 GiB 数据盘
已用 297 GiB、剩余 104 GiB。完整构建继续使用 `-j16` 和 20 GiB ccache 上限，
每轮错误后检查磁盘，不删除 Android 11 回退工程。

### 2026-07-20 11:02 +08:00：修复首轮完整编译的 Lineage SDK API 错误

- 首轮 `bacon` 到 35,591 / 135,031（26%）时停止；日志：
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-104530.log`。
- 唯一错误位于 `lineage-sdk` 的 `UserContentObserver`：UL 当前 SDK 仍实现
  `onBeforeUserSwitching(int, IRemoteCallback)`，而 AP2A framework 的
  `IUserSwitchObserver` 已变为 `onBeforeUserSwitching(int)`。
- 新增 `lineage-sdk-ap2a-user-switch.patch`，只移除该回调的 reply 参数；另一个
  `onUserSwitching` 仍使用 `IRemoteCallback`，所以保留 import 和异步语义。
- 定向构建 `org.lineageos.platform` 于 11:06:56 正常退出，成功完成 turbine、
  javac、jarjar、d8、align，并安装 `system/framework/org.lineageos.platform.jar`。
- 完整构建已从缓存恢复，PID `39164`，日志：
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-110728.log`。启动时磁盘
  尚余约 84 GiB。

### 2026-07-20 11:14--11:31 +08:00：修复第二轮完整编译的 AP2A 平台接口差异

- 第二轮 `bacon` 在 14,399 / 99,451（14%）停止，时间 11:14:31；日志仍为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-110728.log`。同时出现两组
  独立错误，而不是设备树或内核错误。
- `packages/modules/IntentResolver` 仍调用已从 AP2A `PackageManager` 删除的
  `resolveActivityAsUser(Intent, String, int, int)`。新增
  `intentresolver-ap2a-package-manager.patch`，最终 activity 解析改用现有三参数重载；
  跨用户转发前对外层 intent、selector 和 resolved type 的 Lineage 安全检查完整保留。
- Trebuchet 仍调用 AP2A 已删除的 `ISystemUiProxy.onKeyEvent(int)` 与
  `ImageDecoder.setDefaultProcessListener(...)`。对照 AOSP
  `android-14.0.0_r67` 的 Launcher3 后新增 `trebuchet-ap2a-framework-apis.patch`：
  Home 命令改为启动 `getHomeIntent()`，同步移除不再需要的 proxy 参数和方法，并
  停止注册已不存在的进程级 ImageDecoder API。其余 Lineage Launcher 定制以及
  `LauncherProcessImageListener` 源码和测试均未删除。
- 两个补丁先在实际远端源码上通过 `git apply --check`，再由状态机增量迁移；重复
  运行补丁应用器返回 `ALREADY patch set state matches`。当前自包含补丁总数为
  **16**，总补丁集哈希为
  `be16a075db82848860bc4a9c3a78f9faffcd75ac3157c693a02eaed35594a959`。
- `IntentResolver-core` 定向构建于 11:28:51 正常退出（exit 0），完成 Kotlin、
  turbine、javac、jarjar 和 AAR；日志为
  `/root/autodl-tmp/find7-android14/logs/build-IntentResolver-core-20260720-112618.log`。
- `Launcher3QuickStepLib` 定向构建于 11:31:16 正常退出（exit 0），完成 kotlinc、
  turbine、javac、jarjar 和 AAR；日志为
  `/root/autodl-tmp/find7-android14/logs/build-Launcher3QuickStepLib-20260720-112907.log`。
- 两次定向验证后数据盘尚余约 75 GiB；完整构建已停止，下一步从 Ninja 缓存继续。
- 第三轮完整 `bacon` 已于 11:32:31 启动，PID `225942`，日志为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-113231.log`。启动前实机仍
  通过 ADB 在线，物理 DPI 再次返回 560，USB 供电、电量 100%、温度 26.9 摄氏度；
  本轮只编译，不执行刷写。

### 2026-07-20 11:35--11:42 +08:00：修复第三轮 Settings 生物识别接口差异

- 第三轮 `bacon` 于 11:35:46 停止（exit 1）；日志为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-113231.log`。完整检索日志后
  只有 `Settings-core` 一个失败目标、两个错误，没有并行的 HAL、内核或 SystemUI
  错误。
- `Utils.isProtectedPackage()` 引用了 UL framework-res 尚未提供的
  `config_biometric_protected_package_names`。没有删除 Settings 的保护逻辑，而是用
  `frameworks-base-biometric-protected-packages.patch` 回移当前 AOSP 的内部空数组资源；
  默认不保护任何包，后续 overlay 仍可配置需要验证后才能停用、强停或卸载更新的包。
- `BiometricFragment` 链式调用 AP2A `BiometricPrompt.Builder` 不存在的
  `setClassNameIfItIsConfirmDeviceCredentialActivity()`。UL 的 `BiometricPrompt` 和
  `PromptInfo` 均无该能力，也没有同代等价接口，因此
  `settings-ap2a-biometric-builder.patch` 仅移除此调用，与 AOSP
  `android-14.0.0_r67` 的该段实现一致。
- 两个补丁均先对实际源码通过 `git apply --check`。frameworks/base 固定 HEAD 为
  `aca8bb27401d94ac4521043e13f414e19f51bd3c`，Settings 固定 HEAD 为
  `9f4e153c76b9f4f220ab929c6c62de2c511ee5f5`；状态机迁移及幂等复核均通过。
- 首次 `Settings-core` 定向构建于 11:46:41 停止；日志为
  `/root/autodl-tmp/find7-android14/logs/build-Settings-core-20260720-114153.log`。Builder
  错误已经消失，只剩同一数组未出现在 `com.android.internal.R`。原因是 framework
  隐藏资源除 `config.xml` 定义外，还必须在 `symbols.xml` 导出；AOSP 上游也包含该
  `java-symbol`。
- 不修改已经记录哈希的资源定义补丁，另增
  `frameworks-base-biometric-protected-packages-symbol.patch`。它只导出该 array 的
  internal R 符号；迁移和幂等复核再次通过。
- 当前自包含补丁数为 **19**，补丁集哈希为
  `4416192fdc4302875e855e944815c7781f93686ecc36f82e4414f63455ef2761`。
- 第二次 `Settings-core` 定向构建于 11:54:38 正常退出（exit 0），日志为
  `/root/autodl-tmp/find7-android14/logs/build-Settings-core-20260720-114949.log`。成功完成
  framework 资源和 internal R 生成、Settings kotlinc/turbine/javac、jarjar 与 AAR；
  只有原有弃用警告。结束时数据盘尚余约 74 GiB。
- 第四轮完整 `bacon` 已于 11:54:59 启动，PID `280226`，日志为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-115459.log`。

### 2026-07-20 12:02--12:13 +08:00：定位第四轮 NFC 模块依赖断层

- 第四轮 `bacon` 于 12:02:41 停止（exit 1），进度约为
  `7149/85680`（8%）。完整检索日志后只有 `packages/apps/Nfc:Nfc` 一个失败模块；
  失败命令从日志第 10957 行开始，最早有效错误是
  `NfcApplication.java:23: cannot find symbol: android.nfc.Constants`。随后缺少
  `ErrorCodes`、`INfc*` AIDL、`com.android.nfc.flags` 等数百条错误，均由同一 javac
  classpath 仅含旧 `framework.jar`、legacy-support 与 material 引起，不按独立错误处理。
  完整日志为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-115459.log`。
- 根因分类为 **LineageOS-UL 的旧 NXP 扩展与当前官方 LineageOS NFC 应用不匹配**，
  不是 framework 中真的不存在这些接口。固定的 UL NFC HEAD
  `c10819e7e59fb93e0f4679d905926573da38fe26` 在官方 `NfcNci` 模块之前插入了一个
  仍使用 Android 11 依赖写法的 `Nfc` 模块，却继续编译已经模块化到
  `framework-nfc` 的 Android 14 应用源码。
- 按上游顺序核对：LineageOS 官方 `lineage-21.0` 的现代模块定义、AOSP
  `android-14.0.0_r67` 的 `Android.bp` 均使用 `NfcNciDefaults`、
  `sdk_version: core_platform`、`shim_src/non_apex`、
  `framework-nfc-javastream-protos` 和 `framework-nfc.impl`。关键上下文来自官方提交
  [`bd178b6a`](https://github.com/LineageOS/android_packages_apps_Nfc/commit/bd178b6af0033b4c0e8a35d22ecebf856836799e)
  （把 NFC 类移入 framework-nfc）以及
  [`e446d952`](https://github.com/LineageOS/android_packages_apps_Nfc/commit/e446d9529a730c2a13327014aa7b22afd491dbb2)
  （改用 core_platform/framework-nfc.impl 并去掉重复源码依赖）。AOSP r67 的完整
  [Android.bp](https://android.googlesource.com/platform/packages/apps/Nfc/+/refs/tags/android-14.0.0_r67/Android.bp)
  与后一提交的最终结构一致；UL 对应仓库没有给它的 NXP 模块同步这些改动。
- Find7 维护者设备树仍明确选择 `Nfc + libnfc + libnfc_jni + nfc.msm8974`；HAL 的
  控制器是 `/dev/pn544`。在线 Android 11 实机也确认 `mState=on`、存在字符设备
  `/dev/pn544`，且 `NativeNfcManager` 实际执行
  `System.loadLibrary("nfc_jni")`。因此首个可启动基线不盲目切换 bacon/S5 常用的
  新 NCI 后端，而是在官方 Android 14 构建上下文内继续保留 Find7 已验证的 PN544
  Java/JNI 实现。
- 新增独立补丁 `nfc-nxp-ap2a-module-deps.patch`：让 UL 的 `Nfc` 继承官方
  `NfcNciDefaults`，补入上述 framework 源和库依赖，只把后端源码保持为
  `nxp/**/*.java`，JNI 改为真正加载的 `libnfc_jni`；保留旧栈所需的禁用优化设置。
  首次 `git apply --check` 在写入源码前发现手写 diff hunk 行数错误，修正补丁元数据
  后重新校验通过，源码没有经历半应用状态。
- NFC 仓库已纳入补丁状态、HEAD 校验、幂等校验和备份快照。迁移后共 **20** 个独立
  补丁，总补丁集哈希为
  `e22d7bb036b091eac5480b03f561cb485a8fe57ce56e6081624a643ff42e5502`；连续第二次运行
  返回 `ALREADY patch set state matches`。
- 仅删除 `out/soong/.intermediates/packages/apps/Nfc/Nfc` 后，于 12:12:49 启动
  `m Nfc -j16` 定向验证，PID `399763`，日志为
  `/root/autodl-tmp/find7-android14/logs/build-Nfc-20260720-121249.log`。启动时数据盘尚余
  70 GiB；如暴露 PN544 实现与新 `DeviceHost` 的真实接口差异，将另立补丁处理。

### 2026-07-20 12:13--12:35 +08:00：修复 PN544 的 Make/Soong 与 LLCP 断层

- 第一次 `m Nfc` 于 12:13:11 停止（exit 1）。最早且唯一有效错误是
  `packages/apps/Nfc/Android.bp:7:1: "Nfc" depends on undefined module
  "libnfc_jni"`；失败位于 Soong 图生成阶段，尚未进入 Java/JNI 编译。根因是 Find7
  的 `libnfc_jni` 仍由 `nxp/jni/Android.mk` 定义，Make 模块不能作为 Soong
  `android_app.jni_libs` 依赖解析，而 `find7.mk` 本来就已将它加入产品包。
- 新增 `nfc-nxp-make-jni-install.patch`，只撤回 NXP `Nfc` 模块中的 Soong
  `jni_libs` 声明，继续由设备产品安装真实的 `/system/lib/libnfc_jni.so`；没有改名、
  删除或伪造 JNI。补丁应用器同时检查 `find7.mk` 仍包含该库。
- 第二次 `m Nfc` 日志为
  `/root/autodl-tmp/find7-android14/logs/build-Nfc-20260720-121536.log`，于 12:18:18
  停止（exit 1）。最早错误是 `NativeLlcpConnectionlessSocket.java:28` 找不到已从
  `DeviceHost` 删除的 `LlcpConnectionlessSocket`；共 56 个 Java 错误，后续均属于
  同一旧 LLCP API、`LlcpPacket/LlcpException` 被平台移除以及 NXP manager/tag 未实现
  新接口的级联。
- 逐分支比较确认这是 **LineageOS-UL NFC 仓库内部版本断层**：UL 从
  `lineage-20.0` 到 `lineage-21.0` 更新了公共 `DeviceHost`，但 NXP
  `NativeNfcManager.java` 和 `NativeNfcTag.java` 没有任何对应改动。官方提交
  [`caab7e32`](https://github.com/LineageOS/android_packages_apps_Nfc/commit/caab7e32943ccbea6babd1c469761af1e8cf1233)
  已完整清理 Service、DeviceHost、Java socket 和 NCI JNI 的 LLCP/P2P 代码；整笔提交
  删除约 1,161 行，但它针对现代 NCI 目录，直接套用会让仍注册旧 LLCP 类和方法的
  PN544 `libnfc_jni` 在 `JNI_OnLoad` 阶段失配。
- 为首个可启动基线新增独立的 `nfc-nxp-a14-llcp-compat.patch`：把仅供旧 NXP JNI
  注册使用的 `LlcpPacket`、`LlcpException` 留在 NXP 源集内；三个 socket wrapper
  不再实现已删除的 Service 接口，manager 使用具体 NXP 类型；Android 14 已没有
  Beam/P2P 服务消费者，因此旧 LLCP 激活/断开回调只记录并忽略。没有删除 native
  注册、没有让 JNI 返回伪成功；完整 Java/JNI LLCP 删除留给首个成功包后的
  `upstream-sync` 分支。
- 第三次 `m Nfc` 日志为
  `/root/autodl-tmp/find7-android14/logs/build-Nfc-20260720-123228.log`，于 12:35:13
  停止（exit 1）。LLCP 相关 53 个错误全部消失，只剩三个独立编译点：
  `NativeNfcManager` 缺少 `sendRawVendorCmd(...)`、旧单参数 `doSetScreenState` 的
  `@Override` 已失效，以及 `NativeNfcTag` 缺少 `getNdef()`。

### 2026-07-20 12:35--12:41 +08:00：补齐 Android 14 DeviceHost/TagEndpoint 契约

- `NativeNfcTag.getNdef()` 来自官方
  [`c8f14135`](https://github.com/LineageOS/android_packages_apps_Nfc/commit/c8f141351977c1b0540a682d3070df8e2813c088)
  的 NFC charging 第一部分。新增 `nfc-nxp-a14-tag-get-ndef.patch`，原样使用 NXP
  已存在的 `checkNdefWithStatus()`、`readNdef()` 和 `NdefMessage` 解析，因此这是实际
  读取实现，不是空方法或固定返回值。
- Android 14 的其余 `DeviceHost` 能力来自现代 NCI 功能，包括观察模式
  ([`462d1a1f`](https://github.com/LineageOS/android_packages_apps_Nfc/commit/462d1a1fbd83b1520ac6c4b192eb9ed5a30e8a98))、
  NFC power saving
  ([`6b6d1b71`](https://github.com/LineageOS/android_packages_apps_Nfc/commit/6b6d1b71696ad40a8723019533dc76865dc22c83))、
  raw vendor NCI command
  ([`a97b3c1e`](https://github.com/LineageOS/android_packages_apps_Nfc/commit/a97b3c1e75b12dde834e3c19ea99bbc8687bd844))
  和专用路由/发现配置
  ([`b82b69e9`](https://github.com/LineageOS/android_packages_apps_Nfc/commit/b82b69e9fed99ac52db6c8a53b9ef9cf0d9f2f6f))。
  PN544 使用 pre-NCI libnfc-nxp，硬件/JNI 没有这些命令，不能直接回移现代 native
  实现。
- 新增 `nfc-nxp-a14-devicehost-capabilities.patch`：双参数屏幕状态入口继续调用已有
  单参数 PN544 JNI；不支持的 observe、power-saving、multi-tag、专用路由和发现
  配置明确返回 `false` 或保留现有配置并记录日志；raw vendor command 返回真实
  `NCI_STATUS_FAILED (0x03)`，绝不报告假成功。基本 NFC 开关、轮询、标签连接、
  transceive、NDEF 读写和现有屏幕状态路径均未修改。
- 两个新补丁先后通过实际 Nfc 源码的 `git apply --check`，再由补丁状态机迁移；
  第二次执行返回 `ALREADY patch set state matches`。当前共 **24** 个自包含补丁，
  总补丁集哈希为
  `f7b9e45c291631fc19ccc1820c8ca95bcbbe3fd91e540fb5d8f1faede71f6175`；两个补丁的
  SHA-256 分别为 `0efae619131158592b980b143f15abf9d6fe5a03f16eca670c78120ece77f4a3`
  和 `7e802cd5262cc7879907804704cabc1586fd24a469d0c0c222a831b46262a88b`。
- 只清理 Nfc Soong 中间目录后，第四次 `m Nfc -j16` 已于 12:41:40 启动，PID
  `415373`，日志为
  `/root/autodl-tmp/find7-android14/logs/build-Nfc-20260720-124140.log`。构建于 12:43:33
  正常退出（exit 0，耗时 1 分 48 秒），turbine、javac、jarjar、D8、APK 签名及
  `system/priv-app/Nfc/Nfc.apk` 安装目标全部通过。
- NXP Java 模块通过后，于 12:44:29 启动独立 Make JNI 验证
  `m libnfc_jni -j16`，PID `418541`，日志为
  `/root/autodl-tmp/find7-android14/logs/build-libnfc_jni-20260720-124429.log`。构建于
  12:45:54 正常退出（exit 0，耗时 1 分 19 秒）；旧 `libnfc-nxp`、全部
  LLCP/P2P JNI wrapper、`NativeNfcTag`、`NativeNfcManager` 均实际编译并链接，成功
  安装 `system/lib/libnfc.so` 与 `system/lib/libnfc_jni.so`。仅有一条原有局部变量
  `result` 未使用警告。
- Java 与 JNI 两个目标通过后，第五轮完整 `bacon` 于 12:46:05 启动，PID `421700`，
  日志为 `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-124605.log`。

### 2026-07-20 12:46--13:01 +08:00：回移 MMS 跨用户安全调用链

- 第五轮完整 `bacon` 于 12:54:24 停止（exit 1），进度
  `14791/78170`（18%）；全日志检索后只有 `packages/services/Mms:MmsService` 一个
  失败模块。最早有效错误为 `MmsService.java:215` 的匿名 `IMms.Stub` 未实现
  `addMultimediaMessageDraft(String, Uri)`；随后 4 个 `@Override` 分别对应
  `sendMessage`、`downloadMessage`、`importMultimediaMessage` 和
  `addMultimediaMessageDraft` 的参数签名不一致，属于同一接口断层。
- `packages/services/Mms` 已是官方 LineageOS `lineage-21.0` 最新 HEAD
  `ab9989936d5aa8f848cbacfa4827a3324480d436`，实现会携带 `callingUser`；UL 固定的
  `frameworks/base` HEAD `aca8bb27401d94ac4521043e13f414e19f51bd3c` 仍暴露旧
  `IMms.aidl`。根因分类为 **官方 LineageOS Mms 组件与较旧 UL framework 不匹配**，
  不是设备树、内核、blob 或 Mms 应用自身缺方法。
- 官方 LineageOS framework 提交
  [`5a323b78`](https://github.com/LineageOS/android_frameworks_base/commit/5a323b78c4cdb2ffa2bd38b12b99d50f372ecc80)
  与 AOSP 原提交
  [`3df02a7d`](https://android.googlesource.com/platform/frameworks/base/+/3df02a7df8488e04e31ae1d9d081ed1b881dd6ad)
  正是配套修复；对应 Mms 服务侧提交为
  [`c84e1d5a`](https://android.googlesource.com/platform/packages/services/Mms/+/c84e1d5ac78d0604eb5f7d850f48248aa4b8f27c)。该提交把调用用户 ID 沿
  `MmsManager -> IMms -> MmsServiceBroker -> MmsService` 完整传递，用于验证
  `contentUri` 与来源用户一致，不能靠删除应用参数来绕过。
- 新增 `frameworks-base-mms-calling-user.patch`，原样回移官方 LineageOS 提交的三个
  文件：`MmsManager.java`、`IMms.aidl`、`MmsServiceBroker.java`。完整 diff 在当前
  UL framework 上直接通过 `git apply --check`，无上下文改写；状态机迁移和第二次
  幂等执行均通过。当前共 **25** 个补丁，总补丁集哈希为
  `4e707de7d0310b69c473c9012b8ba9cce2935f800129538a6a97a6eedfe52118`，该补丁
  SHA-256 为 `5fecf96e2ce29076289d4a30d9be767fdae337cb15fe9554a71f24a10f245c98`。
- 只删除失败模块的 Soong 中间目录后，`m MmsService -j16` 已于 13:01:34 启动，
  PID `602602`，日志为
  `/root/autodl-tmp/find7-android14/logs/build-MmsService-20260720-130134.log`。构建于
  13:04:00 正常退出（exit 0，耗时 2 分 21 秒）；新的 framework AIDL/headers、
  `framework-minus-apex`、Mms turbine/javac/R8、APK 签名与
  `system/priv-app/MmsService/MmsService.apk` 安装目标全部通过。
- 第六轮完整 `bacon` 已于 13:04:20 启动，PID `606209`，日志为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-130420.log`。

### 2026-07-20 13:04--13:39 +08:00：迁移 msm8974 相机 HAL 的 String8 API

- 第六轮完整 `bacon` 于 13:30:31 停止（exit 1），进度
  `37596/64246`（58%），磁盘尚余约 50 GiB。完整日志中只有
  `camera.msm8974` 一个失败模块，四个失败对象依次为
  `QCamera2HWICallbacks.o`、`QCameraPostProc.o`、`QCameraParameters.o` 和
  `QCamera2HWI.o`。最早有效错误为 `QCamera2HWICallbacks.cpp:1408`：
  `android::String8::string()` 已是私有成员；同轮共输出 27 个
  `String8::string()/isEmpty()` 错误。此前出现的 BubbleStackView protolog
  “Code processing error”没有对应 `FAILED` 目标，构建继续推进了一万余个动作，
  因此没有把它误判为本轮根因。完整日志为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-130420.log`。
- 根因分类为 **Find7/msm8974 设备树中的旧 Qualcomm 相机 HAL 与 Android 14
  libutils API 不匹配**，不是内核、blob、UL 框架或官方 Lineage 应用错误。AOSP
  提交
  [`8b95a124`](https://android.googlesource.com/platform/system/core/+/8b95a1248945b8ed565d44dda2500fc5a1a0f6fb)
  “Lock down String8|16.string() usage”明确要求调用者迁移到 `.c_str()`；
  Android 14 的公开空判断为 `.empty()`。临时 `flatten()` 对象在函数调用完整表达式
  结束前仍然存活，`set_parameters()` 同步使用该指针，`strdup()` 则立即复制，
  因而替换不改变原有生命周期语义。
- 上游顺序核对结果：LineageOS 官方 OPPO common tree只维护到 `lineage-18.1`；
  LineageOS-UL 没有对应 OPPO/bacon 设备仓库；当前维护者
  `rik0612c/android_device_oppo_msm8974-common` 的 `lineage-21` 最新 HEAD
  `fb0542b7520a09aaa3b7c3562b5a7bc38e9868d3` 正是本次失败基线，也没有后续修复。
  因此没有打开全局 `ENABLE_STRING8_OBSOLETE_METHODS` 兼容开关，而是按 AOSP 指定
  迁移设备调用者。
- 新增独立补丁 `msm8974-common-a14-string8-camera.patch`，只修改相机 HAL 的
  `QCamera2HWI.cpp`、`QCamera2HWICallbacks.cpp`、`QCameraParameters.cpp` 和
  `QCameraPostProc.cpp`，把目录内全部 31 个 `.string()` 和 1 个 `.isEmpty()`
  调用迁移为 `.c_str()` / `.empty()`；没有改变相机参数、缓冲区、文件路径或
  HDR 行为。补丁 SHA-256 为
  `b424402bf1d5437d9e9ed5d4fe0e101853f7d0dc586886212276c85eda923111`。
- 补丁先在维护者 HEAD 的临时工作树生成并通过 `diff --check`，随后在保留现有
  common-tree 改动的真实源码上通过 `git apply --check`。状态机只迁移该新补丁，
  第二次执行返回 `ALREADY patch set state matches`；当前共 **26** 个自包含补丁，
  总补丁集哈希为
  `0c880f839616af3c8d8925caaf5f93e7a08565e8fef4f6774e7f424ded99ac60`。
- 只删除 `camera.msm8974_intermediates` 后，`m camera.msm8974 -j16` 于
  13:39:14 正常退出（exit 0，耗时 1 分 21 秒）。四个失败对象均实际重编译，
  `camera.msm8974.so` 成功链接、strip 并安装到 `system/lib/hw`；日志为
  `/root/autodl-tmp/find7-android14/logs/build-camera.msm8974-20260720-133748.log`。
  第七轮完整 `bacon` 已于 13:39:49 启动，PID `79379`，日志为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-133949.log`。

### 2026-07-20 13:39--13:49 +08:00：补齐 Find7 PN544 HAL 的显式构建依赖

- 第七轮完整 `bacon` 于 13:41:18 停止（exit 1），进度
  `647/26789`（2%），磁盘尚余约 49 GiB。完整日志只有 `nfc.msm8974` 一个失败
  模块和 `nfc_hw.o` 一个失败目标，最早且唯一错误为
  `device/oppo/find7/nfc/nfc_hw.c:19:10: fatal error:
  'hardware/hardware.h' file not found`；后续 Ninja 停止是级联。日志为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-133949.log`。
- 根因分类为 **Find7 设备树旧 Make NFC HAL 缺少 Android 14 的显式头文件依赖**。
  `hardware/hardware.h` 和 `hardware/nfc.h` 都存在于 `hardware/libhardware`，
  但 vendor 编译隔离后不再把旧全局 include 自动暴露给未声明依赖的模块。AOSP
  `android-14.0.0_r67` 的
  [`nfc.default Android.bp`](https://android.googlesource.com/platform/hardware/libhardware/+/refs/tags/android-14.0.0_r67/modules/nfc/Android.bp)
  对同类 PN544 HAL 明确声明 `header_libs: ["libhardware_headers"]`；该 header
  library 针对 vendor 导出 `include_all` 和 `include_vendor`。
- LineageOS 官方 Find7 树只维护到 `lineage-18.1`，其旧
  [`nfc/Android.mk`](https://github.com/LineageOS/android_device_oppo_find7/blob/lineage-18.1/nfc/Android.mk)
  仍只有 `liblog libcutils`；LineageOS-UL 没有对应设备树，当前固定 Find7 HEAD
  `3b604051092ab36919ba516c761802aebf098663` 也未补该依赖。因此新增独立补丁
  `find7-a14-nfc-hardware-headers.patch`，只加入
  `LOCAL_HEADER_LIBRARIES := libhardware_headers`，没有硬编码 include 路径，也没有
  增加不需要的 `libhardware` 运行时链接。补丁 SHA-256 为
  `b1a78ff085b66632f1c2f7ec4218578b22d557deaaa886902674dae9616e0535`。
- 该补丁在真实设备树通过 `git apply --check`、状态迁移和第二次幂等验证；当时共
  **27** 个补丁，补丁集哈希为
  `bff628543d35240b9b531d7eb765b53b52cab74e805fdafc21ff29917480fd89`。
  只清理 `nfc.msm8974_intermediates` 后的首次 `m nfc.msm8974 -j16` 已在编译
  命令中正确加入两个 libhardware include 目录，原错误消失。
- 首次定向构建随后于 13:46:36 停止，只剩同一 `nfc_hw.c` 的两个独立 C17 错误：
  `free` 和 `calloc` 因缺少声明而禁止隐式调用。AOSP r67 的
  [`nfc_pn544_example.c`](https://android.googlesource.com/platform/hardware/libhardware/+/refs/tags/android-14.0.0_r67/modules/nfc/nfc_pn544_example.c)
  在相同调用前保留 `#include <malloc.h>`，而 Find7 派生文件遗漏了这一行。
- 保留已工作的 header-library 补丁，另增
  `find7-a14-nfc-memory-header.patch`，原样补回 AOSP `<malloc.h>`，没有修改 PN544
  EEPROM、设备节点或硬件模块结构。补丁 SHA-256 为
  `3b5a68fcb330ae1b888114cdd5f10c5457b6121e3869e1cd703a6d120b4d91b8`；
  迁移和幂等验证后共 **28** 个补丁，总哈希为
  `572e422744dbdc853209db7a8b03805f758cc8734e1a60c576b4d18a689f29cf`。
- 第二次只清理该模块后，`m nfc.msm8974 -j16` 于 13:49:33 正常退出（exit 0，
  耗时 1 分 18 秒），`nfc_hw.c` 成功编译，`nfc.msm8974.so` 完成链接、strip
  并安装到 `system/vendor/lib/hw`。两次定向日志分别为
  `build-nfc.msm8974-20260720-134511.log` 和
  `build-nfc.msm8974-20260720-134809.log`。
- 第八轮完整 `bacon` 已于 13:49:58 启动，PID `94989`，日志为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-134958.log`。

### 2026-07-20 13:49--14:19 +08:00：恢复 legacy FCM 并保留 Android 14 DRM 契约

- 第八轮完整 `bacon` 于 13:58:53 停止（exit 1），已到 99%；`system.img`
  约 1.4 GiB、`recovery.img` 约 15 MiB、`boot.img` 约 7.6 MiB 均已生成。完整日志
  只有 `check_vintf_all` 一个失败目标：
  `out/target/product/find7/obj/PACKAGING/check_vintf_all_intermediates/check_vintf_compatible.log`。
  最终关键错误为 `Cannot find framework matrix at FCM version legacy`；完整构建日志为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-134958.log`。
- 根因分类为 **LineageOS-UL 平台与其 msm8974 设备树不配套**：
  `device/oppo/msm8974-common/manifest.xml` 明确声明
  `target-level="legacy"`，其来源是提交
  [`002a8cc6`](https://github.com/rik0612c/android_device_oppo_msm8974-common/commit/002a8cc66d63ccfdf926627cc0cd8d618d4c7669)；
  但 UL `hardware/interfaces` HEAD
  `9797e7f10485c03c0059ebe1b5393d38c0272b74` 只安装 FCM 5、6、7、8、202404。
  AOSP 文档仍将 `legacy` 定义为 Android 8 前发布的非 Treble 设备；AOSP 在 2020 年
  随旧 FCM 生命周期结束删除了 legacy/1/2，而 UL 继续支持这些设备时没有同步恢复
  对应矩阵。
- 没有把设备清单虚假抬高。使用隔离副本分别把 `target-level` 诊断为 5、6、7、8，
  四次 `checkvintf` 均返回 65：FCM 5 不接受多项旧 HAL，FCM 6 起还触发
  `memtrack@1.0` 弃用，FCM 7/8 另有 `bluetooth.audio@2.1` 弃用。这证明修改一行等级
  不是兼容修复。
- AOSP 最后一个官方 legacy 文件取自 `hardware/interfaces` 提交
  [`c8143625`](https://android.googlesource.com/platform/hardware/interfaces/+/c8143625bae1ba31161d8d5432ee94c344d4c74e/compatibility_matrices/compatibility_matrix.legacy.xml)，
  blob 为 `8a4d2ee60d764c1d6c72b3e162b279d4eb081a10`，原文件 SHA-256 为
  `2acace8ecf79f6e8850c2437bc5d43b8ea9d57ed44a29db5e7ef5c02e67b2882`。
  将它原样置于隔离的 system VINTF 目录后，`checkvintf` 找到 legacy FCM，但准确
  报出唯一硬不兼容：旧矩阵强制 HIDL DRM 1.0 的 `ICryptoFactory/default` 与
  `IDrmFactory/default`，当前 Android 14 产品实际提供的是 AIDL
  `android.hardware.drm.IDrmFactory/clearkey`。
- 因 A14 已删除原设备树使用的 `android.hardware.drm@1.4-service.clearkey`，此前
  已按平台现状迁移到真实的 AIDL ClearKey 服务。临时矩阵仅将上述 DRM 块替换为
  AOSP 14 FCM 8 使用的 AIDL DRM v1 + `IDrmFactory/.*` 契约，其余 legacy 内容不变；
  隔离 `checkvintf --check-compat` 随即返回 `COMPATIBLE`。这仍要求真实 DRM 服务，
  没有假返回、删安全检查或全局关闭 VINTF。
- 正在整理独立补丁 `hardware-interfaces-legacy-fcm.patch`：新增经上述 DRM 迁移的
  `compatibility_matrix.legacy.xml`，在 `Android.bp` 注册
  `framework_compatibility_matrix.legacy.xml`，并在 `Android.mk` 加入系统矩阵依赖。
  Android O 的 `kernel_config_o_*` 模块已不在 A14 树中，Find7 又是 Linux 3.4，
  因此不伪造旧文件所列的 3.18/4.4/4.9 内核配置模块；当前产品也没有提供 kernel
  FCM version，`checkvintf` 按平台既有行为跳过内核要求。下一步是通过补丁状态机
  应用后，定向构建 legacy 矩阵和 `check_vintf_all`，再恢复完整 `bacon`。
- `hardware-interfaces-legacy-fcm.patch` 在 UL `hardware/interfaces` HEAD 上通过
  `git apply --check`，补丁状态机只迁移该补丁，第二次执行返回 `ALREADY`。补丁
  SHA-256 为
  `cb6a157a35e1af6827fabdc8d289efef779ee7ecac7e15f16cfbc9094fff8ab0`。
  只清理 packaging 检查目录后，首次
  `m framework_compatibility_matrix.legacy.xml -j16` 于 14:24:48 成功（2 分 28 秒）；
  Soong 生成、两次 XSD 校验、Make prebuilt 和安装目标全部通过。日志为
  `/root/autodl-tmp/find7-android14/logs/build-framework_compatibility_matrix.legacy.xml-20260720-142213.log`。
- 首次误用内部目录名 `check_vintf_all` 作为 Ninja 目标，构建系统在 14:26:41 明确
  提示正确 phony 目标为 `check-vintf-all`；这次只失败于 unknown target，没有源码
  或产物错误。改用正确目标后，14:28:19 暴露最早有效错误：legacy FCM 引用
  `android.hardware.health@1.0::IHealth`，但 A14 构建图已没有对应 `hidl_interface`
  定义。日志为
  `/root/autodl-tmp/find7-android14/logs/build-check-vintf-all-20260720-142655.log`。
- 使用 XML 解析器把 legacy 矩阵的 39 个 HAL 条目逐个送入真实
  `checkvintf --check-one`：38 个通过，唯一失效项确为 `health@1.0`，没有按错误顺序
  逐项盲删。Find7 最终 device manifest 已提供 HIDL `health@2.1/default`，AOSP
  FCM 5/6 也要求同一 2.1 接口。因此新增独立补丁
  `hardware-interfaces-legacy-health-2.1.patch`，只把 legacy 健康接口从 1.0 迁移到
  2.1；保留真实健康服务要求，不将它改成 optional 假兼容。补丁 SHA-256 为
  `36a6c28d89c288348e1eb14c7d5062a53fccc9baed61a05aeb80af9f8b8e1f04`。
- 更新后的矩阵先在隔离 system 目录同时通过 `checkvintf --check-one` 和带完整
  system/vendor/odm/system_ext/APEX 映射的 `--check-compat`（均 exit 0，后者输出
  `COMPATIBLE`）。随后状态机只迁移第 30 个补丁并通过第二次幂等执行；当前共
  **30** 个补丁，总补丁集哈希为
  `cbeda92023c205a5b02bfcdc3661d57a3e98b28d016a381f58a076c3d8e932e5`。
- 只清理 legacy 矩阵的 Soong/Make 中间目录、安装文件和 VINTF packaging 目录后，
  第二次矩阵目标于 14:35:51 成功（1 分 20 秒），日志为
  `build-framework_compatibility_matrix.legacy.xml-20260720-143425.log`；最终
  `m check-vintf-all -j16` 于 14:37:25 成功（1 分 19 秒），完成接口定义、矩阵格式
  和最终产品兼容性检查，末行明确为 `COMPATIBLE`。日志为
  `/root/autodl-tmp/find7-android14/logs/build-check-vintf-all-20260720-143601.log`。
- 第九轮完整 `bacon` 已于 14:37:47 启动，PID `448004`，日志为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-143747.log`。

### 2026-07-20 14:37--15:15 +08:00：首次完整出包与 legacy boot ramdisk 一致性修复

- 第九轮完整 `bacon` 于 14:42:31 正常退出（exit 0，耗时 4 分 18 秒），完整日志为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-143747.log`。首次生成
  `lineage-21.0-20260720-UNOFFICIAL-find7.zip`，大小 `666694075` 字节；`unzip -tq`
  通过，测试密钥整包签名验证为 `Whole package signature VERIFIED`。`system` 展开大小
  恰为设备树声明的 `2038431744` 字节，`recovery.img` 为 `14995456` 字节，均未超过
  真实分区。updater 只更新 `system` 和 `boot`，不会写 GPT、modem、TrustZone、radio
  或 recovery；但在完成下面的一致性审计前没有刷入该包。
- 产物交叉校验发现第九轮 ZIP 内的 `boot.img` 为 `7888896` 字节、SHA-256
  `0e73be35a0cb067d3f114635444ff1f4940a34fa053678cfdb744d12a8f159b6`，而直接构建的
  `out/target/product/find7/boot.img` 为 `7890944` 字节、SHA-256
  `6b791f19d085dcff86a8d972707667c5672a4fc98d0f3ae94fcc97f8f7fd9c7c`。两者 kernel
  完全一致；逐项解析 CPIO 后，target-files 重建的 ramdisk 只缺
  `dev/console`、`dev/null`、`dev/urandom`，其余 12 个条目及元数据、内容均一致。
- 根因分类为 **LineageOS-UL 平台 releasetools 与 legacy boot 不匹配**。直接 Make
  路径在 `core/Makefile` 中使用 `mkbootfs -n $(RAMDISK_NODE_LIST)`，但 target-files
  仅在 `BUILDING_INIT_BOOT_IMAGE` 时复制 `ramdisk_node_list`，而普通 boot 的
  `GetBootableImage(..., "BOOT")` 也没有传 `dev_nodes=True`。LineageOS 官方
  [`lineage-21.0`](https://github.com/LineageOS/android_build/blob/lineage-21.0/tools/releasetools/add_img_to_target_files.py)、
  [AOSP `android-14.0.0_r67`](https://android.googlesource.com/platform/build/+/refs/tags/android-14.0.0_r67/tools/releasetools/add_img_to_target_files.py)
  和当前 AOSP 主线都保留同一缺口；UL 当前 HEAD 与官方 21.0 相同，Find7/msm8974
  维护者仓库没有自己的 platform/build 修复。
- AOSP 官方提交
  [`6e861e9cf83c39bd1adf4357f60299e6416fa015`](https://android.googlesource.com/platform/build/+/6e861e9cf83c39bd1adf4357f60299e6416fa015)
  已为 `init_boot.img` 建立完整的 node list 打包、`common.py` 参数和调用链，但没有
  覆盖 ramdisk 仍位于 `boot.img` 的老设备。基于该官方机制新增独立兼容补丁
  `build-make-legacy-boot-ramdisk-devnodes.patch`：把 node list 对所有
  `BUILDING_RAMDISK_IMAGE` 产品写入 META，并让 boot 重建传 `dev_nodes=True`。补丁
  SHA-256 为
  `54f4826494d34e4d089691a52a4bb88705707572d8dae2cf6508f8cbd50bf1e1`。
- 第一轮只删除 `target_files_intermediates/lineage_find7-target_files*` 后，
  `m target-files-package -j16` 于 15:03:04 成功（2 分 17 秒），日志为
  `build-target-files-package-20260720-150041.log`。日志确认 `mkbootfs` 已使用 node
  list，三个字符设备均存在；但新 boot 虽与直接 boot 大小相同，哈希仍不同。结构化
  比较 16 个 CPIO 条目后，唯一差异是三个节点权限：直接路径为 `0644`，releasetools
  路径为 `0755`。
- 继续定位到 `system/core/mkbootfs/mkbootfs.c`：`-n` 在 getopt 解析时立即写入节点，
  而 AOSP 官方 `_MakeRamdisk()` 先放 `-f` 再放 `-n`，导致 canned fs config 的空路径
  默认值覆盖节点权限；直接 Make 路径则是 `-n` 在 `-d` 前。隔离重建把参数调整为
  `-n ... -f ...` 后，未压缩 CPIO SHA-256 与直接结果同为
  `f5f92c2e24aad4f24a4e7354188e0c3d7eb219e9f6e0e5d7fde489367b26ebf0`，XZ ramdisk
  SHA-256 同为
  `43aeac829ee27b4d038f35dcd1cc9de854a613251746d23500bd8ded4dcae0d7`，均逐字节相同。
- 为保留已工作的第 31 个补丁，新增独立补丁
  `build-make-ramdisk-devnodes-option-order.patch`，只把 `-n` 放到 `-f` 之前；补丁
  SHA-256 为
  `4a2b07b0280469c58dbe7a88407a5ffe66e9f7081fe1aa1600f04f01ef590bef`。两个 build/make
  补丁均通过 `git apply --check`、状态迁移、`git diff --check` 和第二次幂等验证；
  当前共 **32** 个补丁，总补丁集哈希为
  `502a83f75abeccec6f82b43c6741d3e70dc86368c998f5979627df734e5f3e56`。
- 第二轮定向 `m target-files-package -j16` 于 15:14:11 成功（2 分 20 秒），日志为
  `/root/autodl-tmp/find7-android14/logs/build-target-files-package-20260720-151145.log`。
  日志明确执行 `mkbootfs -n ... -f ...`；直接 boot、目录版 target-files boot 和
  `target-files.zip` 内 boot 的大小均为 `7890944` 字节，SHA-256 均为
  `6b791f19d085dcff86a8d972707667c5672a4fc98d0f3ae94fcc97f8f7fd9c7c`。
  `META/ramdisk_node_list` 在目录和 ZIP 中都完整存在，`unzip -tq` 无错误。

### 2026-07-20 15:16--15:36 +08:00：最终出包、签名与 target-files 校验

- 第十轮完整 `bacon` 于 15:16:49 启动，15:21:16 正常退出（exit 0，耗时 4 分 7 秒），
  完整日志为
  `/root/autodl-tmp/find7-android14/logs/build-bacon-20260720-151649.log`。最终产物目录为
  `/root/autodl-tmp/find7-android14/artifacts/20260720-151649`，包含：
  `lineage-21.0-20260720-UNOFFICIAL-find7.zip`（`666696050` 字节）、`boot.img`
  （`7890944` 字节）、`recovery.img`（`14995456` 字节）、`system.img`
  （`1500750320` 字节）、锁定 manifest 和 `SHA256SUMS`。
- 最终 ZIP SHA-256 为
  `08a2e0314ad053df68a8a9f50fa6afe5d209845214d0a1c8ef2579039726ce15`；
  `boot.img` 为
  `6b791f19d085dcff86a8d972707667c5672a4fc98d0f3ae94fcc97f8f7fd9c7c`；
  `recovery.img` 为
  `09fe67a1dab681791d2815838a2d0826f1cecc864e48a4bf3c1c9fa572250585`；
  `system.img` 为
  `910ec9555af5504c1492fb72c2c8268aede6ec0354cd7d8d61ac68ea1e31d725`；
  锁定 manifest 为
  `f52fcdced1ea399e8319556c38bdedf1948fd490183c13cb2ebf1524c9095e08`。
- ZIP 在远端和本地均通过 `unzip -tq`。远端使用构建主机的官方校验工具验证整包签名，
  结果为 `Whole package signature VERIFIED`；测试证书 SHA-256 指纹为
  `A4:0D:A8:0A:59:D1:70:CA:A9:50:CF:15:C1:8C:45:4D:47:A3:9B:26:98:9D:8B:64:0E:CD:74:5B:A7:1B:F5:DC`。
  最终 ZIP 内的 boot 流与直接构建的 `boot.img` 逐字节相同，三个 legacy ramdisk
  字符设备及 `0644` 权限均保留。
- updater-script 的设备断言覆盖 `find7`、`find7a`、`find7s`、`FIND7`、`X9006`、
  `X9007`、`X9076`、`X9077`；写入目标只有 `system` 和 `boot`。脚本不会更新 GPT、
  modem、TrustZone、radio 或 recovery，并明确在没有 radio image 时跳过 radio/DDR
  处理。展开后的 system 为 `497664 * 4096 = 2038431744` 字节，恰好等于设备树和真机
  的 system 分区尺寸；boot 与 recovery 也均低于各自分区上限。
- 直接构建的 system 与 target-files 重建版本并非异常漂移：两个 ext4 文件系统都通过
  `e2fsck -fn`，结构化目录比较确认 target-files 只额外包含 LineageOS 官方的
  `vendor/bin/install-recovery.sh` 和 `vendor/etc/recovery.img`。对应服务为 disabled +
  oneshot，只有属性 `persist.vendor.recovery_update=true` 时才启动；SetupWizard 的
  “更新 Recovery”选项默认值为 `false`。用户选择直接刷入该包，首次设置保持此选项
  关闭，从而保留现有 TWRP，无需修改已经验证的 ROM。
- `validate_target_files` 于 15:35:35 以 exit 0 完成，日志为
  `/root/autodl-tmp/find7-android14/logs/validate-target-files-20260720-1535.log`。工具完成
  system 稀疏镜像、文件一致性、`install-recovery.sh` 和内嵌 recovery SHA-1 校验。
  关于不存在的独立 vendor/product/system_ext 分区 build.prop、legacy boot header
  无法由现代 `unpack_bootimg` 解码，以及重复 build.prop 键的输出均为非阻断 warning；
  最终明确输出 `Done.`。
- 全部 2.1 GB 最终产物、构建日志、target-files 校验日志、补丁状态、补丁校验和及
  应用脚本已下载到
  `/Users/kophapro/Projects/Android/artifacts/lineage-21.0-20260720-find7`。本地重新计算
  ZIP、boot、recovery、system 和锁定 manifest 的 SHA-256，均与远端逐项一致。

## 当前续工点

1. Find7 当前没有出现在本机 USB、ADB 或 fastboot 枚举中；等待重新插稳数据线后，读取
   电量、温度、机型、分区尺寸和 `tz` 分区中的 `QC_IMAGE_VERSION_STRING`。安装脚本只
   接受 `TZ.BF.2.0-2.0.0109`、`TZ.BF.2.0-2.0.0123` 或
   `TZ.BF.2.0-2.0.0134`，必须在写分区前确认命中。
2. 进入现有 TWRP 后再次保存 recovery 日志和分区映射，格式化 data 并清理 cache、
   dalvik、system，然后安装本地已校验 ZIP。不得写 GPT、modem、TrustZone、radio 或
   recovery。
3. 持续监控 Android 14 首启；成功后检查显示/DPI、实体/虚拟导航键、Wi-Fi、蓝牙、
   音频、基带、移动网络、相机、定位、传感器、USB/ADB、存储和充电。若失败，优先采集
   TWRP `/tmp/recovery.log`、pstore、dmesg 和 logcat 后再定位修复。

### 2026-07-20 19:15--19:26 +08:00：第六次首启的持久化日志与 system_server 根因

- 第六次首启已由 `logcatd` 在 `/data/misc/logd` 保留约 24 MB 的 all-buffer 日志，本地
  归档在
  `artifacts/lineage-21.0-20260720-find7/bootdiag6-logpersist-20260720-183753/diagnostics/sixth-logpersist-boot-20260720-1915/logd`。
  首个完整崩溃周期位于 `logcat.11`：PID 692 的 `system_server` 在 ActivityManager
  线程调用 `Debug.isVmapStack()` 时，先报 `Could not open /proc/config.gz: 2`，随后在
  `frameworks/base/core/jni/android_os_Debug.cpp:1009` 触发
  `Check failed: result == OK Kernel configs could not be fetched`，最终以 `SIGABRT` 退出。
  `crash_dump32` 的 ptrace 失败只是没有 tombstone 的后果，并非根因。
- 调用栈为 `MemInfoReader.getKernelUsedSizeKb()` ->
  `AppProfiler.CachedAppsWatermarkData.updateCachedAppsSnapshot()` ->
  `Debug.isVmapStack()`。LineageOS 官方 `lineage-21.0` 与 AOSP
  `android-14.0.0_r67` 在此处实现一致，都会要求成功读取内核配置；因此不修改框架
  `CHECK`，也不添加假返回值。
- Find7 使用的 `lineageos_find7_defconfig` 只有 `CONFIG_IKCONFIG=y`，缺少导出
  `/proc/config.gz` 所需的 `CONFIG_IKCONFIG_PROC=y`。内核 3.4 源码已经完整实现该选项，
  当前 Android 14 SELinux 也已有 `config_gz` 标签及 system_server 读取规则。AOSP
  [kernel/configs](https://android.googlesource.com/kernel/configs/) 将
  `CONFIG_IKCONFIG_PROC=y` 列为 Android 基线要求；这是设备内核配置缺失，不是
  LineageOS-UL 平台 API 差异。
- 新增独立补丁 `kernel-find7-enable-ikconfig-proc.patch`，仅在
  `kernel/oppo/msm8974/arch/arm/configs/lineageos_find7_defconfig` 启用
  `CONFIG_IKCONFIG_PROC=y`，并纳入补丁哈希、状态迁移、幂等应用和内容校验。补丁
  SHA-256 为
  `c9628ef43b309c8acc6e2f33016bdd135839ff079dfd5fd6ae66bfcb1a854ed7`；这是第 **41**
  个补丁。模块编译、完整编译和真机结果待后续补记。

### 2026-07-20 19:32--21:19 +08:00：IKCONFIG 修复后的 watchdog 复位审计

- 第七轮已确认 `CONFIG_IKCONFIG_PROC=y` 修复了第六轮的 `system_server` SIGABRT。
  此后内核日志明确出现 `Service 'bootanim' ... exited` 和
  `processing action (sys.boot_completed=1)`，因此当前故障不再是“无法完成 Android
  启动”。第七轮在 `36.762759s` 触发 MSM watchdog bark，最后成功喂狗时间为
  `25.462298s`，随后由硬件 watchdog bite 复位。
- 第八轮把 DTS 的 bark/pet 从 `11000/10000ms` 改为 `20000/15000ms`；第九轮又在
  `ping_other_cpus()` 外增加 `get_online_cpus()`/`put_online_cpus()`。第九轮仍在
  `45.650159s` bark，最后喂狗仍为 `25.460599s`，只延后了复位，没有修复失喂。
  bark 时保存的 CPU alive mask 仍为 `0-3`；由于下一轮 ping 一开始就会先清空该
  mask，这说明下一轮 delayed work 根本没有进入 `ping_other_cpus()`，不能支持“同步
  IPI 与 CPU hotplug 竞争”这一假设。热插拔串行化补丁目前属于未验证且无效的改动。
- recovery 中读取 boot 分区后，分区前 `7892992` 字节与第九轮 `boot.img` 的
  SHA-256 `0710f9d9012ffe3c6aeba6441e4fc3cb8d5b75d2967493eb22aacc07cd48714d`
  完全一致；从镜像提取的两个实际 QCDT DTB 也都为 bark `20000ms`、pet `15000ms`。
  因此已排除刷错镜像、陈旧 DTB 或补丁未进入产物。
- 从 A11 与 A14 boot 镜像分别提取 IKCONFIG 后比较，watchdog、workqueue、timer 源码
  相同，编译器同为 GCC 4.9；实际配置只差 local version、
  `CONFIG_DEFAULT_ROOTWAIT_POLL`、`CONFIG_IKCONFIG_PROC`、`CONFIG_XFRM_ALGO` 和一个
  未启用的 CHACHA20 项。Android 11 同样使用 `qcom,ipi-ping`、同样启动
  `mpdecision`，并可稳定运行，故没有证据支持内核分支或编译器回归。
- `/data/resource-cache` 中发现 33 组 SystemUI 动态主题 `.frro`/`.idmap` 为 0 字节；
  每轮启动会产生数千条 `Idmap too small`/`ResourcesManager` 堆栈，并在启动 Home 的
  路径中反复解析，足以解释开机动画退出后的黑屏和额外负载。这 66 个损坏文件及其余
  可重建 cache 已完整备份到
  `artifacts/lineage-21.0-20260720-find7/resource-cache-before-clean-20260720-210615`
  后清空。清理后的第十轮仍至少发生一次复位，因此该缓存是黑屏放大因素和硬复位后果，
  不是 watchdog 失喂的唯一根因。
- 当前优先假设是串口 console 压力：bootloader 固定追加
  `console=ttyHSL0,115200,n8`，而第九轮在 45 秒内产生 `360298` 字节 kmsg；仅按
  115200 波特率串行发送就约需 31 秒，可能长期占用 CPU0，而 watchdog delayed work
  又被固定到 CPU0。已生成 payload 完全不变、仅添加 `quiet loglevel=3` 的 watchdog
  开启诊断镜像（SHA-256
  `dd8d104fef8714fb1d6ccf064c593123927dd27bb5586fa07794c71a793e915c`），以及附加
  `msm_watchdog_v2.enable=0` 的第二级诊断镜像（SHA-256
  `24344bf68b1f3ad0839ca95cd38805e5ed2302848226a52e661a119d10ba6eae`），均位于
  `artifacts/lineage-21.0-20260720-find7/console-quiet-diagnostics-20260720-2119`。
  应先刷 watchdog 开启的 quiet 镜像；仅在它仍复位时才使用禁 watchdog 镜像采集稳定
  运行态，不得把禁 watchdog 当作最终修复。

### 2026-07-20 21:20--23:23 +08:00：定位并修复 sdcardfs 重挂载锁死

- quiet 镜像仍会复位，因此串口输出压力不是根因。随后加入仅在 watchdog bark 时
  输出当前寄存器、全部 CPU backtrace、D 状态任务和 delayed-work 状态的诊断补丁；
  修正 Linux 3.4 不存在 `linux/irq_regs.h` 的编译兼容后，第三次受控启动取得完整
  `last_kmsg`，归档在
  `artifacts/lineage-21.0-20260720-find7/watchdog-bark-diagnostics-20260720-223504/diagnostics/boot-3/last_kmsg`。
- 日志在 `30.069926s` 挂载 sdcardfs，并于 `30.071063s` 开始重挂载；此后直到
  `47.524408s` watchdog bark 没有正常内核日志。CPU3 的 `sdcard` 线程停在
  `sdcardfs_copy_mnt_data()` -> `propagate_remount()` -> `do_mount()`，同时持有全局
  `vfsmount_lock`。CPU0 的 `init`、CPU1 的 `system_server` 和 CPU2 的
  `android.ui` 全部在 `lg_local_lock()` 自旋。watchdog 显示
  `dogwork runs=2 pending=1 timer_pending=0`：喂狗定时器已经到期且 work 已排队，
  但固定在 CPU0 的 work 无法获得执行机会，因此 watchdog 是全局 VFS 锁死的后果。
- 当前内核的 `propagate_remount()` 使用私有 `next_descendent()` 沿 slave 链遍历。
  Google 的 Android common 补丁
  [ANDROID: mnt: Add filesystem private data to mount points](https://android.googlesource.com/kernel/common-patches/+/ae0d39437fca5718dd9f977a2a59a29c85446834/android-mainline/ANDROID-mnt-Add-filesystem-private-data-to-mount-points.patch)
  明确折叠了 `ANDROID: mnt: Fix next_descendent` 与
  `Android: mnt: Propagate remount correctly`，修正版改用
  `propagation_next()` 遍历传播关系，再以 `__lookup_mnt()` 查找对应挂载点。
  Find7 的 3.4 树保留三参数 `__lookup_mnt()`，因此第三参数按本树现有调用适配为
  `0`。
- 新增第 **46** 个补丁 `kernel-find7-fix-propagate-remount.patch`，删除有问题的
  `next_descendent()`，移植上述官方遍历逻辑，并纳入补丁哈希、状态迁移、幂等应用和
  源码断言。远端先通过 `git apply --check`，补丁脚本首次报告 `MIGRATED`，第二次
  报告 `ALREADY patch set state matches`；`bootimage` 于 `22:58:40` 编译成功。
- 修复镜像 SHA-256 为
  `54fb148cf741cd1164660c36d0170566b20e8267645c892566cd3e66b3281baa`，归档在
  `artifacts/lineage-21.0-20260720-find7/propagate-remount-fix-20260720-225840/boot.img`。
  recovery 中推送哈希一致，写入 `/dev/block/mmcblk0p7` 后按镜像长度回读哈希仍一致。
  真机首次启动不再在动画结束后黑屏或复位，已正常显示界面并进入设置；这验证了
  sdcardfs 重挂载传播死循环是本轮黑屏和 watchdog 复位的根因。
- 新增第 **47** 个补丁 `kernel-find7-restore-watchdog-production.patch`，在已记录的诊断
  补丁之后恢复原始 bark/pet `11000/10000ms`、原始 CPU ping 和 bark handler，确保
  最终源码净效果不包含临时诊断或已证伪的 hotplug 改动。补丁 SHA-256 为
  `7bc6b4662fbe92a39fd775c302fac6bcbbca2314e20c7a5e6700281b69cadf1e`，状态迁移、
  幂等复跑及生产源码断言均通过。生产版 `bootimage` 于 `23:23:15` 编译成功，镜像
  SHA-256 为
  `f40d7ddd4b5e16741536cb982e254ea779c2b39b2da62f6383d9967ee0760414`，归档在
  `artifacts/lineage-21.0-20260720-find7/production-remount-fix-20260720-232315/boot.img`；
  远端 `vmlinux` 中 `Watchdog diagnostics` 字符串计数为 0。
- production 镜像已在 recovery 中从电量 95% 的设备写入
  `/dev/block/mmcblk0p7`；推送文件与按镜像长度写后回读的 SHA-256 均为上述
  `f40d7ddd...0760414`。本次在清空 `/data` 后验证，OPPO 静态 logo 后先有一段
  pre-bootanimation 黑屏，随后正常进入 LineageOS 动画，并最终到达且完成首次设置。
  这段动画前黑屏与原故障不同：原故障发生在动画结束后，并伴随 VFS 全局锁死和
  watchdog 复位。生产版启动期间 USB session `7730768622202` 保持稳定，没有复位；
  详细验收记录位于同一产物目录的 `validation.txt`。
- Android 系统 `adbd` 当前仍保持 `offline`，因此尚不能从运行态读取
  `sys.boot_completed` 或 logcat；TWRP ADB 已通过签名公钥安装包恢复。这是独立的
  Android 14 adbd/legacy USB 跟进项，不影响 UI 首启和本轮内核锁死修复的验收。
