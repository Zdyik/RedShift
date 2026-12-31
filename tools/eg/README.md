# 维斯珀夜景与 E、G 实机复核

## 实体招牌和字形

[门牌与编号对照](../../qa/evidence/lettering/plates.html) · [店铺字体实拍](../../qa/evidence/lettering/fonts.html) · [同机位对照](../../qa/evidence/lettering/signs.html) · [字体来源与授权](../../game/assets/fonts/world/SOURCES.md)

在项目根目录运行。每次等上一进程结束，四张地图依次采集。下表中的实拍命令接在 `godot --path game --windowed --resolution 1600x900 --fixed-fps 60 --disable-vsync --audio-driver Dummy` 后面。

| 位置 | 实拍参数 |
| --- | --- |
| 维斯珀六区 | `--script res://tests/vesper_type.gd -- review lettering` |
| 飞船、空间站七层 | `--script res://tests/ch01_type.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 decks=1 lettering=1` |
| 布吕梅尔 | `--script res://tests/brumere_type.gd -- review lettering` |
| 镜岚 | `--script res://tests/jing_type.gd -- review lettering all` |

保留 `lettering` 参数可把新图存到 `qa/evidence/lettering/final`。门牌对照页使用 `qa/evidence/lettering/previous` 中改动前的同名机位，全部机位页使用 `qa/evidence/type` 中更早的版本。运行 `python -B -X utf8 tools/eg/signs.py` 重建三个页面。没有旧图的机位仅展示新版。固定时间步和静音采集只用于复核画面。

运行 `godot --path game --headless --script res://tests/sign_craft.gd` 检查店名、楼名和立体字的尺寸、字面方向与安装深度。运行 `godot --path game --headless --script res://tests/brumere_type.gd -- review moulds` 检查铁路铸字。两次都应确认日志中没有 `Triangulation failed`，引擎可能只报告个别笔画的问题且继续渲染。

## 当前版本 · 霓虹街景与落地窗

