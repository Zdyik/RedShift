# 布雾星 · 物体交界处的光影与材质

[打开实机对照页](tools/brumere_contact.html)　[返回星球说明](BRUMERE.md)

推荐先看[钢轨接头](tools/brumere_contact.html#paired/fishplate)、[架空的树根](tools/brumere_contact.html#paired/root_edge)和[灯柱底座](tools/brumere_contact.html#paired/lamp_foot)。拖动滑块看同机位改动，按空格切换，点击画面放大。想单看光影的作用，可直接开[车轮遮蔽开关](tools/brumere_contact.html#study/wheel_on)与[林地遮蔽开关](tools/brumere_contact.html#study/masked)。前后对照还包含几何和材质变化。

## 看实物时，先分清四件事

1. **光能从哪里来。** 阴天的石板从上方很大一片天空接收光。紧靠墙脚，一侧能看见的天空变少，向外走几厘米就能重新看见一部分。漫反射表面接收的天空辐照度取决于各个方向的亮度、可见性和入射角余弦。天空亮度均匀时，可以用余弦加权的半球可见率估计这个比例。树根横跨一个坑，底下仍有侧光。用整棵树的包围盒压黑坑底会抹掉这个线索。[GPU Gems 3，第 12 章](https://developer.nvidia.com/gpugems/gpugems3/part-ii-light-and-shadows/chapter-12-high-quality-ambient-occlusion)
2. **遮挡处还剩什么颜色。** Goral 等人在漫射白光下拍摄实物模型，图 9b 中背墙、顶面和底面能看到相邻表面反射来的颜色。木桌可向浅色杯底回填暖光，石板旁的色偏取决于环境。不能先定一条纯黑或冷蓝的接缝，再套到所有材质上。[实物照片与多次漫反射实验](https://www.cs.rpi.edu/~cutler/classes/advancedgraphics/S23/papers/goral_radiosity_84.pdf)
3. **物体离承托面有多远。** 面光源下，遮挡物离承影面越近，半影通常越窄。货车底盘投下宽而软的阴影，车轮压地处仍有一道很短的深色过渡。这个现象和天空光被遮挡相关，但两者的光源与计算方式不同。[NVIDIA 的接触硬化软阴影推导](https://developer.download.nvidia.com/shaderlibrary/docs/shadow_PCSS.pdf)
4. **材质有没有真的变湿。** 多孔材料吸水和表面水膜会同时改变散射和反射，暗土在掠射方向也可能出现亮斑。潮线应沿积水、渗水或泥土堆积的位置走，离地的根须和干燥的柜台脚不应共享同一种潮痕。[Jensen 等，Rendering of Wet Materials](https://diglib.eg.org/items/67f592b4-f58f-4893-8f63-2cbd81534558)

## 大型游戏和开源实现给出的取舍

| 公开资料 | 与本场景相关的做法 | 布雾星的取舍 |
| --- | --- | --- |
| [《最后生还者 第二部》光照技术，第 5 节](https://history.siggraph.org/wp-content/uploads/2022/08/2020-Talks-Doghramachi_Lighting-Technology-of-The-Last-of-Us-Part-II.pdf#page=2) | 阴天主要依赖间接光，利用不同方向上的命中距离控制探针漏光 | 在野外离线记录物体上下轮廓。屏幕外的岩石也能参与附近地面的遮蔽计算 |
| [《神秘海域 4》技术美术分享，Micro Shadow](https://advances.realtimerendering.com/other/2016/naughty_dog/NaughtyDog_TechArt_Final.pdf)与[《使命召唤：二战》材质分享](https://advances.realtimerendering.com/s2018/MaterialAdvancesInWWII.pdf#page=36) | 区分表面微起伏与几何尺度的遮挡，考虑法线、可见角度和入射方向 | 碎石的法线和凹处由扫描材质提供，枕木、扣件和轨底的边界由实际模型位置决定 |
| [Activision 的 GTAO 研究](https://research.activision.com/publications/archives/atvi-tr-16-01practical-realtime-strategies-for-accurate-indirect-occlusion)与[Intel XeGTAO 开源实现](https://github.com/GameTechDev/XeGTAO/blob/master/README.md) | 处理间接光遮挡、多次反射、薄物体和采样半径带来的误差 | 缩小宽域遮蔽半径，降低对直射光的影响。细部另算，保留间隙透光和木纹 |

这些资料用于选择近似算法。项目沿用 Godot Forward+ 的阴影、SSAO 和高画质的 [SSIL](https://docs.godotengine.org/en/stable/classes/class_environment.html#class-environment-property-ssil-enabled)。没有移植其他游戏的着色器，也没有把近场近似当作实时光追、探针系统、PCSS 或 GTAO。柜台和支脚处的少量暖色来自手调的分通道透射比例，随周围物体变化的反射色仍受屏幕可见范围限制。

## 六组可复查的改动

| 检查位置 | 落点、光影与材质 |
| --- | --- |
| [树根和石块](tools/brumere_contact.html#paired/roots) | 从模型的上下轮廓区分贴地、悬起和埋入三种情况。泥土一侧算天空遮挡、窄缝和湿润过渡，物体一侧从实际地形三角面取接地高度。刚性石块、倒木允许局部架空，柔性根须只作有限贴合。 |
| [墙脚和路缘](tools/brumere_contact.html#paired/curb) | 墙身与铺地共用墙段位置，水痕随立面向下过渡。道路侧按相邻街区有无路缘判断遮挡，车站开口和穿越铁路的位置留空。 |
| [灯柱与长椅](tools/brumere_contact.html#paired/bench_foot) | 灯柱底座有螺栓、套座和局部氧化。每个椅架按两只支脚计算接地，保留两脚之间见光的石板。 |
| [手推车和货箱](tools/brumere_contact.html#scene/lantern) | 车身和轮胎分开投影，行李箱由底钉支撑。篮筐和提灯原先按箱盖锁扣最高点摆放，改按木板面摆放，消除约 16 毫米的悬空。 |
| [茶具和货架](tools/brumere_contact.html#paired/tea_rim) | 根据杯底、托盘和货物的支承轮廓缩紧暗部。修正勺子、杯柄和液面相交。深度检查使阴影在搁板边缘和板缝处停止，乘色保留底下的木纹。 |
| [钢轨与道砟](tools/brumere_contact.html#paired/fishplate) | 钢轨留约 3 毫米伸缩缝，接头有夹板、螺栓和支承件。枕木网格与道床着色共用位置和宽度，边缘加入凸起的碎石，轨顶高度和通行碰撞保持原值。 |

新增的实物材质来自 Amal Kumar 的 [Gravel Stones](https://polyhaven.com/a/gravel_stones)，由 Poly Haven 按 [CC0](https://polyhaven.com/license) 发布。已本地接入四张 2048 × 2048 贴图，分别提供颜色、法线、遮蔽与粗糙度、位移。[文件用途和来源记录](game/worlds/brumere/nature/trackbed/SOURCES.md)

## 范围和已知局限

- [离线生成器](game/tests/brumere_contact_bake.gd)把岩石、树桩、倒木、根系等处理成 28 个 160 × 160 的样本，包含六块大石头的三种埋深。每个采样点沿 16 个方位估计被遮住的仰角区间。用上下界的正弦平方之差近似余弦加权遮挡，另存贴合度和潮湿过渡。树干底部使用近似截面，复杂镂空结构会损失部分层次。
- [地形索引](game/worlds/brumere/contact_pages.gd)复用 64 个边长 96 米的页面。每页有 4 米边界，最多 150 个实例，每个 2 米小格保留最多四个轮廓。[地面采样](game/worlds/brumere/contact_field.gdshaderinc)会核对相邻页面坐标。密集堆叠时优先保留较大的结构，各轮廓取较强的遮挡，避免反复压黑。高画质在 11 至 24 米间淡出这层效果，中低档保留较简化的接地表现。
- [柜台](game/worlds/brumere/counter_contact.gdshader)和[街道支脚](game/worlds/brumere/occlusion.gdshader)从深度重建承托点，在承托面法线方向上测间隙。柜台从 1.4 至 3.8 毫米、街道从 2.5 至 9 毫米逐渐取消错层投影。这些局部乘色仍会影响已经照亮的像素，不是严格的能量守恒解。
- [环境参数](game/worlds/brumere/weather.gd)中，SSAO 对直射光的影响由 0.46 调到 0.22，野外与城区半径分别从 0.93、0.62 降到 0.81、0.51。这样能减少宽域遮蔽、局部接触和材质自带阴影在同一处叠加。

## 实机复核

Godot 4.8 stable，Forward+ Vulkan，RTX 5070 Ti Laptop，1600 × 900，关闭垂直同步。相同路线预热 28 帧后记录 360 帧。每档一次，单位为毫秒，数值越低越好。

| 版本与日志 | 帧时间中位数 | 第 95 百分位 | 最慢帧 |
| --- | ---: | ---: | ---: |
| [改前高](qa/evidence/brumere/contact/baseline.log) | 8.241 | 9.208 | 10.336 |
| [改后高](qa/evidence/brumere/contact/high.log) | 8.148 | 10.538 | 11.430 |
| [改后中](qa/evidence/brumere/contact/medium.log) | 5.808 | 6.602 | 7.306 |
| [改后低](qa/evidence/brumere/contact/low.log) | 5.835 | 6.895 | 7.730 |

高画质中位数接近，慢帧有代价，P95 增加约 1.33 毫秒。短测不能推断整张地图的帧率，也不足以比较中低档的细小差异。40 组前后对照与改后三档各 45 个视角均使用场景实时光照。风、列车等仍在运动，不能把两张图片逐像素相减当作纯光照差值。

- 地形检查在取样位置找到 7,736 个有接触数据的小格。将世界原点平移 512 米后[复拍同一树根](tools/brumere_contact.html#study/rebased)，未见接地轮廓滑移。另对两种车轮、椅脚和铜铃做了开关对照。
- [木构件检查](qa/evidence/brumere/contact/joinery.log)覆盖 15 块木板、36,772 个三角形。[线路检查](qa/evidence/brumere/contact/routes.log)通过全部 15,829 个节点和 147,996 次射线检测。[跨城步行](qa/evidence/brumere/contact/crossing.log)从雾铎到烬堡全程 24.64 公里，原点移动 24 次，未丢失地面或卡住。

### 复拍命令

在项目根目录执行，用本机的 Godot 4.8 控制台程序替换 `godot`。先完成资源导入。只有替换岩石或根系网格后才需要重新生成离线数据。复拍会更新本机对照页使用的改后截图，旧版截图保留在 `before` 目录。

```powershell
godot --path game --headless -s res://tests/brumere_contact_bake.gd
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_contact.gd -- full walk probe
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_contact.gd -- full walk quality=medium
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_contact.gd -- full walk quality=low
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_contact.gd -- pads
```
