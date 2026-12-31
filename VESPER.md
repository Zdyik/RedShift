# REDSHIFT · 维斯珀星 / 珠母城

Vesper 和 Nacre 是暂用名。珠母城是供第二章以后使用的独立地表场景，当前可直接进入，不改写第一章存档或章节入口。

六个城区共用一张 **73.728 × 73.728 公里** 的连续地图。步行跨区、进出大楼和在室内查看地图都保留当前场景。三颗星球的独立场景可以互相往返。按 **P** 打开航图，选择目的地后按 Enter 设定航线。步行返回标记点按 F 登船，再[驾驶飞船跃迁](README.md#explore-the-three-planets)。返回时从该星球的初始落点开始，不保留离开前的位置和标记。

## 雨夜街拍验收

[打开 37 个机位的实机对照](维斯珀街拍对照.html) · [112 幅广告与六区街拍](维斯珀广告图册.html) · [画质和性能实测](VESPER_PHOTO.md) · [第五轮平色与直边标注](qa/vesper/photo/inspection/index.html) · [资源来源](game/assets/vesper/SOURCES.md)

街拍对照默认比较第八轮和第九轮。建议先看[夹层工坊](四地材质图鉴.html#vesper_1)、[窑港冷凝机组](四地材质图鉴.html#vesper_0-view1)和[雨庭卷帘](四地材质图鉴.html#vesper_2)。在街拍页按 **Z** 放大，拖动白线切换画面。底部保留此前各轮的特写。另有[四地材质图鉴](四地材质图鉴.html)、[本轮素材记录](game/assets/patina/SOURCES.md)和[上轮 18 组实机对照](全地图材质对照.html)。

双击 [Run_Vesper.bat](Run_Vesper.bat) 从玻璃市集进入，按 **V** 切第一人称，按 **H** 隐藏界面。沿北向人行道走到[檐下步道](维斯珀街拍对照.html#alley)，可以看到转角的检修灯、护板和带安全链的立管。按 **B** 可以从上空看[行星仪广场](维斯珀街拍对照.html#skyline)。还可以对照[后巷配电架](维斯珀街拍对照.html#substation)、[餐档工作台](维斯珀街拍对照.html#worktop)和[商铺连廊](维斯珀街拍对照.html#arcade)。画面沿用游戏画质设置，实机对照选用高画质。

## 上轮画面验收

[打开 24 组同机位实机对照](qa/vesper/optics/index.html)，拖动竖线比较两版，也可以直接查看[入城](qa/vesper/optics/after/arrival.jpg)、[餐档](qa/vesper/optics/after/counter.jpg)、[行星仪](qa/vesper/optics/after/square0.jpg)、[大堂](qa/vesper/optics/after/atrium.jpg)和[高层回廊](qa/vesper/optics/after/gallery.jpg)。对照页在本机的 qa 目录中，复现时请保留 before 和 after 两个图像子目录。

本轮参照[空间站画面验收](VISUAL_REVIEW.md)和[小物件清单](SMALL_PROPS.md)。六个城区各有地标塔冠、区名门楼和不同曲面的广场雨棚。路面按轮迹、排水、雨棚和铺装位置调节湿度。近景店铺按距离加载 14 套展示模块，沿用空间站的商品和设备材质。低空交通采用 WREN、SABLE 和 KEEL 三种车型，列车沿用 03 线车壳。玻璃的室内视差和乘客剪影只提供外观，街面反射结合屏幕空间反射与近似灯光。可进入的大楼仍以绿色 OPEN 标识为准。

在 RTX 5070 Ti Laptop 上以 Godot 4.8 Forward+、1600 × 900 拍摄。每个机位预热 16 帧后取 20 个主视口 GPU 耗时样本，再用各机位代表值计算中位数。24 处从 2.98 毫秒增至 3.54 毫秒。单次测试从载入场景到首轮街块准备完毕并稳定 12 帧，用时从 2.59 秒增至 4.53 秒。缓存、硬件负载、动态交通会影响结果。固定时间步长用于复拍，以上数据不能换算成游玩帧率。可查阅[旧版记录](qa/vesper/optics/before.log)、[本轮记录](qa/vesper/optics/after.log)、[进楼测试](qa/vesper/access.log)与[道路测试](qa/vesper/optics/city.log)。

另存当前实机画面到 `qa/vesper/optics/preview` 的命令如下。

```sh
godot --path game --audio-driver Dummy --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_optics.gd -- review preview
```

## 第一次进入

Windows 上双击 [Run_Vesper.bat](Run_Vesper.bat)。如果 Godot 4.8 装在其他位置，可以将可执行文件拖到启动器上。也可在编辑器中打开 [vesper.tscn](game/scenes/vesper.tscn)，按 F6 运行当前场景。F5 仍进入原游戏。

```sh
godot --headless --path game --import
godot --path game res://scenes/vesper.tscn
```

首次抵达玻璃市集时，右前方约 15 米就是 **Ion Exchange**，门牌 `192-192 A`。认准门旁绿色的 `OPEN` 灯箱，走近按 F 开滑门，沿大厅中央的铜线直走约 20 米就到电梯。站在电梯前按 F、End、Enter 可以去 30 层看街景。返回时在电梯前按 F、Home、Enter，沿 `STREET` 指示走出大门。继续沿街北行能到行星仪广场。

| 操作 | 按键 |
| --- | --- |
| 移动、转向 | WASD、鼠标 |
| 慢走、冲刺、跳跃 | Ctrl、Shift、空格 |
| 切换第一与第三人称 | V |
| 查看附近楼门或当前楼层平面图 | 按住 Tab |
| 开大门或呼叫电梯 | 靠近后按 F |
| 在电梯中选层 | 输入数字，或 W / S、上下键、滚轮逐层选择，PgUp / PgDn 跳十层 |
| 大堂、最高层 | Home、End |
| 确认、取消选层 | Enter 或 F 确认，Esc 取消 |
| 打开或收起城区地图 | M、N 或 Esc |
| 标记或取消主广场 | 行走时按 1–6，或在地图中点击地点、选 1–6 后按 Enter，重复选择取消 |
| 前往其他星球 | P 打开航图，1–3 选星球，4 选空间站，Enter 设定航线。回标记点按 F 登船 |
| 在最近路口上空俯瞰 | 室外按 B 切换，滚轮升降，鼠标转向 |
| 显示或隐藏界面 | H |

## 六个目的地

| 站号 | 城区 | 主广场 |
| --- | --- | --- |
| 01 | Glass Market · 玻璃市集 | 霓虹灯箱、夜铺和悬浮行星仪 |
| 02 | Kiln Harbour · 窑港 | 琥珀色雾霭下的九座炉塔 |
| 03 | Zenith · 天顶区 | 企业楼群中央的北方尖塔 |
| 04 | Afterglow · 余晖区 | 三股发光螺旋围绕脉冲剧场 |
| 05 | Rain Gardens · 雨庭 | 叠层住宅间的巨型集雨器 |
| 06 | Old Brass · 黄铜旧城 | 低层街巷尽头的金色日轮门 |

[城区地图](qa/vesper/map_0.jpg)中的虚线表示目标方位。[左上角罗盘](qa/vesper/bearing_0.jpg)指向主广场中心，给出水平直线距离。沿东西主路可转入各区的南北大街，再从南侧进入广场。按 1 标记离初始落点约 184 米的行星仪，向北穿过门楼，在第一个路口右转，沿广场南沿向东走到中央步道后左转。进入地标周边 25 米时罗盘显示 AT PLAZA。

[立体交通实拍](维斯珀立体交通.html) · [路网及验证](VESPER_INTERCHANGES.md)。按 **7** 标记本区立交，再按一次取消。也可以在地图上选择城区后按 7 标记那里的互通。导航只改变罗盘目标。从玻璃市集初始落点向南走到下一条东西大道，再往东走一个街区，就能看到钢拱桥。南北地面车道从下方穿过，东西向四车道翻过桥面，再往上是两条快速路。东南侧是螺旋匝道、夜市和充电场。车流遵守信号灯，保留高架轨道列车和路边充能车位。行人、接待员和交通属于环境演出，尚未接入驾驶或乘车。

## 进楼探索

全城 558,828 栋大楼中有 **111,766 栋** 对外开放，按总数的 20% 四舍五入到整栋。每栋楼有固定街块号和 A–D 栋号。按住 Tab 可以看附近九个街块的入口位置与直线距离。门洞位于临街面中央，绕到另一面时可参考提示中的东南西北方向。其余 447,062 栋为实体封闭楼，临街面采用橱窗、广告和建筑材质，接近时会显示 `No entry`。沿街店面是外观陈设。

人物高 1.75 米，楼座占地从 45 × 45 米扩大为 77 × 77 米，主入口净宽 3.2 米、高 3.25 米。首层门厅净高 8.7 米。大厅有接待区、休息区和各区主题展品，两翼、后廊共 36 间房。楼上层高 4 米，每层有 6 间房和一圈临窗步道。斜顶建筑的尖顶部分不列入可选楼层。

进门可以从街面直接步行通过。电梯按楼层高度切换当前室内层，窗外是同一座城市。房间按地址和楼层组合 13 套空间站陈设，含阅览室、茶室、设计室、实验室等，家具及桌面物品按距离加载。相同房型会重复，物件暂时不能拾取。只保留当前楼层，返回街面离开大门后释放室内实例。

## 规模与验收

城市平面由 384 × 384 个 192 米街块组成，边长 73.728 公里。街区以整数坐标为地址，按位置确定建筑和街具。路网使用正交网格，远距离探索会遇到重复的建筑和道路组合。运行时最多保留 15 × 15 个街块，近处 5 × 5 个街块生成地面细节与碰撞，向外依次简化。移动约一公里后将渲染原点移到玩家附近。

在东西向主路两端各预留 2 米，得到 73,724 米的直通路线。以下时长按角色速度和距离计算，未计入停留和绕行。

| 速度 | 横穿用时 |
| --- | --- |
| Ctrl 慢走 1.9 米/秒 | 约 10 小时 47 分 |
| 默认移动 4.6 米/秒 | 约 4 小时 27 分 |
| Shift 冲刺 7.8 米/秒 | 约 2 小时 38 分 |

[城市测试](game/tests/vesper_city.gd) 逐块生成东西主路、南北支路与六座主广场入口的 1,760 个街块，检查宽 2 米、高 2.1 米的通道。测试还覆盖键鼠标记、角色着地、镜头切换、在城区交界处跨越渲染原点和边界护墙。[进楼测试](game/tests/vesper_access.gd) 统计全城开放比例，覆盖六区、八种楼座与入口朝向组合、封闭楼碰撞、滑门、房间门洞、乘梯往返、离楼回收和房间内原地标记。[星际往返测试](game/tests/surface_travel.gd) 用真实输入事件验证本地标记、取消选星、禁止重载当前星球和三颗星球间的切换。

```sh
godot --headless --path game --fixed-fps 60 --script res://tests/vesper_city.gd
godot --headless --path game --fixed-fps 60 --script res://tests/vesper_access.gd
godot --headless --path game --fixed-fps 60 --script res://tests/surface_travel.gd
```

在第一条测试命令末尾加上 `-- endurance` 可多跑一段连续冲刺测试。它会用角色控制器向北行进约 1.14 公里，记录 8,800 个物理帧中的离地次数和单步距离偏差。

后续在章节系统完成目的地选择与存档交接后，可通过 `get_tree().change_scene_to_file("res://scenes/vesper.tscn")` 切入。当前独立启动器直接加载该场景。城市布局见 [plan.gd](game/scripts/vesper/plan.gd)，流式加载与控制见 [city.gd](game/scripts/vesper/city.gd)。

## 美术资产

楼体、交通和公共设施由场景代码生成。地面与建筑复用项目已有的 [表面材质](game/assets/surfaces/SOURCES.md)、角色、店铺画报、环境声和脚步声。第七轮改用五张[广告图集](game/assets/vesper/adverts/)，由内置 ImageGen 生成，详见[入选画稿提示词](tools/vesper_adverts/PROMPTS.md)。旧版双语字模和四联大屏已从维斯珀的材质引用中移除。

下方留存早期四联广告的历史提示词，供复核旧截图时参考。

> Create one wide landscape 2:1 game texture atlas. Full bleed graphic design artwork divided into exactly FOUR EQUALLY WIDE TALL VERTICAL STRIPS, edge to edge with NO gaps, borders or margins, each strip 25% of image width and full height. Each strip is a different futuristic cyberpunk commercial poster designed to be displayed on gigantic skyscraper video screens in an original offworld metropolis. Crisp photoreal cinematic fashion photography mixed with extremely confident high-end graphic design, brilliant saturated color lighting, rich blacks and high contrast, elegantly typeset large brand marks, sparse tiny technical typography, Japanese editorial influence. Each poster must work independently when sliced. LEFT quarter: vivid vermilion red background, huge striking side profile closeup of an original adult East Asian female android with slick black bob, glossy black ceramic high collar, chrome temple implants and ear, head turned to right, thin white ring behind her head, big white word "MIRAI" near bottom. SECOND quarter: electric cyan background, closeup macro glossy metallic black futuristic energy drink can suspended diagonally in turquoise liquid splash, droplets frozen, acid lime graphic, text "VOLT" on can. THIRD quarter: deep indigo to fuchsia background, huge opalescent white translucent iridescent jellyfish swimming with luminous pink trailing tendrils, big white type "LUCID" near top. RIGHT quarter: warm vivid saffron orange, white and black graphic poster, cropped photoreal astronaut helmet with smoked black visor reflecting tiny pinpoint lights, large brutalist type "ORBIT" near bottom, tiny barcode and warning stripes. All original fictional identities. Flat 2D asset sheet only, straight on, no scene, no city, no mockup, no framing, no watermark.
