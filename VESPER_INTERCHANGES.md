# 维斯珀 · 立体路网

[18 款车的前后实拍](维斯珀立体交通.html#fleet-CIRRUS) · [市区跟车录像](qa/vesper/roads/vesper_fleet.mp4) · [立交录像](qa/vesper/roads/interchange.mp4) · [道路拓宽前后](维斯珀立体交通.html#compare-deck) · [互通实拍](维斯珀立体交通.html#bridge-north) · [夜市与充电场](维斯珀立体交通.html#terminal-rise)

## 从街上看

按 **7** 标记当前城区的互通，再按取消。也可以按 **M**，选择任一城区再按 **7**。罗盘只指示直线方向。标记不会移动角色、换地图或重载街区。用 **1–6** 仍可标记原有主广场。

从玻璃市集落点向南走到下一条东西向主干道。沿桥侧步道往东，在钢拱桥下抬头看四层道路。过街到东南角，可以看到螺旋匝道、能源塔和夜市。往东南方继续走到 ION 快充雨棚。按 **B** 可以从高处看路网。

| 城区与机位 | 格坐标 | 结构 |
|---|---|---|
| [玻璃市集](qa/vesper/roads/tiers/north.jpg) | 1, 1 | 钢拱桥与单螺旋 |
| [窑港](qa/vesper/roads/tiers/ramps.jpg) | −116, 81 | 斜拉桥与弧形直连 |
| [天顶区](qa/vesper/roads/tiers/double.jpg) | 60, −115 | 钢拱桥与双螺旋 |
| [市集西侧出入口](qa/vesper/roads/tiers/feeder.jpg) | −5, 1 和 −4, 1 | 地面与东西向快速路之间的上下匝道 |

## 交通组织

- 东西向主干道和交替布置的南北向大道改为双向四车道，每方向两条，车道中心离中线 1.90 米、5.55 米。保留单向各一条行车道的充电支路。街面既有路缘间距仍为 16 米，四车道路段将原路边泊位带并入行车区。低层桥面从 9.8 米加宽至 15.5 米。
- 典型互通有街面、6.4 米低层桥、22.6 米东西向快速路和 36.6 米南北向快速路。保留有实体轨道的列车。汽车沿桥面行驶。
- 本版腾出部分原楼盘和广场，生成 2,352 处高层互通，其中 794 处单螺旋、779 处弧形直连、779 处双螺旋。另有 2,254 对地面上下匝道。既有 9,050 座低层桥与其中一部分互通共址，数量不能直接相加。
- 高层转接匝道是定向的，从北行车道分流到东行车道。普通上下匝道连接地面和东西向快速路。其他方向继续沿直行线或在平交路口转弯。并非每个路口都能转向所有方向。
- 车辆按路程滚动轮胎，按前后轴采样俯仰。四车道内侧车流可以左转，外侧可以右转。匝道合流会等待出口和前车让出车距。路面、护栏、碰撞面和车辆采用同一组匝道采样点。城内继续采用连续流式加载。
- 典型换乘区有夜市、货运集装箱、等候雨棚、20 个充电位和 6 辆接线停放的车。站点是环境演出，尚未开放交互式充电、乘车或驾驶。行驶车辆不做刚体撞击。普通车道会避让玩家，高架快速路以车流模拟为主。
- 按新的可建设地块重新分配公共入口，个别旧地址可能变化。六个城区的主落点和标志性广场保留。部分落点挪到路缘，避开新增外车道。

## 新车

路上有 18 款车，每款六种基础配色。打开图册可用左右键换车，切换前后视角。前七款保留同一机位的旧版对照。市区录像从正常车流里跟拍了八辆车。车型尺寸、质量和受撞反应见[车辆实体与碰撞](VESPER_COLLISIONS.md)。

在玻璃市集，常见的是出租车、微面和小型掀背车。窑港有更多冷藏货车、抢修车和皮卡。天顶区多见礼宾车、行政轿车和接驳车。雨庭区则有较多旅行车和跨界车。车流还会按车道用途调整出车比例，车辆驶过区界后保持同一车身、车牌、漆色和磨损程度。

### 造型参考与取舍

- 参考 [CD PROJEKT RED 车辆美术师访谈](https://www.porsche.com/stories/design/cyberpunk-2077-and-porsche/) 中按时代和使用条件区分车辆的思路。HATCHET 保留四盏圆灯和带进气罩的长机盖，CIRRUS 将侧进气道接到后轮拱，RIME 和 GANTRY 分别用冷机、工具柜与双层梯架显示用途。
- [Forza Motorsport 的车漆说明](https://support.forza.net/hc/en-us/articles/17466893801619-Forza-Motorsport-June-2023-Update) 和 [GT7 的 SIGGRAPH 渲染讲义](https://cdn.polyphony.co.jp/SIGGRAPH2023_RenderingTechBehindGT7.pdf) 都强调反射对汽车外形的影响。这里用曲面法线、现有街景反射、清漆粗糙度和轮拱甩泥表现层次。车漆参数由美术调校，未使用实车仪器测量或实时光追。
- 参考 [Forza Horizon 5 的轮圈分类](https://forza.net/news/forza-horizon-5-japanese-automotive) 与 [BBS 的锻造轮结构](https://bbs-japan.co.jp/en/products/1507/)，按承载与外观选用开孔钢轮、分叉轮辐、宽唇轮圈、导流环和密辐轮盖。轮圈与制动盘随车速滚动，卡钳固定在转向节上。

### 验证

[车身网格检查](game/tests/vesper_fleet_geometry.gd) 覆盖全部近远模型、玻璃、轮胎接地、转轴和包围范围。[车流测试](game/tests/vesper_mobility.gd) 对六区各抽样 1,280 次，覆盖了全部 108 组基础配色。为了容纳冷藏货箱，两段上行匝道各提前 6 米达到原峰顶，保持入口与交汇位置不变。复测最窄后视镜至栏杆余量约 1.13 米。

在 game 目录下使用 Godot 4.8 可重拍素材。[逐车展示](game/tests/vesper_motor_show.gd) 使用 1600 × 900、每秒 30 帧，脚本参数为 `-- review fleet_final`。[市区跟拍](game/tests/vesper_fleet_drive.gd) 采用同样画幅和帧速率并使用 `--write-movie`，取景顺序和起始帧会打印在运行日志里。

布局参考 [《城市：天际线 II》道路工具](https://www.paradoxinteractive.com/games/cities-skylines-ii/features/road-tools) 和 [交通 AI](https://www.paradoxinteractive.com/games/cities-skylines-ii/features/traffic-ai)，街面层次参考 [Hiroshi Sakakibara 展示的夜之城街景](https://hiroshisakakibara.artstation.com/projects/xJKrr4)。车身参考 [《极限竞速：地平线 5》对 DeBerti 宽体、灯具和尾翼的介绍](https://forza.net/news/forza-horizon-5-summer-party) 及 [官方汽车摄影指南](https://forza.net/news/forza-photo-guide)。车体、路桥和匝道均由本工程生成，未导入原作模型。

## 检查记录

| 项目 | 结果 |
|---|---|
| [地面交通](qa/vesper/avenue_final.log) | 180 秒，中心路口通过 87 辆车。九个受检路口范围内抽样约 181 万次车身配对检查，未发现重叠。 |
| [快速路转接](qa/vesper/weave_final.log) | 三种高层互通分别运行 150 秒。最高坡度约 8.26%，双螺旋上下层计算净距约 4.92 米。地面上下匝道另测 180 秒，7 辆驶入快速路，17 辆驶回街面。 |
| [首层桥面](qa/vesper/low_final2.log) | 176,327 项检查通过，包含四条车道和桥下步行。 |
| [全城连通](qa/vesper/city_final2.log) | 1,760 个街区和 473,277 个碰撞形状的通道检查通过，复查了六区落点、导航和世界坐标平移。 |
| [建筑进入](qa/vesper/entries_final2.log) | 106,572 / 532,860 栋可进入，比例为 20%。六区和八种入口朝向通过。 |

Godot 4.8，RTX 5070 Ti Laptop GPU，1920 × 1080 高画质，关闭垂直同步。每个步行场景预热 1.65 秒再取 5 秒样本。

| [实测位置](qa/vesper/expressBench2.log) | 平均帧率 | 最慢 1% 帧率 |
|---|---:|---:|
| 桥下道路 | 109.1 | 94.8 |
| 互通广场 | 147.1 | 124.7 |
| 北线高架 | 143.5 | 103.7 |

原有三处步行路线也完成了[第一轮](qa/vesper/latestPerf1.log)和[第二轮](qa/vesper/latestPerf2.log)复测。以上是本机短时样本，无法代表所有街区、设备或长时间运行中的最低帧率。录像使用 1600 × 900、30 帧/秒固定步长，无声。图册和录像位于本机工程的 qa 目录，运行游戏无需载入这些文件。

### 复查入口

核心脚本有 [地面车道](game/scripts/vesper/motor_flow.gd)、[高层车流](game/scripts/vesper/motor_express.gd)、[匝道曲线](game/scripts/vesper/motor_link.gd)、[桥面构件](game/scripts/vesper/motor_stack.gd) 和 [站区](game/scripts/vesper/motor_terminal.gd)。新增的 [互通检查](game/tests/vesper_interchanges.gd) 可用 Godot 的无界面模式运行。实时移动测试使用 [vesper_motion.gd](game/tests/vesper_motion.gd)，参数为 `-- review junctions`，需开启图形设备并关闭垂直同步。
