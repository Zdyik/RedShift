# REDSHIFT ｜ 街屋立面、窗内纵深与远景

先看 [三地实机对照](../../qa/evidence/town_facades/index.html)，再横移看 [维斯珀办公层，左旧右新](../../qa/evidence/town_facades/depth.mp4)、[镜岚木窗](../../qa/evidence/town_facades/jing.mp4) 和 [布吕梅尔街屋](../../qa/evidence/town_facades/brumere.mp4)。这是本机 QA 目录中的文件，仓库默认忽略该目录。镜岚与布吕梅尔的横移片段只展示改后，页面中另有静态对照。

## 问题和处理

在玻璃正面放一整张带家具的房间图，走到侧面时，后墙、家具和窗框会一起移动。即使换成更高分辨率，仍像贴在玻璃上的海报。远景的另一个问题是逐格更换随机窗图、过早移除楼层结构以及缺少连续的小尺寸纹理，会让远处的墙变成色块。两个问题要分开处理。

- **维斯珀**。沿视线求与房间盒子的第一个交点。根据命中位置分别显示侧墙、天花、地面或原来的后墙。大玻璃的办公层和套房加了独立的家具层、地面接触暗部与柔和倒影。普通窗也按房间边界重新投影。正面看玻璃反光，横移看遮挡次序，仰看能露出吊顶。
- **镜岚**。保留屋檐、门扇、木柱、窗台和局部真实窗框，用木作、粉墙、青瓦、石砌图重做封闭楼层。用窗洞遮罩把可见的深色开口与窗纸、实体遮板分开。真实窗框在前，窗后约 2.45 米处投影室内。给柱边灰墙加了随像素覆盖渐变的遮光。调整远塔投影和檐口保留条件，避免跨过 317 米的细节层级边界时整面突然发白。
- **布吕梅尔**。五城街屋按原有建筑位置分配砖、浅石、工业窗和尖拱立面。近处从开口看进约 2.86 米的虚拟房间，保留原有的商铺独立逻辑。窗灯、帘布、外墙积污和玻璃的明暗分开计算。跨四级细节保持同一栋楼的位置、风格和分窗。
- **远观**。每层纹理数组容纳四层楼、每层四开间的连续图案。先在连续墙面坐标上求导，后做窗格分段、反转与凹凸偏移。用显式梯度和各向异性过滤选择 mip，按屏幕占比淡出细小法线、单窗灯色和房间视差，保留整栋建筑的明暗节奏。另为 20 项原有贴图补开 mipmap。没有全局强制最高分辨率或关闭过滤。

主要代码在 [立面及窗洞](../../game/shaders/town_front.gdshaderinc)、[室内相交](../../game/shaders/room_volume.gdshaderinc)、[维斯珀室内](../../game/shaders/vesper/suite.gdshaderinc)、[镜岚](../../game/worlds/jing/architecture.gdshader) 与 [布吕梅尔](../../game/worlds/brumere/facade.gdshader)。

## 资料和采用的做法

