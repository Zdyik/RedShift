# 布雾星的制造痕迹与日常磨损

[打开实机对照页](qa/evidence/brumere/craft/index.html) 可以查看 109 组同机位前后画面和 3 张距离测试。左右拖动分隔线，点「放大 2.5×」后移动鼠标可看局部。单击下方链接可看 1600 × 900 的原始帧。网页只供工程验收，游戏内仍使用英文。

建议先看[长椅端部](qa/evidence/brumere/craft/index.html#bench_end)、[货车侧板](qa/evidence/brumere/craft/index.html#rail)、[票柜](qa/evidence/brumere/craft/index.html#file)、[道岔基座](qa/evidence/brumere/craft/index.html#lever_base)和[投信口](qa/evidence/brumere/craft/index.html#rim)。要在现场观察，可以从雾铎车站广场往售票亭走，贴着柜台斜看黄铜铃与台沿，再去广场东侧长椅和货车旁。道岔工具位于北线信号楼外。

## 从轮廓到反光

| 观察位置 | 这一轮的处理 | 仍可看出的局限 |
| --- | --- | --- |
| 长椅与柜台 | 顺木纹的碎口、轻微扭曲和压低的板边进入真实网格。靠背的裂纹与修补铁片对位，固定螺钉周围有深色水痕。扶手有木柄和车制铜套。 | 使用一组可复现的板型，靠近多把长椅仍会认出相似的裂口。 |
| 票柜与压票机 | 引入车削圆钮、转角轻微不同的标签夹、铆耳、纸捆层边、压机立柱座和手握处的油膜。台沿有磨透的漆和杯印。 | 柜体格距和铭牌规格统一，票纸边缘仍经过简化。 |
| 货车与蒸汽车 | 侧板按扫描木纹分配纹理，板边错开，金属带下面有锈水。轮辐渐细，轮拱有卷边，炉体有接头、焊口与受热分色。 | 车辆沿用共同的底盘规格。 |
| 信号楼 | 弧形导轨、刻线、轴承端盖、螺母垫片和油污。工具使用连成一体的扳口和收细的油壶嘴。 | 机械细节为静态展示。 |
| 店门、邮筒与街屋 | 门锁、投信槽、合页、磨损分区和下垂的雨篷。窗台水迹、檐下积灰、陶管与排水弯头分开处理。 | 上层窗洞进深用视差模拟，楼体仍有模块重复。 |

## 材料与实现

新增 6 张 1K JPEG，共 3,743,354 字节，来源和授权见[素材记录](game/worlds/brumere/wear/SOURCES.md)。[ambientCG](https://docs.ambientcg.com/license/) 的划痕、污渍和指印控制磨耗、油膜和粗糙度。[Poly Haven](https://polyhaven.com/license) 的 [Rusty Metal 06](https://polyhaven.com/a/rusty_metal_06) 提供剥漆边界和点蚀。货车、长椅和柜门还复用了项目已有的两组木材扫描。以上素材均按 CC0 发布，运行时无需联网。

参考 [Material Maker 的曲率节点](https://rodzill4.github.io/material-maker/doc/node_filter_smoothcurvature2.html) 对外凸面与凹陷的区分。工程使用 Godot 自有网格和着色器，未引入外部插件。主要入口如下。

- [批处理](game/worlds/brumere/batch.gd) 记录材料、形状、稳定纹理偏移和接触位置。倒角先按部件实际尺寸计算，再应用到共享的单位网格。外形很薄的远景零件保留较便宜的法线处理。
- [木作与铸件](game/worlds/brumere/joinery.gd) 生成带截面、端面、磨痕权重的实体板材，以及车削和铸造轮廓。长椅在 14 米附近用可见性父节点整组切换，带 1.5 米的切换余量。碰撞体单独保留。
- [表面响应](game/worlds/brumere/patina.gdshader) 和[局部磨损](game/worlds/brumere/wear.gdshaderinc) 在零件坐标系中计算划痕与磨痕。手握、坐压、台沿、抽屉、铸件和轴座各有不同的处理。铜件的高点偏亮，凹处氧化，铁件露底、锈蚀与机油分开。
- [车厢切板](game/worlds/brumere/dray_joinery.gd)、[车辆与轮拱](game/worlds/brumere/coachwork.gd)、[炉体](game/worlds/brumere/fire_tube.gdshader)、[店面五金](game/worlds/brumere/foundry_wear.gdshader)及[街屋](game/worlds/brumere/facade.gdshader)各自保留专用材质与细节。

## 实测范围

[渲染统计](qa/evidence/brumere/craft/draws.csv) 记录每个对照机位的 Godot 全帧绘制调用和图元数，包含阴影等额外绘制。动态雾、天气、列车和灯光注册时间会影响不同次采样。统计包含 15 组改动前在近处补拍的基准图，以及上轮的 94 组实机图。

- 按机位分别计算增幅后取中位数，109 组的绘制调用增加 11.2%，图元增加 3.5%。只看 15 组近景时，分别增加 18.2% 和 6.1%。开销增加最明显的部位之一是信号台工具和导轨。长椅端部从 268 万降至 266 万图元。
- RTX 5070 Ti Laptop，Godot 4.8 Forward+，1600 × 900，关闭垂直同步。[行李车前一段 8.4 秒的相机往返](qa/evidence/brumere/craft/motion.log) 记录 942 个间隔。帧间隔中位数 8.891 毫秒，95 分位 9.546 毫秒。[上一版](qa/evidence/brumere/streetlife/motion.log) 分别为 8.650 和 10.646 毫秒。单次短程数据无法代表整张地图的帧率。
- [网格检查](qa/evidence/brumere/craft/joinery.log) 验证 11 块板的 23,476 个三角形、扳手封口与朝向、重建一致性、坐标搬移前后的磨痕种子。另用 [11 米](qa/evidence/brumere/craft/seat_11.png)、[14 米](qa/evidence/brumere/craft/seat_14.png)、[17 米](qa/evidence/brumere/craft/seat_17.png) 三个机位检查远近切换。
- [灯光检查](qa/evidence/brumere/craft/brumere_lighting.log) 登记了 61 个灯具。[高](qa/evidence/brumere/craft/lens_high.log)、[中](qa/evidence/brumere/craft/lens_medium.log)、[低](qa/evidence/brumere/craft/lens_low.log)三档画质及[五城街景](qa/evidence/brumere/craft/brumere_streetlife.log)均通过。
- [全线检测](qa/evidence/brumere/craft/brumere_routes.log) 可探索双轨中心线 253.34 公里，15,829 个顶点全部连通。[雾铎至烬堡实跑](qa/evidence/brumere/craft/brumere_crossing.log)完成 24 次原点迁移，未发生重新加载、持续卡住或失去地面接触。[海岸实跑](qa/evidence/brumere/craft/brumere_coast.log)约 2.18 公里，未失去地面接触。

## 复核命令

在仓库根目录运行。图形检查需可用显卡。复拍使用 `craft` 参数保留上轮基准。

```powershell
godot --headless --path game -s res://tests/brumere_joinery.gd
godot --headless --path game --fixed-fps 60 -s res://tests/brumere_lighting.gd
godot --headless --path game --fixed-fps 60 -s res://tests/brumere_routes.gd
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_craft.gd -- craft
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_optics.gd -- craft
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_views.gd -- craft
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_streetlife.gd -- craft
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_camera.gd -- craft quality=high
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_focus_walk.gd -- craft
```
