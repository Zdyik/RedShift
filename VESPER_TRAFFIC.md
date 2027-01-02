# 维斯珀 · 地面交通第一版记录

[车辆实体、碰撞与行人受伤](VESPER_COLLISIONS.md) · [实机碰撞录像](qa/vesper/roads/vesper_impacts.mp4)

以下保留第一版数据供对照。当前四车道、多层互通和车队的说明见[立体路网](VESPER_INTERCHANGES.md)。

[27.6 秒车流录像](qa/vesper/roads/drive.mp4) · [七款车型](维斯珀地面交通.html#fleet-LANCET) · [十组街景对照](维斯珀地面交通.html#compare-bay) · [立交实拍](维斯珀地面交通.html#bridge-over)

### 在游戏里找车

从玻璃市集初始落点向北是带红绿灯的轨道线下路口，路边停着充电的 MICA。向南走到下一条东西大道，再沿道路向东走一个街区，可从桥侧步道看钢拱桥，或沿坡道走上桥面。在第一座桥的交叉口，东西向车道在约 6.4 米高的桥面上，南北向车辆从下方穿行。要转入另一条路，走相邻的平交口。桥面、主街、下穿车道都属于同一张连续地图。

| 地标 | 路口格坐标 | 世界坐标 X / Z（米） |
|---|---|---|
| 玻璃市集钢拱桥 | 1, 1 | 192 / 192 |
| 窑港斜拉桥 | −116, 81 | −22,272 / 15,552 |
| 市区梁桥 | −1, −3 | −192 / −576 |

### 七款车与街道

| 车型 | 用途与造型 | 外观 |
|---|---|---|
| MICA | 运营出租，车顶灯、棋盘纹、充电口 | [车头](qa/vesper/roads/fleet/front0.jpg) / [车尾](qa/vesper/roads/fleet/rear0.jpg) |
| LANCET | 双门 GT，低矮楔形车头、进气口、百叶和上抬尾翼 | [车头](qa/vesper/roads/fleet/front1.jpg) / [车尾](qa/vesper/roads/fleet/rear1.jpg) |
| PACKET | 城市配送，短前悬、高顶箱体、门铰和锁杆 | [车头](qa/vesper/roads/fleet/front2.jpg) / [车尾](qa/vesper/roads/fleet/rear2.jpg) |
| KARST | 越野，圆灯、车顶架、后挂备胎及托架 | [车头](qa/vesper/roads/fleet/front3.jpg) / [车尾](qa/vesper/roads/fleet/rear3.jpg) |
| VIGIL | 行政轿车，加长轴距和金属饰边 | [车头](qa/vesper/roads/fleet/front4.jpg) / [车尾](qa/vesper/roads/fleet/rear4.jpg) |
| PEBBLE | 短轴掀背，圆形大灯和环形尾灯 | [车头](qa/vesper/roads/fleet/front5.jpg) / [车尾](qa/vesper/roads/fleet/rear5.jpg) |
| TRESTLE | 工程皮卡，护架和装有管材的开放货斗 | [车头](qa/vesper/roads/fleet/front6.jpg) / [车尾](qa/vesper/roads/fleet/rear6.jpg) |

每款六种颜色。车流按片区调整出现比例，窑港有更多厢货和皮卡。车身、车厢、轮圈和胎面按车型构建。近景每车约 1.82 万至 2.22 万三角面，70 米外换成约 900 至 1,150 面的简化模型。车轮按行驶距离滚动，转向时让内外前轮偏转不同角度。转向幅度受轮拱限制。路面灯光使用贴地投影，车漆上的沿街亮带、雨水和磨损由材质近似表现。

### 路网与运行范围

- 删除空中汽车路线、悬浮底盘和升力结构。保留独立的高架轨道列车和跨星球降落流程。
- 车辆靠右通行，每方向一条主行车道，外侧留给充电车位。双向干道跨过次干道时，桥面与车辆、步行碰撞共用高度曲线。最大坡度 8%，桥下实际净空约 5.24 米，标牌限高 5.0 米。全图分布 6,457 座梁桥、1,343 座钢拱桥和 1,250 座斜拉桥，按街区流式生成。
- 每个信号周期 32 秒。每个方向放行 11.8 秒，黄灯 2.15 秒，再留出清空路口的时间。相邻路口错开 4 秒。占用冲突和出口排队会让车继续等待。进入路口的车辆能完成转向。
- 在玩家附近最多 5 × 5 个路口保持车队、轮转相位和路口占用记录。按 20 Hz 更新交通，在渲染帧之间插值。视野外的车辆继续在模拟区域中行驶。远处城市按需生成，离开区域后不会永久跟踪某辆车。
- 行驶车辆会给玩家留出停车距离。行驶车辆采用环境交通逻辑，没有驾驶、叫车、撞击或推挤玩法。突然冲进车身仍可能穿过。停放车辆与桥体有实体碰撞。

### 检查记录

Godot 4.8，所有脚本从工程根目录使用 `godot --path game --script res://tests/文件名` 运行。前三项可加 `--headless --fixed-fps 60`。

- [交通回归](game/tests/vesper_mobility.gd) 模拟 180 秒，中心路口通过 60 辆车。检查了停车、恢复行驶、转向、排队间距、路口通行许可、海岸边界和跨街区连续性。每 0.25 秒抽样，九个中心路口范围内的 536,160 次车辆包围盒配对检查未发现重叠。25,088 次前后轴高度采样与桥面曲线之差最大约 0.033 毫米，衡量的是程序几何对齐。
- [立交检查](game/tests/motor_bridge_check.gd) 通过 163,898 项检查，包含角色胶囊连续步行 260 米上下桥。
- [全城步行](game/tests/vesper_city.gd) 复查 1,760 个街区和 478,741 个碰撞盒，六座广场可达。
- [街拍](game/tests/vesper_traffic_photo.gd)、[车型展示](game/tests/vesper_motor_show.gd)、[录像](game/tests/vesper_driveby.gd) 使用 1600 × 900、固定 30 帧。分别传入 `-- review after`、`-- review fleet`、`-- review`。展示页逐车摆拍，街拍与录像记录游戏车流。录像无声，包含固定镜头和一段随车跟拍。对照图可见不同时间的车辆、行人与天气，同期楼体和路面材质也有调整。

### 实时性能

[步行测试](game/tests/vesper_motion.gd) 在 RTX 5070 Ti Laptop GPU 上使用 1920 × 1080 高画质，关闭垂直同步，不锁帧，每段预热 1.65 秒后采样 5 秒。表内均为平均帧率，逐轮列出完整渲染下的复测结果。

| 运行记录 | 市集 | 穿越路口 | 行星仪广场 |
|---|---:|---:|---:|
| [录制后](qa/vesper/motor_final.log) | 16.78 | 90.40 | 69.97 |
| [复测 1](qa/vesper/motor_solo1.log) | 103.36 | 116.01 | 120.34 |
| [复测 2](qa/vesper/motor_solo2.log) | 36.97 | 47.19 | 48.75 |
| [复测 3](qa/vesper/motor_solo3.log) | 103.80 | 115.72 | 120.51 |

各轮步行距离、状态切换和加载校验均通过。不同轮次的显卡渲染时间波动明显，市集从约 9 毫秒到约 48 毫秒。原因未定位，无法据此保证稳定的最低帧率。录制时的固定帧率只用于保证视频播放节奏。

### 参考与来源

造型参考 [CDPR 车辆设计师 Paul Breshke 的概念研究](https://breshke.artstation.com/projects/Qr5nQl?album_id=481054) 和 [CDPR 对经典车改造的介绍](https://www.cdprojekt.com/en/media/news/porsche-rides-into-the-dark-future-of-cyberpunk-2077/)。根据 [Forza Motorsport 对车漆磨损、轮圈擦痕和积垢的介绍](https://forza.net/news/forza-motorsport-the-most-technically-advanced-racing-game-ever-made/) 与 [Khronos 的分层车漆示例](https://github.com/KhronosGroup/glTF-Sample-Assets/blob/main/Models/ClearCoatCarPaint/README.md) 区分漆面、清漆和近地带污渍。模型和道路构件由项目自行生成，复用工程内已有的金属、沥青扫描材质及 Rajdhani 字体。

交通逻辑参考 [SUMO 的车距与道路容量说明](https://sumo.dlr.de/userdoc/Simulation/RoadCapacity.html)、[CARLA Traffic Manager](https://carla.readthedocs.io/en/latest/tuto_G_traffic_manager/) 和 [Godot Road Generator 的车道组织](https://github.com/TheDuckCow/godot-road-generator/wiki/Class%3A-RoadLane)。跟车规则、曲线、信号时序和区域加载均在项目内实现，无需安装外部仿真器或交通插件。
