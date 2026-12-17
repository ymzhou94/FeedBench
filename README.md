# FeedBench · HarmonyOS Compose

在同一个 ARM64 调试包内比较 ArkUI RenderNode 和 Compose Multiplatform 绘制播放音浪时的主线程调用栈、指令数和周期数。视频、翻页、唱片旋转和播放进度共用 ArkUI 实现。Orange Pi 开发板请用 [main 分支](https://github.com/ymzhou94/FeedBench/tree/main)。

## 从源码构建

本分支使用 HarmonyOS SDK 6.0.2（API 22）、JDK 21、Gradle 8.14，以及 DevEco Studio 自带的 OHPM 和 Hvigor。请将工具加入 PATH，并配置好本机 SDK。首次构建会从依赖仓库下载 Kotlin/Native 和 LLVM。

在仓库根目录执行以下命令。Gradle 任务会把 `libkn.so` 和 `libkn_api.h` 复制到 entry 模块。

```powershell
ohpm install
gradle -p wave installWave
hvigorw --mode module -p product=default -p module=entry@default -p buildMode=debug assembleHap --no-daemon
```

仓库不提供手机签名。安装时在 DevEco Studio 中为目标手机配置本地调试签名，再用 Run 运行应用。请勿提交 DevEco 写入根目录 `build-profile.json5` 的签名配置。修改 Kotlin 代码后需重新运行 `gradle -p wave installWave`，再构建 HAP。仓库里的 `build.sh`、`install.py` 和 `bench.py` 面向开发板。

## 切换绘制路径

点图标默认进入压测，支持实时调节节点刷新量。切换到「浏览」即可看到播放音浪。推荐列表有 20 段本地静音视频，第 6、12、18 条播放时音浪持续更新，其他视频显示静态音浪。暂停或离开当前视频会卸载音浪组件。

```powershell
hdc list targets
$serial = '<目标设备序列号>'
hdc -t $serial shell "aa force-stop org.opi.feedbench"
hdc -t $serial shell "aa start -a EntryAbility -b org.opi.feedbench --pi browse 1 --pi compose 1"
hdc -t $serial shell "hilog -x -T FeedBench | tail -6"
```

把 `--pi compose 1` 改为 `--pi compose 0` 并重新冷启动可切换至 ArkUI 对照。两个模式都绘制 12 根音浪柱，使用相同的视频和动画时间函数。对照模式仍在同一个包含 Kotlin 运行时的包中运行。

## 主线程采样

从「推荐」上滑五次，日志出现 `WAVE clip=5 compose=1 animated=1` 后保持当前页。确保设备允许使用 hiperf。每次重启应用后重新读取主线程 TID。

```powershell
$tid = (hdc -t $serial shell "pidof org.opi.feedbench").Trim()
hdc -t $serial shell "hiperf stat -t $tid --no-inherit -d 5 -g hw-cpu-cycles:u,hw-instructions:u"
hdc -t $serial shell "hiperf record -t $tid --no-inherit -f 1000 -d 5 -s dwarf --callchain-useronly -e hw-cpu-cycles:u -o /data/local/tmp/feedbench-wave.data"
hdc -t $serial shell "hiperf report -i /data/local/tmp/feedbench-wave.data -s" > wave-stacks.txt
```

用户态 IPC 为指令数除以周期数。比较两组时保持视频、滑动时刻和测量窗口一致，并同时记录指令数和周期数。调试包保留 Kotlin 符号，可搜索 `BaseComposeScene#render`、`RootNodeOwner#draw` 和 `PlaybackWave`。

- [Wave.kt](wave/src/ohosArm64Main/kotlin/Wave.kt) 使用 Compose Canvas 和 withFrameNanos，动画状态在绘制阶段读取。
- [PlaybackBadge.ets](entry/src/main/ets/PlaybackBadge.ets) 根据启动参数挂载音浪，处理唱片和进度。
- [napi_init.cpp](entry/src/main/cpp/napi_init.cpp) 把 ArkTS 控制器创建请求传到 Kotlin/Native。
