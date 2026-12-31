# 高楼远景的泛白、虚化和色闪

[21 组原图与 15 个测量区](qa/evidence/skyline/index.html)　·　[转镜慢放](qa/evidence/skyline/motion.mp4)　·　[四地总览](qa/evidence/skyline/compare.jpg)

## 观察标准与外部资料

我以日间曼哈顿楼群和雾中写字楼的实拍为参照。看近、中、远三排建筑时，先看楼顶能否从天空中分出来，再看同一栋楼的受光面、背光面和窗带。距离越远，先消失的应当是窗框和高光上的细节，随后才是楼层的明暗分界。雾天和逆光仍应允许远处轮廓逐渐隐去。这是美术判断，未做相机曝光标定。类似视角可参看[纽约帝国大厦南望的照片](https://commons.wikimedia.org/wiki/File:New_York_City_Taken_on_Empire_State_Building_South.jpg)和[伦敦金丝雀码头的雾景](https://commons.wikimedia.org/wiki/File%3ALondon_MMB_%C2%BB0G7_Canary_Wharf.jpg)。

- **分清雾光和采样问题。** Guerrilla 介绍了 Decima 的高度雾和两帧抗锯齿。Epic 的 City Sample 展示了远处楼面细节小于像素时的丢失问题。这里把空气透视、重复纹样的采样和镜头锐化分开验证。[Decima 技术演讲](https://www.guerrilla-games.com/read/decima-engine-advances-in-lighting-and-aa) · [Epic 的 TSR 城市示例](https://dev.epicgames.com/documentation/unreal-engine/temporal-super-resolution-in-unreal-engine?lang=en-US)
- **先让交给 TAA 的信号稳定。** Remedy 在 Northlight 技术演讲中讨论了高方差信号给时域重建带来的问题。GPU Gems 给出了按屏幕导数估算滤波宽度的思路。窗格这种周期图案可以直接对像素覆盖的区间求面积，横向与纵向分别计算。[Remedy 演讲第 55 页](https://media.gdcvault.com/gdceurope2016/presentations/Aalto_Tatu_Towards_Cinematic_Quality.pdf#page=55) · [GPU Gems 第 25 章](https://developer.nvidia.com/gpugems/gpugems/part-iv-image-processing/chapter-25-fast-filter-width-estimates-texture-maps)
- **保护连续轮廓，限制孤立亮点。** 对照了 AMD FSR 2 的局部亮度判断以及开源镜面抗锯齿示例。结合本项目现有采样，检查亮点在横纵两个方向上是否都孤立，降低过窄高光与色差的增益。项目仍走 Godot 原有的抗锯齿路径，未接入第三方渲染器。[FSR 2 源码](https://github.com/GPUOpen-Effects/FidelityFX-FSR2/blob/master/src/ffx-fsr2-api/shaders/ffx_fsr2_lock.h) · [Specular Antialiasing 示例](https://github.com/cyrillajarge/specular-antialiasing) · [Godot 抗锯齿说明](https://docs.godotengine.org/en/latest/tutorials/3d/3d_antialiasing.html)
- **城市布光。** 参考 Insomniac 在 GDC 介绍的城市布光流程，将窗灯分布和室外雾光分别控制。公开视频直接播放超时，使用了演讲简介和配套讲义。这个项目里的窗灯算法为本地实现。[GDC 视频页面](https://www.youtube.com/watch?v=HnguuY9IRro) · [曼哈顿布光讲义](https://media.gdcvault.com/gdc2019/presentations/halperin_xray_marvels_spider-man_procedural.pdf#page=69)

## 四地改动

| 地点 | 发现的问题 | 已做的处理 |
| --- | --- | --- |
| 空间站 | 楼层切换时窗格和亮灯重新排布。灰白雾光抬高暗部，斜视窄窗台会跳白 | 分层立面与整栋简模共用楼层、朝向、楼型和灯位计算。街区切换加入进出距离差。按像素面积积分窗格和窄窗台，远处金属压条向底材过渡，限制阴影范围外的高光。仅在原有空间站镜头处理中约束孤立色差 |
| 维斯珀 | 雾色过亮，远窗、霓虹灯带、楼顶信号灯与夜景颗粒互相干扰 | 减少楼体上的过量雾光。窄窗渐变到现有 `city.png` 的预过滤层级，沿墙面真实投影取样。统一信号灯节奏，降低亚像素灯带的能量。降低夜景抖动，保护连续边线 |
| 布吕梅尔 | 俯瞰时街面雾和城市雾叠加。玻璃窗、屋瓦和黄铜反光容易在像素间跳色 | 按镜头高度调节城市雾层，保留街道雨雾和远处空气透视。对窗格、百叶、屋瓦分别滤波，限制窄反光。镜头锐化主要作用在明暗上 |
| 镜岚 | 约 317 米外的简化屋顶丢掉飞檐轮廓，晴天高塔阴面偏白 | 保留大型屋顶的弯曲外缘和檐下暗面，窗纸与瓦面按投影大小过渡。仅晴天调整城镇空气透视，在 650 到 985 米范围渐变回野外设置，保留晨雾与落日 |

没有新增全屏渲染通道。主要改动在材质、已有的后处理和远景模型上。复用原有的贴图资源，未增加外部素材依赖。

## 转镜测试

固定光心，每帧偏转约 1/3 像素。每个机位记录 19 帧中央 768 × 432 区域的 RGB8 原始像素。用相机焦距和转角把第 1 帧与第 4 帧、第 2 帧与第 5 帧依次对齐，双线性取样，共 16 对。尽量避开人物、交通和水流。未对个别闪烁最严重的帧进行剔除。

统计两个像素的红、绿、蓝变化量，取三者最大值减最小值作为色差。若三通道同时增亮 20 级则色差为零，若红色增加 8 级、蓝色减少 6 级则色差为 14。大于 10 级的样本计入「大幅色差」。阈值是本次回归测试的约定。这里的色差反映帧间变色，并非色彩科学中的 ΔE。明暗误差是按 Rec.709 权重得到的 8 位显示亮度平均绝对差。对比度为首帧亮度标准差。

| 取样区 | 大幅色差占比 | 平均色差 | 明暗误差 | 对比度 |
| --- | ---: | ---: | ---: | ---: |
| [空间站 · 地面长街](qa/evidence/skyline/index.html#station_avenue) | 6.9801% → 5.5003% | 3.848 → 3.297 | 4.865 → 4.722 | 70.23 → 68.96 |
| [空间站 · 高架街谷](qa/evidence/skyline/index.html#station_canyon) | 4.0509% → 2.1575% | 2.609 → 2.122 | 2.489 → 2.510 | 42.58 → 44.94 |
| [空间站 · 长街远景](qa/evidence/skyline/index.html#station_distant) | 5.1803% → 3.6180% | 2.817 → 2.428 | 2.689 → 2.775 | 44.24 → 52.13 |
| [空间站 · 四层街区](qa/evidence/skyline/index.html#station_tower4) | 1.0387% → 0.8326% | 1.318 → 1.243 | 2.358 → 2.345 | 35.01 → 37.26 |
| [空间站 · 五层街区](qa/evidence/skyline/index.html#station_tower5) | 1.6595% → 1.2542% | 1.646 → 1.526 | 2.496 → 2.414 | 36.90 → 37.04 |
| [空间站 · 六层街区](qa/evidence/skyline/index.html#station_tower6) | 1.2875% → 1.1132% | 1.621 → 1.558 | 2.720 → 2.757 | 37.34 → 41.02 |
| [维斯珀 · 长街灯带](qa/evidence/skyline/index.html#vesper_avenue) | 0.2401% → 0.1853% | 1.111 → 1.075 | 1.004 → 0.994 | 21.15 → 25.24 |
| [维斯珀 · 商务区俯瞰](qa/evidence/skyline/index.html#vesper_district) | 1.4996% → 0.8203% | 1.546 → 1.296 | 1.172 → 1.154 | 19.12 → 24.45 |
| [维斯珀 · 高空楼群](qa/evidence/skyline/index.html#vesper_zenith) | 0.4522% → 0.3579% | 1.252 → 1.123 | 1.174 → 1.263 | 19.48 → 25.72 |
| [布吕梅尔 · 钟楼长街](qa/evidence/skyline/index.html#brumere_avenue) | 0.0451% → 0.0143% | 0.792 → 0.622 | 0.919 → 0.651 | 11.34 → 13.37 |
| [布吕梅尔 · 雾中钟楼](qa/evidence/skyline/index.html#brumere_terrace) | 0.0000% → 0.0000% | 0.493 → 0.479 | 0.746 → 0.456 | 4.58 → 7.74 |
| [布吕梅尔 · 屋顶俯瞰](qa/evidence/skyline/index.html#brumere_roofs) | 0.0078% → 0.0072% | 0.547 → 0.517 | 0.735 → 0.472 | 2.75 → 4.93 |
| [镜岚 · 远塔与飞檐](qa/evidence/skyline/index.html#jing_pagodas) | 0.2201% → 0.1927% | 0.630 → 0.665 | 0.688 → 0.615 | 18.03 → 19.34 |
| [镜岚 · 高台侧望](qa/evidence/skyline/index.html#jing_tower) | 0.0591% → 0.0591% | 0.828 → 0.905 | 1.033 → 1.017 | 17.79 → 19.85 |
| [镜岚 · 城镇俯瞰](qa/evidence/skyline/index.html#jing_district) | 0.0000% → 0.0000% | 0.346 → 0.359 | 0.379 → 0.368 | 20.94 → 20.08 |

- 15 处等权平均，大幅色差占比从 **1.515% 降至 1.074%**，相对下降约 **29.1%**。12 处下降，3 处持平。平均色差从 1.427 降至 1.281。镜岚三处的平均色差仍略升。
- 首帧对比度在 13 处提高，横向相邻像素的平均明暗差在 14 处提高。空间站长街、街谷、六层街区和维斯珀高空楼群的帧间明暗误差略升。转镜时仍可能看到极细亮边有抖动。单次缓慢转镜不能代表快速飞行、跨街区加载或所有天气。
- 镜岚首次采集时瀑布模块未完成，相关结果已排除。最终用 `899a0c7` 中的 `architecture.gd`、`architecture.gdshader` 和 `daylight.gd` 组成独立只读资源包，改前组在加载场景前挂载。改后组直接读取工作区。已核对文件摘要与五个机位的绘制次数。两组沿用相同的水景与植被版本。

## 性能和复现

Godot 4.8 Forward+，Vulkan，RTX 5070 Ti Laptop。高画质拍摄开启 TAA，关闭垂直同步，固定 30 步每秒。每次移动到机位后预热 22 帧，再取 24 帧里排序后的第 13 个 GPU 渲染时间。计时结束后才读取像素。下表按各机位计时取地图中位数，绘制调用按同一机位逐一核对。

| 地图 | 机位 | 改前 → 改后 GPU 毫秒 | 绘制调用 |
| --- | ---: | ---: | --- |
| 空间站 | 7 | 5.90 → 5.52 | 每处相同 |
| 维斯珀 | 5 | 2.93 → 2.95 | 每处相同 |
| 布吕梅尔 | 4 | 6.03 → 6.18 | 每处相同 |
| 镜岚 | 5 | 5.67 → 6.63 | 每处相同 |

镜岚黄昏第一次为 7.51 → 13.24 毫秒。交换运行顺序复测，黄昏为 6.92 → 8.22 毫秒，五处中位数为 5.86 → 5.81 毫秒。两次都在黄昏看到额外开销，不能据此判断全部来自建筑。后台负载、场景加载和同一工作区内的其他渲染工作都会影响短测。这些数据无法推算全程帧率。

空间站和维斯珀额外拍摄了 12 张中画质静帧，日志均记录 `TAA false`。仅作视觉检查，未计入动态降幅。维斯珀首次中画质截图后退出无响应。测试脚本把清理推迟到下一次主循环，重跑后正常退出。

### 复查方法

1. 在项目根目录用本机 Godot 顺序运行测试，每次等上一个窗口完全退出。以下为改后命令。复查其他基线时先确保对应版本已经加载，然后使用 `tag=before`，标签仅控制输出位置。已有结果如需保留，请先复制到单独目录。
2. 运行 `node tools/skyline_metrics.cjs`。该工具检查分辨率、TAA、焦距与帧数，逐区计算并写入 `qa/evidence/skyline/metrics.json`。本地对照页和预览视频是本轮拍摄的快照。
3. 只看静帧可加 `stills`。空间站和维斯珀中画质使用 `q=1 stills`，输出目录会加 `_q1`。转镜视频取自原始序列，按每秒 10 帧播放，每段循环两遍。为避免色度抽样混合相邻像素，编码前用最近邻把每个原始像素放大至 2 × 2。量化统计完全使用编码前的 RGB8 数据。

```powershell
$godot = 'D:/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe'
$common = @('--path','game','--audio-driver','Dummy','--windowed','--resolution','1600x900','--fixed-fps','30','--disable-vsync','--script')
$dir = 'qa/evidence/skyline'
New-Item -ItemType Directory -Path $dir -Force | Out-Null
& $godot @common res://tests/ch01_skyline.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 tag=after *> "$dir/station_after.log"
& $godot @common res://tests/vesper_skyline.gd -- review tag=after *> "$dir/vesper_after.log"
& $godot @common res://tests/brumere_skyline.gd -- tag=after *> "$dir/brumere_after.log"
& $godot @common res://tests/jing_skyline.gd -- photo tag=after *> "$dir/jing_after.log"
```