[六区同机位对比](../../qa/evidence/lighting/vesper.html) · [落地窗对比](../../qa/evidence/lighting/vesper.html#glass) · [三组静帧对照](../../qa/evidence/lighting/night-comparison.jpg) · [街景实录 24 秒](../../qa/evidence/lighting/crossing.mp4) · [落地窗横移 8 秒](../../qa/evidence/lighting/glass.mp4)

街景参考了[涩谷十字路口的夜景](https://www.audleytravel.com/japan/places-to-go/tokyo)和[涩谷中心街雨夜照片](https://kilala.vn/kham-pha-nhat/shibuya.html)。从街角大屏、各家店招和路面积水的反光中提取色彩分布。所有游戏内画面沿用项目自有街区和现有素材。

- 弱化高架下的灰雾、路口水汽和低云，保留远楼的空气感。减少街灯和大屏的宽幅光晕，保留广告细节。店招、街边灯池、积水与车漆反射按商铺取色。
- 在部分商业建筑裙楼布置与下方营业店铺一致的多层招牌。常亮 LED 安装在雨棚、招牌下沿和人行天桥两端的灯槽。保留金属边框和遮光结构，高楼外轮廓没有加灯带。
- 近窗降低整间房的重复提亮，补入柱子、框体内缘、遮阳帘的视差和遮挡。办公塔楼减少连续重复的设备间。中远景按窗格占据的像素数补偿顶灯和工作区的亮度。不同距离仍是近似模拟，玻璃后的场景使用视差和已有室内图集。

### 本轮复拍

以 1280 × 720、24 Hz 固定时间步、高画质运行 `res://tests/eg_lights.gd`，参数为 `-- review steady motion detail crossing`。各街区七个机位，加四个落地窗机位，合计 46 个。路口、店铺、仰视、正视落地窗各记录 192 帧，其余机位各一帧，共 810 帧。每段先固定 3 秒，再横移 5 秒。录像用于视觉检查，不能推算实际游戏帧率。

运行 `python tools/eg/steady.py` 更新本机对照页。街区与上轮对照，四组落地窗使用本轮改玻璃之前的试拍作对照，那时天空和街面已初步调整。通过 `python tools/eg/measure_windows.py` 检查相同外墙取样范围，Afterglow 亮部占比从上轮的 8.50% 回到 3.25%。另在正视落地窗画面取 (424,380)–(995,502)，平均灰度由试拍的 142.15 降至 67.23。灰度衡量画面明暗，不能直接代表材质真实感。远景复查以窗排和暗部是否保留为准，近景可看顶灯、室内柱和窗框之间的遮挡。

## 上轮版本 · 高楼强内透

[六区 24 组对比和 6 个近窗机位](../../qa/evidence/lighting/vesper.html) · [24 秒实机回放](../../qa/evidence/lighting/vesper.mp4) · [左为去灯带初版，右为当前版本](../../qa/evidence/lighting/interior.jpg) · [Zenith 办公室近景](../../qa/evidence/lighting/after/detail2.jpg)

观察办公层顶灯、暗室和隔墙如何打断连续窗排，可看 Clay LeConey 的[曼哈顿中城办公楼夜景](https://unsplash.com/photos/a-very-tall-building-with-lots-of-windows-at-night-Ojb6qrHPd-Q)。观察远近楼群的明暗关系、暖色房间和冷色玻璃，可看 Fritz Hoffmann 的[上海浦东摄影集](https://www.chinafile.com/photo-gallery/building-icon)。这些照片仅供观察，游戏继续使用项目内的窗面、办公室和金属素材。

- 高楼已撤掉装饰 LED。办公楼按楼层、租户和相邻窗格组织照明，住宅和酒店保留较暖的房间与暗窗。不同朝向的窗帘、家具和隔墙可以独立变化。天花板灯具只在视线穿过玻璃到达顶面时出现，窗框承接同一室内光色。
- 玻璃根据街宽、对楼高度和观察方向估算倒影。窗帘、隔断、后墙处在不同深度。楼顶观景室保留内透，金属接受环境反射。店招、车身反射及街边装饰灯停止循环换色，交通信号和转向灯仍按功能变化。
- 远处按屏幕上窗格占据的像素数逐渐切到带多级缩小纹理的整幅办公楼窗面。窗格分不清时仍保留窗排和暗部。远景亮窗无法和近景每个房间一一对应，玻璃倒影也不会精确复现对楼。固定街区仍有重复的窗型和屋顶轮廓。

### 复拍与抽查

Godot 4.8 Forward+ 高画质，1280 × 720。脚本为 `res://tests/eg_lights.gd`，参数为 `-- review steady motion detail`，固定 24 Hz。六区各五个视角，合计 603 张，含三段各 192 帧的连续镜头。视频依次为 Afterglow 俯瞰、Rain Gardens 仰视和 Glass Market 店面，每段固定 3 秒，再横移 5 秒。录像不代表实际游戏帧率。页面由 `python tools/eg/steady.py` 生成，使用本机巡检目录中的文件。

运行 `python tools/eg/measure_windows.py` 可使用 FFmpeg 检查 Afterglow 俯瞰画面中的两块外墙。坐标从左上角开始，包含端点，范围为 (170,335)–(650,543) 和 (786,165)–(1190,398)，共 195,299 像素。亮部按首帧 JPEG 灰度 ≥145/255 统计，亮度变化按第 1 至 71 帧逐帧相对第 0 帧的绝对灰度差 ≥25/255 统计，再取比例均值。

| 同机位 | 首帧平均灰度 | 亮部占比 | 静止段明显亮度变化占比 |
| --- | ---: | ---: | ---: |
| 灯带旧版 | 48.93 | 2.74% | 0.529% |
| 去灯带初版 | 43.98 | 1.47% | 仅拍静帧 |
| 当前内透 | 59.12 | 8.50% | 0.208% |

样本含窗框、暗墙和玻璃，也受反射、抗锯齿与 JPEG 压缩影响。亮部占比不能当作房间开灯率。移动时的细线稳定性需单独查看录像。

以上为上轮强内透试验的记录。当前版本使用页面顶部的霓虹街景与落地窗方案。

## 历史版本 · 装饰灯带试验

[旧版 36 秒录像](../../qa/evidence/eg/vesper.mp4) · [彩窗初稿和当时的内透，左旧右新](../../qa/evidence/eg/windows.jpg) · [同机位相隔 5.4 秒](../../qa/evidence/eg/led.jpg) · [六区与 17 项对比页](../../qa/evidence/eg/index.html) · [原始巡检清单](../sweep/complete.md)

### 旧版玻璃保留室内光，LED 承担换色

- **0–12 秒，Glass Market。** 看路两侧不同店招的灯色、路面反光和车身高光。六个街区的店面都可以同时出现多种颜色。招牌保持图案、暗部和白字，约 8.3–14.9 秒完成一轮。近处灯池仍有 18 个商铺灯位，沿用现有阴影分配。近处车漆、车窗和地面利用同一张街边店铺位置表估算反射。这个投影会受简化的墙面位置和视角影响。
- **12–24 秒，Rain Gardens。** 看左侧金属竖槽和远处楼顶的 LED。建筑装饰灯按楼栋缓变，约 12–23.8 秒一轮。压暗检修缝和灯槽端部，楼顶红色警示灯保留原色。
- **24–36 秒，Afterglow。** 看圆形灯牌和右侧高楼。窗玻璃、转角房间、裙楼高窗、窗框与楼顶观景室都不接收换色程序。窗内用稳定的冷白、暖白和暗室形成层次，保留工作台、家具、窗帘、玻璃反射和视差。附近的 LED 仍可在玻璃上反光。

参照 CD PROJEKT RED 的[夜之城照明分享](https://gdcvault.com/play/1027959/Advanced-Graphics-Summit-Cyberpunk-2077)与 [BlueTwelve 的《Stray》制作访谈](https://www.unrealengine.com/developer-interviews/28-people-and-two-cats-inside-the-making-of-stray)中的街景。此处采用项目自己的灯池、材质、海报和图集。没有引入商业游戏资源。

### 采样与限制

Godot 4.8 Forward+，六区各拍俯瞰、仰视、街口和店面四个机位。三组连续镜头以 24 Hz 固定时间步渲染，每隔一帧取一张，1280 × 720，共 432 张。仅 Glass Market 街面做了灯池连续记录，7 盏可见商铺灯全部换色。其他五个店面机位记录了各自的灯位分配。固定时间步录像不能说明游戏运行帧率。

额外抽查 Afterglow 俯瞰画面的四块窗区，原点在左上角，矩形端点均包含在内。坐标为 (730,119)–(825,192)、(1027,455)–(1126,518)、(297,406)–(365,496)、(602,378)–(676,437)。在第 0、65、118 张实录帧，逐像素取相对第 0 帧的 RGB 通道差，最大通道差减最小通道差达到 25/255 计为明显色移。24,283 个像素中，彩窗初稿 4,373 个，最终版 334 个。统计包括窗框、雨和邻近灯具反射，受 JPEG 压缩影响。彩窗初稿仅作本次修正的对照，图文页的“改前”保留更早的原始基线。

## E 类共 12 项，按空间用途减少重复

| 编号 | 复核内容 | 参考 |
| --- | --- | --- |
| [Q43](../../qa/evidence/eg/index.html#Q43) | 维斯珀六区门厅、休息位、展台与顶层分别对应咖啡、货运、观测、音乐、苗圃、修钟 | [GDC 场景叙事](https://www.gdcvault.com/play/1024302/Level-Design-Workshop-A-Narrative) |
| [Q10](../../qa/evidence/eg/index.html#Q10) | 镜岚街边货栈、布行、茶座和香座按用途分配摊位、桌凳与使用痕迹 | [故宫《清明上河图》](https://www.dpm.org.cn/collection/paint/228226.html) · [City Sample](https://dev.epicgames.com/documentation/unreal-engine/city-sample-project-unreal-engine-demonstration) |
| [Q63](../../qa/evidence/eg/index.html#Q63) | 布吕梅尔五站的候车区、雨棚和货运位按货种区分 | [铁路行李车馆藏](https://collection.sciencemuseumgroup.org.uk/objects/co210041/luggage-trolley-north-british-railway) · [OpenTTD 站场](https://bananas.openttd.org/package/newgrf/4a430002) |
| [Q21](../../qa/evidence/eg/index.html#Q21) · [Q76](../../qa/evidence/eg/index.html#Q76) | 空间站餐桌分服务阶段，绘图和校样台区分器材、纸样和朝向 | [Epic 组装案例](https://dev.epicgames.com/documentation/unreal-engine/procedural-content-generation-in-electric-dreams) · 复用已有的 [Poly Haven 文具](https://polyhaven.com/a/stationery_supplies)与[相机](https://polyhaven.com/a/Camera_01) |
| [Q22](../../qa/evidence/eg/index.html#Q22) | R3 设备、转换、住宅和种植层分开，侧翼和远景按同一楼层安排百叶和设备 | [Epic 城市制作](https://www.sidefx.com/community/unreal-engine-5/) · [Godot 建筑生成器](https://github.com/Oli4k/building-generator) |
| [Q74](../../qa/evidence/eg/index.html#Q74) | 六类控制台共用一张按需刷新的仪表图集，读取灌溉、涂装、鱼群、扫描、三路电网和星图状态 | [NASA Open MCT](https://github.com/nasa/openmct) |
| [Q85](../../qa/evidence/eg/index.html#Q85) | R4 三处站点分别设候船廊、观景双筒镜和育苗槽，检查正向与反向 | [西雅图滨水步道](https://seattle.gov/waterfront/projects/overlook-walk) · [海藻苗圃](https://alaskaseagrant.org/event/kodiak-kelp-nursery-workshop-2026/) |
| [Q27](../../qa/evidence/eg/index.html#Q27) · [Q29](../../qa/evidence/eg/index.html#Q29) | 飞船检修板、扶手、驾驶座底部与仪表布线 | [飞船维修分区](https://robertsspaceindustries.com/en/comm-link/transmission/20935-Engineering-Gameplay-Guide) · [Orion 驾驶舱](https://www.nasa.gov/wp-content/uploads/2026/01/a2-reference-guide-012825.pdf#page=89) |
| [Q31](../../qa/evidence/eg/index.html#Q31) · [Q36](../../qa/evidence/eg/index.html#Q36) | 船长室、餐厅分开陈列图册，货架补绑带、卡扣、接液盘及空位 | [国会图书馆藏书支撑](https://ask.loc.gov/preservation/faq/421938) · [空间站收纳](https://ntrs.nasa.gov/api/citations/20260001596/downloads/LongDurationSpaceflightHabitabilityLessonsLearned3.pdf#page=43) |

## G 类共 5 项，检查机械结构与动作

- [Q04](../../qa/evidence/eg/index.html#Q04) 和 [Q39](../../qa/evidence/eg/index.html#Q39) 沿用现行道路交通，旧飞车已被替换。给七款载具补底部结构，用同一辆 KARST 复拍三个距离和制动过程。列车区分窗框、顶灯、座位、乘客遮挡和视差。参考[丰田传动布局](https://global.toyota/en/newsroom/toyota/27541875.html)、[西门子地铁](https://press.siemens.com/global/en/pressrelease/wiener-linien-and-siemens-present-design-new-metro)和 [Godot 室内视差](https://github.com/Rytelier/Godot-4-interior-mapping-shader-no-cubemap)。近中远机位独立取样，未连续穿越全部细节切换距离。
- [Q26](../../qa/evidence/eg/index.html#Q26) 让主喷口的喉口、内衬和尾焰响应推力，保留熄火余热。对照点火、巡航和满推。参考 [Waterfall](https://github.com/KSPModStewards/Waterfall) 和 [NASA 喷嘴剖面](https://www.nasa.gov/aeronautics/aeronautics-stem/bga/nozzles/)。
- [Q70](../../qa/evidence/eg/index.html#Q70) 和 [Q73](../../qa/evidence/eg/index.html#Q73) 共用沿半径扭转的叶片剖面。Pipit 展机和机坪机体有空腔导流罩、支撑与轮毂。Dynamo 用 19 片转子、27 片固定导叶和检修环。测试直接切入联机状态，录制 6 秒、每秒 20 张的加速过程，未完成解谜或发放奖励。参考 [NASA 转子与定子](https://www.grc.nasa.gov/www/k-12/airplane/encp.html)与[参数化风扇](https://github.com/hyperair/fan-blades)。

## 复拍

每次等上一进程退出。用项目根目录运行 Godot，参数包括 `--path game --disable-vsync --audio-driver Dummy`。以下为改后采集参数，测试图片位于 `qa/evidence/eg`。

| 脚本 | 固定时间步与分辨率 | 脚本参数 |
| --- | --- | --- |
| [夜景](../../game/tests/eg_lights.gd) | 24，1280 × 720 | `-- review motion` |
| [维斯珀高空幕墙](../../game/tests/vesper_air.gd) | 24，1280 × 720 | `-- review motion` 拍摄六区，`-- review pilot` 只采集试拍图。无窗口运行 `-- review layout` 可核对近远两档幕墙地址。 |
| [维斯珀](../../game/tests/eg_vesper.gd) | 30，1600 × 900 | `-- review` |
| [镜岚](../../game/tests/audit_jing.gd) | 30，1280 × 720 | `-- eg` |
| [布吕梅尔](../../game/tests/audit_brumere.gd) | 60，1280 × 720 | `-- eg` |
| [空间站和船内](../../game/tests/audit_station.gd) | 60，1280 × 720 | `-- test=districts ch=1 q=2 docked=1 manual_dialog=1 eg=1 spin=1`，可用 `only=` 后接逗号分隔的机位名 |
| [飞行与喷口](../../game/tests/eg_engines.gd) | 30，1280 × 720 | `-- test=flight ch=1 q=2`，仅喷口加 `nozzles=1` |

对照页的 102 组 E、G 同机位与 24 组夜景分开计数。另有 14 张补图和 6 段连续帧。布吕梅尔前后两轮各有 28 条 `OpVectorExtractDynamic is not supported yet` 提示，均完成 15 个机位。该提示仍在，未定位具体来源。人物模型未改动。

使用 `python -B -X utf8 tools/sweep/build.py` 和 `python -B -X utf8 tools/eg/compare.py` 依次重建两个本地页面。对比图、合辑与运行日志是本地采集文件。

### 维斯珀高空节目

`python -B -X utf8 tools/eg/skyline.py` 从游戏着色器和两张贴图生成本地幕墙预览。四组节目分别是 STB 生技标志、VEX 行情、AXM 倒计时和 MIRA 仿生人。只有 MIRA 使用少量繁体字和片假名。文字图集可用 `tools/eg/skytype.ps1` 重建。

`qa/evidence/lighting/programs.html` 单独预览发光层。它不包含游戏的窗框、雾和曝光。等 `air/` 下的 24 个拍摄机位和 `air.mp4` 全部就绪，重新生成的 `air.html` 会自动显示六区对比页。实机拍摄一次只运行一个调试窗口。
