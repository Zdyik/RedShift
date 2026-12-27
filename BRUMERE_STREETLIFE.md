# 布雾星 · 五城街景和实物细节

[打开前后对照](qa/evidence/brumere/streetlife/index.html) · [启动布雾星](Run_Brumere.bat) · [上轮检查清单](BRUMERE_CAMERA.md) · [素材和授权](game/worlds/brumere/goods/SOURCES.md)

## 站在玩家的位置看

从雾铎的初始位置朝钟楼走，靠左找到 **RAIL TICKETS**。在售票亭和客车之间看行李手推车，靠近后可以看到箱角皮革磨损、柳条编织、提灯罩和盖了火漆的包裹。再走到广场东侧大街，沿右边的人行道看茶具店，向北过铁路便能看到高处的连廊。按 F1 可隐藏界面。

![站前手推车](qa/evidence/brumere/streetlife/parcels.png)

## 上轮遗留项

| 优先级 | 改动与观察位置 | 尚存的差距 |
| --- | --- | --- |
| P0 街区重复 | 拆分上层开间，增加转角楼、玻璃坡顶、三角山墙和锯齿屋面，按行业区分六类悬牌。可在同一方位查看[雾铎](qa/evidence/brumere/streetlife/walk_0.png)、[烬堡](qa/evidence/brumere/streetlife/walk_1.png)、[翠庭](qa/evidence/brumere/streetlife/walk_2.png)、[星冕](qa/evidence/brumere/streetlife/walk_3.png)和[岬港](qa/evidence/brumere/streetlife/walk_4.png) | 主路网仍是规则街区，部分长立面复用同款窗式。跨街构架是建筑外景 |
| P0 街道过空 | [站前广场](qa/evidence/brumere/streetlife/forecourt.png)增加行李车和五名占位旅客。两人沿广场走动，三人等候。站台、邮局、售票处及[码头](qa/evidence/brumere/streetlife/dockside.png)增加货运和出行物件 | 按要求保留临时人物，未制作正式角色、行人系统或交通调度 |
| P1 近景棱角 | [驾驶位](qa/evidence/brumere/streetlife/index.html#driver_wide)与乘客席改成有压扣凹陷和包边的连续曲面，方向盘有握槽和铜套。[锅炉](qa/evidence/brumere/streetlife/index.html#boiler)新增铰链、炉栅、铭牌与护丝 | 软垫形变已做好造型，乘坐时没有动态受力模拟 |
| P1 橱窗侧看穿帮 | [主柜斜看](qa/evidence/brumere/streetlife/display.png)可见独立侧板、五金、压条与背衬。[门边副柜](qa/evidence/brumere/streetlife/glazier.png)按六类商店各配两套陈列，调整遮挡和帘布 | 层架及近窗陈列有实体纵深，更深的房间仍为视差模拟，商铺不可进入 |
| P1 湿地和光照 | [广场铺装](qa/evidence/brumere/streetlife/index.html#paving)与车道使用同一套石板扫描，结合高度、粗糙度和积水深浅，增加雨滴、湿落叶、[燃气井盖](qa/evidence/brumere/streetlife/ironwork.png)和排水箅。降低阴天直射反光，重新分布云层，打散[远海](qa/evidence/brumere/streetlife/index.html#wild_8)的规律亮斑 | 高档启用近处五步视差搜索，石缝深度只参与渲染。玻璃和湿地反射仍受画面范围与静态反射探针限制 |
| P2 跟焦 | [连续跟焦记录](qa/evidence/brumere/streetlife/focus_walk.csv)覆盖走近手推车、短暂停留和离开，防止测试期间系统切窗改变取景相机 | 对焦仍取决于物理碰撞面，小型镂空件和隔窗目标不保证能单独对焦 |

## 外部资源与角色替换

本轮新增 4 套 Poly Haven 模型、1 套 Poly Haven 石板材质和 1 套 ambientCG 落叶材质。原始素材约 30.1 MB，均采用 CC0 授权，已保存在工程中。模型使用 1K 贴图，路面石板使用 2K 贴图，均生成多级纹理。复用工程已有的两套天空 HDR。具体来源及 Godot 开源材质实现参考见[资源记录](game/worlds/brumere/goods/SOURCES.md)。

在 [brumere.tscn](game/worlds/brumere/brumere.tscn) 根节点的 `Station Travellers` 数组中填入正式角色场景即可替换占位。按米制作，脚底在原点，朝向 -Z。前两位走动，后三位等候，支持名为 `Walk` 和 `Idle` 的循环动画。留空时使用工程内置占位网格。没有导入第三方人物。

## 复核结果

[75 组固定机位](qa/evidence/brumere/streetlife/index.html#waiting)沿用上轮相机检查，另设 19 个只有本轮画面的机位。图片来自 Godot 4.8 Vulkan Forward+ 的 1600 × 900 原始输出。烟雾、列车、飞艇和占位旅客随时间移动。五城北街的拍摄测试会先让引擎加载该街区，并核对最近一级模型已就位。

| 检查 | 结果 |
| --- | --- |
| [三档画质](qa/evidence/brumere/streetlife/lens_high.log) | 高、中、低档相机检查均通过，中低档关闭近摄景深、站前反射探针和路面视差搜索 |
| [灯光](qa/evidence/brumere/streetlife/brumere_lighting.log)与[场景](qa/evidence/brumere/streetlife/brumere_streetlife.log) | 近景灯光预算、卸载、坐标迁移、道具材质与街区细节通过 |
| [铁路连通性](qa/evidence/brumere/streetlife/brumere_routes.log) | 15,829 个铁路顶点全部连通，可通行里程约 253.34 公里 |
| [城际](qa/evidence/brumere/streetlife/brumere_crossing.log)及[海岸](qa/evidence/brumere/streetlife/brumere_coast.log) | 连续走过 24.64 公里和约 2.18 公里，未失去地面接触或切换场景 |
| [同机位开销](qa/evidence/brumere/streetlife/draws.csv) | 平均绘制调用 738 → 851，增加 15.4%。平均提交图元 302 万 → 327 万，增加 8.5% |
| [移动取景](qa/evidence/brumere/streetlife/motion.log) | RTX 5070 Ti Laptop GPU，高档，关闭垂直同步。8.4 秒内记录 958 帧，帧间隔中位数 8.65 毫秒，95 分位 10.65 毫秒。焦点由 6 米到 1.03 米再回到 6 米 |

移动取景仅覆盖预热后的站前一段路，无法代表连续跨城时的帧率。绘制计数变化也不能直接换算为帧率变化。

## 从工程根目录复拍

下列命令写入 `qa/evidence/brumere/streetlife/`。保留 `streetlife` 参数可以避免覆盖前两轮的原图。对照页需要同时保留上轮 `camera/` 目录。统计表来自本轮留档。

```sh
godot --headless --path game --import
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_streetlife.gd -- streetlife
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_views.gd -- streetlife
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_optics.gd -- streetlife
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_camera.gd -- streetlife quality=high
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_camera.gd -- streetlife quality=medium
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_camera.gd -- streetlife quality=low
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_focus_walk.gd -- streetlife
```
