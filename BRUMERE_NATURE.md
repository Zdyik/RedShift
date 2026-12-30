# 布雾星的林地与山脊

[打开本地实机画册](tools/brumere_nature.html)　·　[逐机位测量](qa/evidence/brumere/nature/surface.csv)　·　[操作与地点](BRUMERE.md)

先拖动滑杆看[北线道岔的林缘](tools/brumere_nature.html#paired/copse)，再看[赤松岭的草坡](tools/brumere_nature.html#paired/wood)和[山谷](tools/brumere_nature.html#paired/basin)。19 组对照保持相同的水平位置、视野、俯仰和离地高度。风、雾、列车照常运行。还有 7 个新增机位和中、低画质各 8 张。原图均由 Godot 直接保存，分辨率为 1600 × 900。

## 从参考画面到场景

对照《Road to Vostok》的[官方画面](https://store.steampowered.com/app/1963610/Road_to_Vostok/)与[开发者发布的林间场景](https://x.com/roadtovostok/status/1868370743257391179)，我关注了路肩和林下植被的高度差、逆光树冠的空隙、湿土和枯枝的反光差别，以及树林怎样随距离融进空气。这些是观察画面得出的判断。布雾星沿用阴沉的维多利亚工业环境，保留雾天、暖色灯光和自己的铁路地形。

| 查看位置 | 改动与观察重点 |
| --- | --- |
| [树根](qa/evidence/brumere/nature/after/roots.png)与[针叶树](qa/evidence/brumere/nature/after/pine.png) | 枝条分层轮生，树冠留空隙，加入折枝、扫描树皮、三种幼松和贴地根系。实际树冠位置影响下方针叶层和天光遮蔽。 |
| [草坡](qa/evidence/brumere/nature/after/wood.png)与[林下](qa/evidence/brumere/nature/after/bank.png) | 每个符合条件的 4 × 4 米地块，高画质放置 98 个草丛候选位置，中低画质为 55 个。坡度、海拔、林荫和枯木会削减覆盖。草根按碰撞网格的两块三角形插值，草尖随风弯曲。 |
| [碎砾](qa/evidence/brumere/nature/after/scree.png)与[倒木](qa/evidence/brumere/nature/after/deadwood.png) | 松针腐殖层、泥地、苔藓与草皮按各自扫描高度混合。潮湿泥土的反光集中在凹处。根系、碎砾和倒木附近留出不规则裸土。细小杂物没有额外碰撞体。 |
| [苔石](qa/evidence/brumere/nature/after/boulder.png)与[远山](qa/evidence/brumere/nature/after/summit.png) | 六种苔石各有三级细节。山体加入错开的侧脊、冲沟和岩层，陡面减少树木。远处高差大的地块有额外一级细分。山形修整从距铁路 96 米开始，在 184 米处完全生效。 |
| [信号楼](qa/evidence/brumere/nature/after/signal.png)与[盐湾](qa/evidence/brumere/nature/after/shore.png) | 林缘能看到略暖的侧光和冷色的阴影。高画质下草丛近处投影，单叶更早淡出。临海低雾接近水面，山顶视野延伸到更远的山脊。城区沿用各自的色调。 |

技术上参考了 [GodotGrass 的草叶法线、分色与风动](https://github.com/2Retr0/GodotGrass/blob/main/README.md)、[Terrain3D 的高度与坡面混合](https://terrain3d.readthedocs.io/en/latest/docs/shader_design.html)和 [Godot 的阴影通道与主相机坐标](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html)。现有地形分块直接驱动植被，未添加运行时插件。没有引入参考游戏的素材或代码。

新增 27 张 [Poly Haven CC0](https://polyhaven.com/license) 贴图和一个含 27 个网格的几何库，共约 37.4 MiB 源资源。各文件、作者与用途见[树木](game/worlds/brumere/nature/canopy/SOURCES.md)、[草叶](game/worlds/brumere/nature/meadow/SOURCES.md)、[土壤与山岩](game/worlds/brumere/nature/ground/SOURCES.md)、[苔石与枯木](game/worlds/brumere/nature/outcrop/SOURCES.md)。部分已有扫描贴图继续由不同场景共享。

## 实测与边界

使用 Godot 4.8、Vulkan Forward+ 和 RTX 5070 Ti Laptop，关闭垂直同步。赤松岭路肩已加载，镜头约行进 17 米，预热 28 帧后记录连续 360 帧。帧时间包含 CPU 与 GPU 等待。每档一次，结果受缓存和机器负荷影响，无法据此推算整张地图的帧率。

| 本机画质 | 帧时间中位数 | P95 | 最大值 |
| --- | ---: | ---: | ---: |
| [改前高](qa/evidence/brumere/nature/baseline.log) | 6.376 ms | 10.619 ms | 14.323 ms |
| [改后高](qa/evidence/brumere/nature/high.log) | 6.760 ms | 8.149 ms | 8.554 ms |
| [改后中](qa/evidence/brumere/nature/medium.log) | 5.174 ms | 5.496 ms | 5.791 ms |
| [改后低](qa/evidence/brumere/nature/low.log) | 4.778 ms | 5.014 ms | 5.183 ms |

- [近色块检测](tools/review_brumere_nature.py)对 12 个近地机位固定取画面下方 45%，沿用项目的 CIELAB 色块与直线判定。疑似平坦区合计从 229,799 像素降至 57,275 像素，疑似长直线从 3 条降至 0 条。桥墩所在机位仍占 53,534 像素。检测包括建筑和阴影，局部对比度也会随光线变化，不能将百分比解释为真实度评分。
- [全线检查](qa/evidence/brumere/nature/checked_routes.log)覆盖 253.34 公里可用铁路，15,829 个节点全部连通。[跨城测试](qa/evidence/brumere/nature/checked_crossing.log)从雾铎向西到烬堡，经过鸦河高架桥和 24 次世界原点移动，角色未丢失地面接触，途中没有重新加载。另有[场景检查](qa/evidence/brumere/nature/checked_play.log)与[灯光检查](qa/evidence/brumere/nature/checked_lighting.log)。
- [山形回归测试](qa/evidence/brumere/nature/verified.log)在赤松岭附近按 24 米间隔抽查。铁路距离查询上限为 184 米。查询已到上限的点里，有 658 处高程相对关闭山体修整时变化超过 2 米。距离轨道中心小于 2 米的 11 处地面均未高出线路标高 1 厘米以上。
- 近距离仍能分辨部分交叉草片和针叶枝片。远山细分有限，部分孤峰轮廓仍偏规整。高画质下赤松岭草坡单帧的渲染图元数从约 286 万上升到 579 万，较弱显卡应另行实测。中低画质保留草丛，缩短显示距离并省去细叶和草丛投影。

## 复测

在项目根目录使用 Godot 4.8。下列命令中的 `godot` 指本机 Godot 控制台程序。画册读取本地 `qa/evidence/brumere/nature`，复制画册时需保留同一目录结构和原始基准帧。

```powershell
godot --path game --headless --import
godot --path game --resolution 1600x900 --audio-driver Dummy -s res://tests/brumere_nature.gd -- walk
godot --path game --resolution 1600x900 --audio-driver Dummy -s res://tests/brumere_nature.gd -- short walk quality=medium
godot --path game --resolution 1600x900 --audio-driver Dummy -s res://tests/brumere_nature.gd -- short walk quality=low
godot --path game --resolution 1600x900 --audio-driver Dummy -s res://tests/brumere_nature.gd -- short verify
godot --path game --headless --fixed-fps 60 -s res://tests/brumere_routes.gd
godot --path game --headless --fixed-fps 15 -s res://tests/brumere_crossing.gd
python tools/review_brumere_nature.py
```

最后一步需要 NumPy 和 OpenCV，只读取截图并生成 CSV。此次复测使用了本机项目已有的离线依赖，在当前 PowerShell 会话中运行 `$env:PYTHONPATH=(Resolve-Path "qa/evidence/vector/lib").Path` 后执行该步骤。游戏运行不依赖 Python。
