# REDSHIFT · 第三颗星球「布雾星」

双击 [Run_Brumere.bat](Run_Brumere.bat) 进入雾铎站前广场。也可以在 Godot 4.8 中打开 [brumere.tscn](game/worlds/brumere/brumere.tscn)，按 F6 运行当前场景。场景在运行时生成。原游戏入口、空间站、第一章存档均保持原样。

整颗星球是一张连续的 64 × 64 公里地图。进入星球时显示一次加载画面，此后进出城区、跨桥、沿铁路线转向和走进荒野都留在同一场景内。游戏内界面和标牌使用英文。

在雾铎站前按 2 标记 Cinderwick，穿过钟楼下的齿轮大门，到双线铁路中央向西走。沿途经过城郊、鸦河高架桥，最后进入烬堡。想去海边，可以从 Capehaven 广场向南走到第一个路口，再向西转入南北向大街。出城后沿西侧陆桥绕过潮汐水道，再向东到栈桥，沿桥走到雾钟和旋转灯塔。

| 按键 | 动作 |
| --- | --- |
| WASD、鼠标 | 行走、环顾 |
| Ctrl、Shift、空格 | 慢行、冲刺、跳跃或翻越 |
| V | 第一或第三人称，默认第一人称 |
| G、鼠标、滚轮 | 定点俯瞰、旋转、升降 |
| M、Esc | 打开或收起[铁路全图](qa/evidence/brumere/rail_map.png)，点站名、编号行或圆点标记目的地，再点一次取消。右键收起 |
| 1–9 | 标记或取消对应地点。右上角[罗盘](qa/evidence/brumere/waypoint.png)显示方位和直线距离，角色留在原地 |
| 地图中按 P | 选目的地并按 Enter 设定航线，步行返回标记点按 F 登船，再[驾驶飞船跃迁](README.md#explore-the-three-planets) |
| F1 | 隐藏或恢复界面 |

## 五座城市与四处沿线景观

| 位置 | 城市或景观 | 地标与看点 | 80 米街区数 |
| --- | --- | --- | ---: |
| 1 | 雾铎 Belford | 四面钟楼、铸铁风窗、转动齿轮、煤气灯广场 | 1,497 |
| 2 | 烬堡 Cinderwick | 红砖铸造工场、炉火、蒸汽管廊和铆接锅炉 | 1,032 |
| 3 | 翠庭 Verdant | 铜肋穹顶温室、树阵和林荫花台 | 1,229 |
| 4 | 星冕 Starminster | 尖塔、黄铜子午环和观星台 | 956 |
| 5 | 岬港 Capehaven | 飞艇系泊塔、货栈和信号旗阵 | 1,140 |
| 6 | 鸦河高架桥 Rook Viaduct | 河谷上方的双线铁路，砖砌桥墩和钢拱梁 | |
| 7 | 北线道岔 North Junction | 信号楼、臂板式信号和北上支线 | |
| 8 | 赤松岭 Copper Pines | 西北环线、冷杉林和切坡 | |
| 9 | 盐湾 Saltwater Bay | 102 米铁桩栈桥、吊机和双向灯束 | |

地名均为暂定。五城共 5,854 个规划街区，含每座车站与广场占用的两格。城市共用铁路公司的车站样式，分区复用街屋、商铺、工厂、后巷等建筑组合。道路、车站通道、栈桥和站台可走。住宅、店铺和灯塔以外观为主。水域按涉水处理。列车、飞艇用于环境演出，街边客货车停放展示，尚无上下车、碰撞伤害、居民任务或存档。

## 地图与通行

按角色默认每秒 4.6 米横穿全图约需 3 小时 52 分，以每秒 7.8 米全程冲刺约需 2 小时 17 分。时间由距离和角色速度推算，未计绕路和停留。

东西干线贯通烬堡、雾铎和翠庭。四条外围弧线经过北方星冕和南方岬港，在东西两端汇入干线，另有两条内侧支线通往雾铎。全图共有 9 段双轨中心线，折线总长约 254.36 公里，含两侧边界向外延伸的各 512 米。可探索边界内约 253.34 公里。最大纵坡约 1.25%。列车按玩家附近的线路循环生成，不做全图时刻表模拟。

[线路与地形定义](game/worlds/brumere/atlas.gd) 为地图、路基、桥梁及列车提供相同的坐标和里程。地形分块加载，近处碰撞使用地表三角形。建筑和轨道按距离切换四档细节，坐标原点以 512 米为单位迁移。画面使用 Forward+、体积雾、屏幕空间反射及时间抗锯齿。首次进入可能需要等待着色器编译。

## 接触面的光影与材质

[打开 40 组同机位实机对照](tools/brumere_contact.html) · [光照研究、实现范围和性能记录](BRUMERE_CONTACT.md)

近看[钢轨夹板与道砟](tools/brumere_contact.html#paired/fishplate)、[树根与湿土](tools/brumere_contact.html#paired/root_edge)、[茶具与木托盘](tools/brumere_contact.html#paired/tea_rim)。要看局部遮蔽本身的效果，可在[手推车车轮](tools/brumere_contact.html#study/wheel_on)上拖动滑块，比较同一套模型在关闭和开启遮蔽时的接地感。

## 原野、林地与山脊

打开[实机对照画册](tools/brumere_nature.html)，拖动滑杆对比同一视角，点击放大。首张是北线道岔的林缘，另有赤松岭、盐湾和鸦河高架桥。切换到实机全图可检查树根、苔石、倒木和山口。查看[场景调整、开源素材与复测方法](BRUMERE_NATURE.md)。

## 近色块与长直边复核

[102 组实机对照](qa/evidence/brumere/form/index.html)可按剩余面积、候选直边总长或改后增量排序。点击检测列表可放大到具体位置。[判定标准与复测方法](BRUMERE_FORMS.md)记录了筛选条件、两轮改动及仍需复核的镜头。

## 制造痕迹与日常磨损

[本轮改动与实测](BRUMERE_CRAFT.md) · [109 组同机位实拍对照](qa/evidence/brumere/craft/index.html) · [新增磨损素材记录](game/worlds/brumere/wear/SOURCES.md)

建议先放大观察长椅的修补片、货车木板切口、黄铜票签框和道岔轴座。靠近站外长椅时，实体板边和车制扶手会随观察角度显出不同的轮廓。

## 五城街景与实物细节

[上轮改动、实测和角色替换](BRUMERE_STREETLIFE.md) · [75 组实机对照与 19 张补拍](qa/evidence/brumere/streetlife/index.html) · [开源素材记录](game/worlds/brumere/goods/SOURCES.md)

从雾铎入口向左前方的售票亭走，可以看到提灯照亮的行李手推车。右侧沿街商店新增副柜、帘布和五金。站前的五名临时旅客用于观察空间比例。各城过街连廊仅作外景。高画质开启石板路近景视差。

## 上轮相机直拍观感与实机复核

[逐项检查清单](BRUMERE_CAMERA.md)记录暗部、天空、对焦、阴影、车辆、店面、铁路与海岸的改动及剩余差距。[打开本轮画面对照](qa/evidence/brumere/camera/index.html)可拖动比较 63 组同机位画面，另有 12 个补拍机位。高画质默认开启近摄跟焦和站前反射探针，中低档关闭这两项。游戏里按 F1 可隐藏界面。

## 上一轮近景物件与光影

[实机画面对比](qa/evidence/brumere/optics.html)包含 40 组同机位画面和 23 张新增细节实拍。左右拖动画面可以比较两个版本。原图直接取自 Godot 的 1600 × 900 渲染输出。动态云雾、飞艇和列车的位置会随拍摄时间变化。

- 在雾铎广场面向钟楼，左侧的[售票亭](qa/evidence/brumere/booking_wide.png)可以近看压票机、票柜编号和时刻表。往左继续走到[蒸汽车](qa/evidence/brumere/driver_wide.png)，可看到黄铜仪表、皮面坐垫和工作灯。广场另一端有茶室和报刊亭。
- 城区沿街橱窗分为钟表、五金、瓷器茶具、药房、书刊和邮政电报六类。商铺与街道设施共用 11 套近景网格，进入星球时分批构建。远离柜台时剔除细节。橱窗、票据和仪表是场景陈设，不能拾取或操作。
- 五城雾色在郊外渐变，烬堡偏烟褐，翠庭偏灰绿，星冕偏蓝灰，岬港与海岸偏青。工作灯复用空间站的阴影调度。柜台和货架按表面色近似计算反射补光。高处俯瞰随高度拓展视距。水面在江湾和内陆的波幅不同，盐湾栈桥下按铁桩位置生成碎浪。
- 默认使用高画质。命令行在场景路径后加 `-- quality=medium` 或 `-- quality=low` 可减轻显卡负担。高、中、低档同时启用的近景投影工作灯上限分别为 4、2、0 盏。中档关闭屏幕空间间接光并缩减反射步数，低档还会关闭体积雾及屏幕空间反射，保留基础雾和方向光阴影。

## 场景接入与测试

第二章以后的章节系统可在跨星球时调用 `get_tree().change_scene_to_file("res://worlds/brumere/brumere.tscn")`。独立场景可通过[星球选择](game/scripts/planet_routes.gd)往返，尚未接入剧情触发器。开发测试时可在命令行 `--` 后加 `city=1` 至 `city=9` 指定初始位置。该参数仅在进入星球时读取，游戏中没有同星球地点传送功能。

```sh
godot --headless --path game --import
godot --path game res://worlds/brumere/brumere.tscn -- city=6
godot --headless --path game --fixed-fps 60 -s res://tests/brumere.gd
godot --headless --path game --fixed-fps 60 -s res://tests/brumere_routes.gd
godot --headless --path game --fixed-fps 15 -s res://tests/brumere_crossing.gd
godot --headless --path game --fixed-fps 60 -s res://tests/brumere_coast.gd -- city=5
godot --headless --path game --fixed-fps 60 -s res://tests/ch01_task_lighting.gd
godot --headless --path game --fixed-fps 60 -s res://tests/brumere_lighting.gd
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_streetlife.gd -- streetlife
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_views.gd -- streetlife
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_optics.gd -- streetlife
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_camera.gd -- streetlife quality=high
```

[基础测试](game/tests/brumere.gd) 检查地点标记不会移走或重建角色，分别测试五座广场、曲线接缝、坐标原点迁移和世界边界。[全线检查](game/tests/brumere_routes.gd) 检查铁路连通性、落脚面和通行净空。[城际实跑](game/tests/brumere_crossing.gd) 从雾铎广场经鸦河高架桥跑到烬堡站，[沿海实跑](game/tests/brumere_coast.gd) 从岬港广场跑到盐湾灯塔。两项实跑都通过方向和移动输入完成，途中没有位置跳转。[实拍脚本](game/tests/brumere_views.gd) 使用显卡将玩家视角和固定摄影机画面保存到 `qa/evidence/brumere`，在命令末尾加 `-- quick` 可只查看首都和桥梁。

[灯光检查](game/tests/brumere_lighting.gd)覆盖三个画质档的投影灯上限、镜头切换、坐标迁移、街区卸载及材质回光。[近景实拍](game/tests/brumere_optics.gd)检查柜台、车辆、橱窗、铁路和码头。[相机检查](game/tests/brumere_camera.gd)验证近摄、远景、反射探针和视口还原。复拍时保留 `streetlife` 参数，输出会写入 `qa/evidence/brumere/streetlife/`。使用 `camera` 或省略参数会覆盖早期对照原图。

## 美术与资源

建筑的红砖、石饰、尖拱和铁架大跨参考 [Historic England 的圣潘克拉斯站档案](https://historicengland.org.uk/listing/the-list/list-entry/1342037)。铜肋温室和穹顶的形制参考[邱园温带温室](https://www.kew.org/read-and-watch/secrets-kew-temperate-house)。阴天街景和湿砖、灰浆、污迹分层的处理参考 [Ready At Dawn 的美术访谈](https://blog.playstation.com/?p=151219)及[材质技术讲义](https://blog.selfshadow.com/publications/s2013-shading-course/rad/s2013_pbs_rad_notes.pdf#page=18)。

站房、街景、列车、飞艇、桥梁、河口水面和植被采用程序化建模及着色器。复用工程中已有的[表面扫描](game/assets/surfaces/SOURCES.md)、树皮、叶片笔触、环境音和角色控制器。

本轮为布雾星单独用 imagegen 生成 39 张原图，包含 175 个场景图案和一张入场画面。可查看[实机画册](tools/brumere_prints.html)及[图集目录、用途与完整提示词](game/worlds/brumere/prints/README.md)。五个车站分别悬挂四幅不同的织锦，站前和站台六座双面报栏各有两面、每面两张，单站 24 张不重样。不同街区会复用报纸、海报和同一商号的绘制招牌。地图、站名、班次与机械钟指针仍由游戏控制。贴图仅含英文、数字和装饰图案，报纸细栏和邮戳作为装饰使用。

在渲染设备上运行 [brumere_prints.gd](game/tests/brumere_prints.gd) 可重新采集五城画面。上一版[四幅海报](game/worlds/brumere/broadsides.png)仅作历史存档保留。

<details>
<summary>上一版四幅海报的生成提示词</summary>

Create a single landscape 2:1 texture atlas for a photorealistic Victorian game environment. EXACTLY FOUR EDGE-TO-EDGE EQUAL WIDTH vertical posters in one row, all the exact same size. Viewed directly perpendicular as flat museum scans of actual antique printed paper, every column full bleed, no border or margin between posters. Late 1890s English wood engraving and lithograph craftsmanship, worn ink, fine line engraved illustration, hand drawn typography, soft foxing and folds on the paper. Dark, grim, historically grounded. From left to right: 1 dark bottle-green and yellow ochre railway travel poster "BELFORD" with an elaborate black coal-fired steam train under a vast iron railway arch in fog and in small print "NIGHT EXPRESS". 2 black ink on ivory municipal broadside with bold large headline "NOTICE" and an engraved anatomical eye in rays of light over a clock and fine print warning about the night fog. 3 deep oxblood, black and faded cream advertisement "CINDERWICK" for mechanical watches with a finely engraved open pocketwatch and chain. 4 midnight blue and tarnished gold lithograph showing a nineteenth-century airship above distant clouds and the ocean with title "CAPEHAVEN" and "AIR MAIL" across the bottom. Ultra detailed physically aged print. No cartoon, no modern graphic design, no mockup, no wall or background, no flags, no additional panels, no watermark.

</details>
