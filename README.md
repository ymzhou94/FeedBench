# FeedBench

面向 OpenHarmony 的 ArkUI 短视频信息流基准。固定节点树，改变每次更新的状态数，观察局部刷新对 ArkUI、RenderService 和 UniRender 线程的影响。IPC 按 CPU 每周期执行的用户态指令数计算。

本分支用于 Orange Pi。HarmonyOS 手机请使用 [Compose 实验分支](https://github.com/ymzhou94/FeedBench/tree/compose)，支持在同一个调试包内比较 ArkUI 和 Compose 的主线程调用栈与 IPC。手机端需自行签名。

[下载签名 HAP](https://github.com/ymzhou94/FeedBench/releases/latest/download/FeedBench.hap) · [SHA-256](https://github.com/ymzhou94/FeedBench/releases/latest/download/FeedBench.hap.sha256) · [发布记录](https://github.com/ymzhou94/FeedBench/releases)

<p>
  <img src="entry/src/main/resources/base/media/coast.jpg" width="24%" alt="海岸日出">
  <img src="entry/src/main/resources/base/media/summit.jpg" width="24%" alt="雪山云海">
  <img src="entry/src/main/resources/base/media/city.jpg" width="24%" alt="城市夜景">
</p>

## 安装

- 应用面向 OpenHarmony 7.0（API 26），包名 `org.opi.feedbench`。发布包使用 OpenHarmony 公开测试证书签名，仅用于开发板测试。
- 采样脚本针对 Orange Pi 5 Ultra（RK3588，Cortex-A55 / A76）和 OpenHarmony 7.0.0.39 开发镜像，需要 HDC、Python 3、板端 `hiperf`、`hidumper`、`hilog` 和相应读取权限。
- 从同一个 Release 下载 `FeedBench.hap` 和 `FeedBench.hap.sha256`，放在仓库根目录。确认 HDC 只连接目标开发板。

```powershell
hdc list targets
if ((Get-FileHash .\FeedBench.hap).Hash -ne ((Get-Content .\FeedBench.hap.sha256) -split '\s+')[0]) { throw 'SHA-256 mismatch' }
python install.py
```

`install.py` 经 HDC 分块传输，在板端用 OpenSSL 校验后执行覆盖安装。已安装其他签名的同包名应用时，先核对签名和应用数据。

## 调节负载

1.2.0 的“推荐”包含 20 条本地作品，上下滑动可循环翻页。顶部可切换分类、查看选集和搜索。右侧可关注、点赞、查看评论、收藏和选集跳转，互动仅保存在本次运行中。底栏中间的按钮暂停或继续。当前页播放视频，相邻页预加载封面。每次只创建一个视频组件。

- **压测**默认每次更新 1024 项中的 128 项，目标 60 Hz。拖动底部滑杆实时改变更新量，保留节点实例、轮转起点和视频进度。点右下角“负载”调整参数，点“开始测试”重建场景并重新计时。
- **浏览**会移除压测特效并停止批量状态更新。滑杆用于视频定位。视频播放时封面以 30 Hz 为目标旋转，进度条约每半秒更新。海岸和城市另有一个以 60 Hz 为目标的自绘波形，热气球视频在第 5 秒加入波形，其他山野作品仅保留封面动画。波形是模拟动效，视频静音。

点击滑杆上方的“浏览”或“压测”切换。也可从冷启动直接进入浏览模式。接有多台设备时请给下列命令加上 `-t 设备序列号`。

```sh
hdc shell aa force-stop org.opi.feedbench
hdc shell aa start -a EntryAbility -b org.opi.feedbench --pi browse 1
```

比较主线程时请记录模式、视频序号和翻页时刻。浏览模式按需构建和复用视频卡片，用 ArkUI 局部更新和 RenderNode 模拟短视频界面，未接入网络推荐服务或 Compose 运行时。下文的 `bench.py` 使用压测模式。

| 目标 | 在面板上设置 |
|---|---|
| 隔离单项变化 | 选择静帧、透明度、1 个 |
| 高压局部刷新 | 点“极限压力”，再选“1/8”。每次更新 512 / 4096 |
| 极限全量更新 | 点“极限压力”。每次更新 4096 / 4096，直播特效和视频同时开启 |

极限档可能低于 1 Hz，触摸响应和截图可能延迟数秒。可用 `hdc shell aa force-stop org.opi.feedbench` 停止应用。

## 可重复采样

亮屏并解锁，在仓库根目录运行。每轮脚本仅重启 FeedBench，至少预热 5 秒，等工作负载开始更新后再采集计数，结束时关闭应用。采样时请勿操作界面。

```powershell
python bench.py
foreach ($k in 1,16,128,512) { python bench.py --nodes 1024 --dirty $k --video 0 --mixed 1 }
python bench.py --nodes 4096 --dirty 512 --seconds 12
python bench.py --nodes 4096 --dirty 4096 --seconds 12
```

| 参数 | 默认 | 含义 |
|---|---:|---|
| `--nodes` | 1024 | 可独立更新的状态数 N，范围 1–4096 |
| `--dirty` | 128 | 每次更新 K 个不同状态，范围 0–N。省略时取 128 与 N 的较小值 |
| `--hz` | 60 | 目标 1–60 Hz。DisplaySync 驱动，过载时跳过错过的时隙 |
| `--spread` | 1 | 0 连续，1 均匀分散。每次起点前进一项 |
| `--mixed` | 2 | 0 透明度，1 混合动效，2 直播特效 |
| `--video` | 1 | 0 静帧，1 本地静音循环视频 |
| `--seconds` | 5 | 3–45 秒，控制 PMU 采样窗口 |

只启动场景并保持运行，可使用以下命令。

```sh
hdc shell aa force-stop org.opi.feedbench
hdc shell aa start -a EntryAbility -b org.opi.feedbench --pi nodes 1024 --pi dirty 128 --pi hz 60 --pi spread 1 --pi mixed 2 --pi video 1
```

前 5 项是评论，随后为 35 个声波条、24 个飘心，超过 64 的部分为粒子。直播特效加入等级徽章、动态声波高度和多层星光。一个状态可以驱动多个绘制节点。固定 N、动效模式和背景，单独改变 K 可保持树结构。K 为 0 时更新时钟仍在运行，视频模式下解码与合成也会继续。

## 解读结果

每次测试写入 `results/<时间>/`，包括统计摘要 `summary.json`、原始 PMU 输出 `hiperf.txt`、窗口和应用日志 `app.txt` 以及合成或窗口时间戳。

- **线程 IPC**　通过 `hiperf stat` 同组采集 `hw-cpu-cycles:u,hw-instructions:u`，按线程和核型计算 Σinstructions / Σcycles。UniRender 模式下关注 `render_service` 主线程和周期数最大的 `RSUniRenderThre`。非统一渲染时关注应用内的 `RSRenderThread`。全局服务线程可能包含其他窗口开销。
- **节点数**　`ui_nodes` 为 WindowManager 返回的 UINodeCount，系统未返回时为空。`rs_canvas` 是统一渲染下采样结束后按应用 PID 和节点 ID 去重的 Canvas 节点数。K 只控制 @Trace 状态写入数，RS 可能合并事务、向祖先传播标记或跳过子树。
- **时钟与帧率**　`tick_hz` 来自应用累计日志。板上 `/etc/unirender.config` 为 `ENABLED_FOR_ALL` 时读取 `composer_hz` 与 `composer_p95_ms`，按 `/proc/timer_list` 的单调时钟筛选整屏时间戳。其他配置读取窗口的 `surface_hz` 与 `p95_ms`。时间戳不足时为 null。整屏合成可能包含视频和其他窗口。
- **比较方式**　各窗口起止时刻略有差异。建议每组重复多轮，同时看周期数、指令数、更新频率和合成间隔。比较版本时固定素材，并记录系统镜像、温度和调频策略。

## 从源码构建

在 Linux 上将仓库克隆到 OpenHarmony 源码根目录下的 `applications/standard/FeedBench`。构建使用源码树内的 API 26 SDK、Node 18、Hvigor 6.x 和 `developtools/hapsigner/dist`。需预先备好 JDK 17、Python 3 和 OpenHarmony 测试签名工具。脚本读取 `OpenHarmony.p12` 对应的测试密钥密码，仓库不附带密钥。

```bash
cd applications/standard/FeedBench
read -rsp 'OpenHarmony test keystore password: ' OHOS_TEST_KEY_PASSWORD
export OHOS_TEST_KEY_PASSWORD
bash build.sh
unset OHOS_TEST_KEY_PASSWORD
```

构建脚本先生成 Release HAP，再签名和验签。成品位于源码树的 `out/opi5ultra/FeedBench-public/`。运行基准前请自行确认系统的渲染模式，应用和脚本不会替换系统库或启用 UniRender。

## 测试素材

1.2.0 源码包含 20 段程序生成的竖屏动画和对应静帧，均为 480 × 848、MPEG-4 Part 2，应用无需网络。海岸 25 秒、24 fps，雪山与城市各 12 秒、25 fps，新增的 17 段各 10 秒、24 fps。1.1.1 发布包只有前三段。不同版本请分开采集基线。