- Insomniac 对《漫威蜘蛛侠 2》远景建筑简化的讲解强调了远处仍可辨识的窗和建筑结构。这里沿用保留关键轮廓与窗列的思路，并按本项目的镜头检查切换点。[GDC 2024 演讲介绍](https://gdcvault.com/play/1034403/Applied-Mesh-Analysis-Automating-Distant) · [配套讲稿，第 73 页起](https://media.gdcvault.com/gdc2024/Slides/GDC%2Bslide%2Bpresentations/Kircher_Scott_Applied_Mesh_Analysis.pdf#page=73)
- 室内映射的核心是从表面开口沿观察方向求交。历史街屋使用带透视的室内图重投影，大玻璃另算各面和前景。参考了原论文和开源 Godot 实现。[Joost van Dongen 论文](https://www.proun-game.com/Oogst3D/CODING/InteriorMapping/InteriorMapping.pdf) · [Rytelier 的 Godot 4 示例](https://github.com/Rytelier/Godot-4-interior-mapping-shader-no-cubemap)
- 开源 Terrain3D 的着色器展示了如何处理导数，GPU Gems 解释了分块寻址与过滤的关系。这里用整张立面和各层独立的 mip 链，降低窗格边界的串色风险。[Terrain3D 着色器](https://github.com/TokisanGames/Terrain3D/blob/main/src/shaders/main.glsl) · [GPU Gems 2 第 12 章](https://developer.nvidia.com/gpugems/gpugems2/part-ii-shading-lighting-and-shadows/chapter-12-tile-based-texture-mapping) · [Godot Texture2DArray](https://docs.godotengine.org/en/stable/classes/class_texture2darray.html)
- 参考 Apple 开发视频的官方文字稿，颜色在校正时按线性亮度插值，遮罩保留数据通道，近距离的额外采样按覆盖范围淡出。视频部分依据公开文字稿和讲稿，未逐帧核看完整演示。[WWDC21 纹理处理](https://developer.apple.com/videos/play/wwdc2021/10157/) · [WWDC20 采样开销](https://developer.apple.com/videos/play/wwdc2020/10603/)

## 美术来源

本目录保留了 16 张由内置 `image_gen` 生成的原图和 [逐图提示词与透明背景设置](prompts.json)。没有移植参考游戏的画面或第三方项目美术。新增图案不含中文，场景原有的中文招牌仍保留。

| 用途 | 原图 |
| --- | --- |
| 镜岚立面 | [雪松](jing_cedar.png) · [朱漆](jing_cinnabar.png) · [墨木](jing_ink.png) · [青绿](jing_jade.png) |
| 布吕梅尔立面 | [浅石](brume_linen.png) · [红砖](brume_clay.png) · [厂房](brume_mill.png) · [尖拱](brume_gothic.png) |
| 城楼与屋顶 | [城台](bastion.png) · [望楼](watch.png) · [筒瓦](pan_tiles.png) |
| 窗内 | [镜岚](jing_rooms.png) · [布吕梅尔](brume_rooms.png) · [侧墙](partitions.png) · [吊顶](soffits.png) · [家具透明层](interior_props.png) |

[打包工具](pack.cjs) 将 8 张立面共 128 个开间校准到墙面网格。立面 RGB 存颜色，A 存灯光覆盖。凹凸图 RG 存坡度，B 存内凹深度，A 存窗洞。打包后的 [9 个游戏贴图数组](../../game/assets/town_facades) 在本机导入缓存中共约 32 MiB。这是文件大小，不能直接当作运行时显存或帧耗时。

## 实机检查

Godot 4.8，Vulkan Forward+，RTX 5070 Ti Laptop GPU，1600 × 900，远景测试启用 TAA。所有 Godot 实例顺序运行。页面有 39 组改前改后、12 张其他城市补拍、1 组同机位远塔切换和 3 段静音侧移。视频往返播放，用于检查空间关系，播放帧率不代表实际游戏帧率。

- 几何和贴图检查通过。镜岚 198 个网格样例、布吕梅尔 5 城 15 个街区的 57 栋街屋，检查了不同细节层级、纹理层数、尺寸和 mip。镜岚工艺与风化测试通过，维斯珀 6 区、8 个入口方向及楼层通行测试通过。
- 固定相机只改变场景加载位置，核对 [316 米](../../qa/evidence/skyline/town_jing_after/lod316.png) 与 [318 米](../../qa/evidence/skyline/town_jing_after/lod318.png)。远塔明暗保持连续，细小装饰仍有变化。
- [完整测量数据](../../qa/evidence/town_facades/metrics.json) 覆盖 11 个慢转局部。每组 19 帧，每隔三帧重投影对齐，共 16 对。下表的色差异常率指两帧 RGB 各通道差值的最大值与最小值之差超过 10 的采样占比，亮度差为平均绝对误差，对比度为首帧亮度标准差。三者都按 8 位图计算，数值只代表选取的区域，不能等同于整幅画面的主观质量。

| 机位 | 色差异常率，改前 → 改后 | 亮度差，改前 → 改后 | 对比度，改前 → 改后 |
| --- | --- | --- | --- |
| 镜岚远塔 | 0.1958% → 0.1253% | 0.61 → 0.64 | 19.34 → 19.45 |
| 镜岚沿街侧望 | 0.1351% → 0.2056% | 1.54 → 1.38 | 44.04 → 47.53 |
| 镜岚高台 | 0.0636% → 0.0834% | 1.02 → 1.09 | 19.85 → 20.87 |
| 布吕梅尔院落 | 0.0029% → 0% | 0.66 → 0.65 | 11.86 → 17.61 |
| 布吕梅尔码头 | 0% → 0% | 0.42 → 0.42 | 5.18 → 6.38 |

**已知局限**　这些房间供室外透窗观察，未增加可进入的楼层。近看家具仍为分层图像，贴着玻璃横看会露出投影局限，远处小于一像素的细节会融合。镜岚沿街侧望的红柱、灰墙交界和高台仍有少量彩色跳动。布吕梅尔的改前与改后日志均有底层 `OpVectorExtractDynamic is not supported yet` 提示，本次截图通过，未见对应的脚本或着色器编译失败。

## 复现

1. 在仓库根目录执行 `node tools/town_facades/pack.cjs`。可将 FFmpeg 路径作为第一个参数。运行 `godot --headless --path game --import` 导入。
2. 逐条运行 `godot --headless --path game --fixed-fps 60 --script res://tests/town_facades.gd -- photo`。同样的命令分别换成 `jinglan_artisan.gd`、`jinglan_wear.gd`、`vesper_access.gd`。
3. 画面测试用 `godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --audio-driver Dummy --script res://tests/jing_skyline.gd -- photo town tag=after`。再换成 `brumere_skyline.gd`。两次标准输出分别保存为 QA 目录下的 UTF-8 文件 `jing_after.log` 和 `brumere_after.log`。两张地图各加一次 `slide` 另拍侧移，镜岚再单独加一次 `boundary`。用 `brumere_fronts.gd` 补拍其他四城。维斯珀使用 `vesper_depth.gd` 和用户参数 `-- review tag=after motion`。
4. 改前数据要用改前版本配同机位脚本和 `tag=before` 另录。这个标签只设置输出文件夹，不会回退游戏代码。保留两套实测数据后，运行 `node tools/skyline_metrics.cjs --town-facades` 和 `node tools/town_facades/videos.cjs`。后者校验帧数、编码并解码检查视频，将 [页面模板](index.html) 复制到 QA 目录。

