# REDSHIFT 光源、投影与束光实拍

[打开 87 组同机位对照](全游戏灯光对照.html) · [第一人称 Helion 实战](qa/emitters/helion.jpg) · [飞行与跃迁](qa/emitters/flight_final.jpg) · [采样结果](qa/emitters/metrics.txt)

建议先看[激光落点](全游戏灯光对照.html#0-impact)、[按键](全游戏灯光对照.html#1-keys)、[门楣灯槽](全游戏灯光对照.html#1-aperture)、[配电柜](全游戏灯光对照.html#2-substation)、[煤气灯](全游戏灯光对照.html#3-mantle)和[桥上纸灯](全游戏灯光对照.html#4-bridge)。对照页直接读取同目录下的 qa 子目录。改前图是历史快照，复拍只用 after 或 led_post。

## 为什么拆开处理

- 发光表面控制相机直接看到的颜色和结构，受光面还取决于灯的位置、范围和遮挡。Frostbite 的物理渲染课程把自发光几何和与之配合的光源分开讨论。这里分别控制透镜出光和局部照明。 [Frostbite 课程与讲义，Sébastien Lagarde、Charles de Rousiers](https://seblagarde.wordpress.com/2015/07/14/siggraph-2014-moving-frostbite-to-physically-based-rendering/)
- CD Projekt Red 在介绍《赛博朋克 2077》Overdrive 时谈到密集霓虹、车灯、屏幕和阴影缺失引起的漏光。本次沿用 Godot Forward+，用局部阴影、短距离投光和已有灯池控制成本，未引入路径追踪。 [CDPR 技术访谈](https://www.nvidia.com/en-us/geforce/news/cyberpunk-2077-ray-tracing-overdrive-mode-interview/)
- 泛光用于模拟高亮向周边扩散。通过分级控制半径，让窄亮芯附近保留一些辉光，削弱远处的大面积雾白。Godot 的开源实现会对最高颜色通道做平滑阈值筛选，再限制泛光输入。这个上限只作用于泛光路径。 [Epic 关于多尺度泛光的说明](https://dev.epicgames.com/documentation/en-us/unreal-engine/bloom-in-unreal-engine) · [Godot 引擎着色器](https://github.com/godotengine/godot/blob/master/servers/rendering/renderer_rd/shaders/effects/blur_raster.glsl#L180-L203) · [Environment 参数](https://docs.godotengine.org/en/stable/classes/class_environment.html)
- 参考 three.js 在世界空间展开线段的做法和 VolumetricLinesUnity 的宽线表现，按项目现有的实例数据重写束光截面。相机看到的是带透视的窄光芯、色带和空气散射。光束仍由游戏命中射线决定长度。本次采用解析近似，没有逐光束做体积光线步进。 [three.js LineMaterial](https://github.com/mrdoob/three.js/blob/dev/examples/jsm/lines/LineMaterial.js) · [VolumetricLinesUnity](https://github.com/johannesugb/volumetriclinesunity)

本次复用项目已收录的 CC0 素材。灯罩用 [ambientCG Scratches 005](https://ambientcg.com/view?id=Scratches005) 和 [Surface Imperfections 001](https://ambientcg.com/view?id=SurfaceImperfections001) 调节透射、表面粗糙度与边缘磨损。枪焰、放电和击中闪光复用 [Kenney Particle Pack 的现有蒙版及来源记录](game/assets/arsenal/particles/SOURCES.md)。[ambientCG 授权说明](https://docs.ambientcg.com/license/) · [Kenney 原授权](game/assets/arsenal/particles/LICENSE.txt)

## 运行时改动

| 部位 | 实现与检查点 |
| --- | --- |
| LED 和灯带 | `emitter.gdshaderinc` 与 `fixture.gdshader` 使用以米为单位的灯罩坐标。灯珠、压条、暗边与侧壁有不同出光。小于像素的灯珠逐步合并。圆管与缺少规则面坐标的导入模型用视角、磨损和局部坐标近似。 |
| 空间站和飞船 | `relay_diode`、`relay_luminaire`、`relay_readout`、`relay_neon`、`relay_scanner` 覆盖按键、灯箱、吊顶、仪表、霓虹和安检。跑道、航道、应急灯与飞船功率仍由原状态驱动。仪器面板复用现有图集，保留实时导航。 |
| 投影和特效 | `relay_beam` 在投影锥和升降光柱接触不透明几何处按深度软化。枪口交叉面片使用蒙版，发动机喷口增加径向亮度过渡。投影和任务引导保留各自的方向与脉冲。 |
| 武器 | `arsenal_streak` 和旧版 `Fx.tracer` 共用 `beam_profile.gdshaderinc`。用屏幕导数拓宽亚像素光芯并降低峰值。Helion 复用一盏带阴影的短程聚光灯，按命中法线摆放，停止命中后在 0.16 秒内熄灭。两条射线继续复用原槽位。 |
| 维斯珀 | 路桩、橱窗标识、楼冠、车灯、轨道交通、室内纸灯和码头水下检修灯分开处理。湿面反射拒绝反向和超出街道范围的虚拟交点，避免负距离使反射异常放大。 |
| 布雾星 | 区分灯芯、反光碗、玻璃罩、透镜环纹、提灯和窗后暖光，按光源和环境调节泛光。 |
| 镜岚 | 纸灯、烛火、窗纸、天灯使用不同透射。附近补光最多 16 盏，随船、街区流送和坐标原点移动，白天回收。 |

## 同机位统计

将截图从左上起划分成互不重叠的 8×8 像素块，忽略边缘不完整块。用显示 RGB 计算块均值 Y′ = 0.213R + 0.715G + 0.072B。Y′ ≥ 180 计为亮块，三个通道各自的最大最小差均 ≤ 6 时再计为平色亮块。比例的分母是该组所有亮块。近白像素另按三个通道均 ≥ 248 统计。这些是本项目的画面检查阈值，不是物理照度或行业标准。

| 分组 | 镜头数 | 平色亮块数量，改前 → 改后 | 占亮块比例，改前 → 改后 |
| --- | ---: | ---: | ---: |
| 武器固定曝光测试场 | 3 | 73 → 0 | 4.82% → 0% |
| 空间站与飞船近景 | 15 | 16,991 → 2,088 | 56.71% → 12.92% |
| 维斯珀 | 37 | 626 → 231 | 5.07% → 2.17% |
| 布雾星 | 10 | 3,340 → 811 | 47.26% → 18.49% |
| 镜岚 | 11 | 18 → 22 | 2.52% → 1.09% |
| 空间站与飞船环境 | 11 | 1,756 → 1,494 | 22.26% → 20.62% |
| **合计** | **87** | **22,804 → 4,646** | **38.33% → 11.04%** |

全部亮块由 59,487 减至 42,101，近白像素由 117,891 减至 30,653。高光面积整体收窄，也存在局部增亮。镜岚的亮块从 714 增至 2,014，纸灯附近的木柱和石栏开始受光。布雾星的近白像素从 3,700 增至 5,502，主要集中在灯芯。部分船舱墙板也会被判作平色亮块。统计覆盖画面里的墙、天空和界面，未单独分割灯具。不同机位包含动态帧、压缩、曝光和同期其他场景改动，结果仅适用于这批样本。

## 验证与复现

用 Godot 4.8、Forward+ 和 NVIDIA GeForce RTX 5070 Ti Laptop GPU 实拍，全部 174 张图片解码成功，逐对核对尺寸。光束测试场冻结武器特效的时钟，延长曳光弹的测试显示时间以便观察。实际游戏仍使用原持续时间。独立实战测试涵盖护盾吸收、持续加热、过热关束和补光熄灭。安检屏、客舱灯、飞行对接、起飞、跃迁、重启、杯子受光和三颗星球往返通过。布雾星改前拍摄在保存全部图片并报告零失败后滞留在退出阶段，已关闭该测试进程。最终布雾星复拍正常退出。

- [武器测试](qa/emitters/arsenal_gpu.log) · [照明响应](qa/emitters/cup_response.log) · [飞行流程](qa/emitters/flight_gpu.log) · [地点往返](qa/emitters/travel.log)
- [空间站近景](qa/emitters/relay_after.log) · [空间站环境](qa/emitters/station_after.log) · [维斯珀](qa/emitters/vesper_after.log) · [布雾星](qa/emitters/brume_after.log) · [镜岚](qa/emitters/jing_after.log)

维斯珀 1920×1080、高画质、关闭垂直同步，每段计时 5 秒。最后一次市场、路口、天球广场平均分别为 109.32、124.99、92.49 FPS。广场最慢一帧为 160.6 毫秒，1% 低帧为 15.33 FPS。第一次市场测试因长帧造成移动距离不足，复测通过。多轮运行波动明显，缺少同负载下改前的实时帧率基线，无法据此判断性能增减。 [首次测试](qa/emitters/motion.log) · [复测](qa/emitters/motion_repeat.log) · [最终测试](qa/emitters/motion_review.log)

在项目根目录执行 `python tools/check_emitters.py` 可复核统计，需要 NumPy 和 OpenCV。用 Godot 启动以下脚本可复拍改后画面，公共参数为 `--path game --disable-vsync --audio-driver Dummy`，再加表中分辨率、固定帧率和 `--script res://tests/` 后接的内容。

| 镜头 | 分辨率与固定帧率 | 脚本与参数 |
| --- | --- | --- |
| 武器 | 1600×960，60 | `light_bench.gd -- after` |
| 空间站近景 | 1600×960，60 | `ch01_emitters.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 capture_set=led_post` |
| 空间站环境 | 1600×960，60 | `ch01_light.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 tag=led_post only=bridge,cabin,hold,hangar,hall,pub,gallery,checkpoint,tea,street,tracks` |
| 维斯珀 | 1600×900，30 | `vesper_optics.gd -- review emit_after` |
| 布雾星 | 1600×900，60 | `brumere_emitters.gd -- after` |
| 镜岚 | 1600×960，60 | `jinglan_photo.gd -- photo emitters after` |
| 维斯珀实时移动 | 1920×1080，不设固定帧率 | `vesper_motion.gd -- review` |
