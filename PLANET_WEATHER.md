# 三颗行星的动态天气

[同机位实机对照与分轨试听](行星天气实机对照.html) · [气候脚本](game/scripts/planet_forecast.gd) · [场景接入](game/scripts/air_cycle.gd)

## 局部风、雨线与雨后干燥

[三地风向与退水实机录像，52.5 秒](qa/evidence/downpour/wind/wind-and-drying.mp4)　·　[降雨机位脚本](game/tests/rain_wind_review.gd)　·　[蒸发与水量验证](game/tests/pavement_drying.gd)

实机录像把降雨固定在 19 mm/h，使用静止的水平镜头。表内数值是相邻帧亮度变化估算的雨线主倾角中位数，正值向画面右侧倾斜，负值向左。行人、车灯和雨线透视都会影响结果。镜头运动中，观察到的倾角也会随玩家速度变化。

| 机位 | 无风 | 微风 0.35 m/s | 向右横风 8 m/s | 向左横风 8 m/s |
| --- | ---: | ---: | ---: | ---: |
| 镜岚长街 | −0.2° | 0.6° | 21.5° | −32.8° |
| 布吕梅尔站前 | −0.2° | 0.6° | 35.4° | −29.4° |
| 维斯珀街谷 | 0.8° | 0.7° | 14.3° | −10.7° |

参考风速与雨强分别取样。雨滴和植被共享局部阵风，雨丝方向和位移都采用落点附近的水平速度。镜岚与布吕梅尔复用上风方向的两层高度图，维斯珀按街谷朝向、路口和顶棚削弱横风。该近似保留空间变化，尚未求解建筑背后的回流涡旋。可参阅[苏黎世联邦理工学院的风驱雨介绍](https://blogs.ethz.ch/INTObuildingphysics/01-home-page/06-simulations/06-03-wind-driven-rain/)。

地表分别保存薄膜、连通积水和低洼滞水。水量按毫米累计，排水、下渗、蒸发分别扣除。蒸发需求借用 [FAO-56 逐小时计算方法](https://www.fao.org/4/X0490E/x0490e08.htm)估算，气温和相对湿度来自地图气候、云量、雾和时段。地表水量沿用压缩的降雨时间尺度，游戏运行 1 分钟约相当于 10 分钟降水与蒸发。视频的雨后时间标注采用游戏运行时长，各阶段为固定机位分时取样。镜岚切换时段只影响之后的水量变化。

在三个气候下输入同一场雨，雨停后保持阴天。120 秒后，镜岚、布吕梅尔、维斯珀的归一化湿润度分别约为 0.73、0.89、0.97。这个量控制材质表面的湿润程度，积水覆盖率还取决于凹处的高度和纹理。视频里镜岚雨后放晴，干燥会更快。

## 各地的天气

每个地区先进入有代表性的天气，随后经历完整的天气过程。镜岚从晴天转多云，布吕梅尔从低云转细雨，维斯珀落地时已经在下雨。一次天气通常维持 21 至 44 秒，过渡另用 12 至 22 秒。首组之后按组打乱顺序，持续时间、风和雨势也会变化。切换镜岚时段、旅行或移动渲染原点不会重新抽取这一段天气。时间用游戏秒计算，暂停场景树时停止。

| 地区 | 有雨时长占比 | 最常见的变化 | 特殊情况 |
| --- | ---: | --- | --- |
| 维斯珀 | 89.8% | 连续降雨中穿插急雨和短暂雨歇 | 停雨后保留湿玻璃、路灯反光与排水过程，行人收伞 |
| 布吕梅尔 | 74.2% | 低云、雾、细雨和强降雨 | 无雨时云量仍超过八成，灯光保留暖色 |
| 镜岚 | 31.1% | 晴、多云、阴、雾、阵雨和雷暴 | 偶尔飘雪，有短时挂雪和路面薄雪 |
| 空间站 | 不参与 | 沿用原有局部空气效果 | 不创建行星天气、降水和声音节点 |

表中占比来自固定种子 103、每图 7200 秒、每 0.25 秒一次的模拟，统计降雨强度大于 0.02 的时间段。没有把薄雾、雪和雨后湿地算作下雨。实际游玩的随机种子和每次观测长度会影响结果。

## 参考与应用

- 育碧在《孤岛惊魂 6》中讨论了云、散射、雾、粒子、水面和树木的共同调度。这里统一传递风速、雨势、积水、云量和云闪，同时保留三张地图原有的光色设计。[Ubisoft 技术文章](https://www.ubisoft.com/en-us/company/how-we-make-games/technologies/articles/simulating-tropical-weather-in-far-cry-6)
- Guerrilla 的《地平线》分享强调云层形状和光照随时段变化。这里沿用现有天空和云层采样，按天气调节云层遮光、地面直射与环境填光。没有引入全景体积云光线步进。[Guerrilla 云层渲染资料](https://www.guerrilla-games.com/read/the-real-time-volumetric-cloudscapes-of-horizon-zero-dawn)
- 《勿忘我》的渲染演讲讨论了按强度筛选雨滴和分层遮挡。这里用同一落点和时间计算雨丝、回弹和雨圈。维斯珀沿用街区屋顶和高架遮挡，另两地在镜头周围逐步更新 24 米见方的高度图，补入无碰撞的建筑挑檐和棚顶。[GDC Europe 演讲，第 134–136 页](https://seblagarde.wordpress.com/wp-content/uploads/2013/08/gdce13_lagarde_harduin_light.pdf#page=134)
- 降水档位参考美国国家气象局按小时雨强区分轻、中、强降雨的做法。小雨、中雨、大雨和暴雨分别以每小时 1.1、5.2、13、32 毫米为中心，随后叠加波动。这些是视觉模拟值，暴雨阈值是游戏内约定。[NWS 降雨强度资料](https://www.weather.gov/media/surface/WSOH8.pdf#page=93)
- 云闪先照亮天空和场景，雷声按 343 米每秒计算传播时间。模拟距离约 440 至 2710 米，间隔约 1.3 至 7.9 秒。室内会更明显地压低近处雨滴声，保留低频滚雷。[NWS 雷声传播资料](https://www.weather.gov/safety/lightning-science-thunder)

## 调参与边界

- 在 `planet_forecast.gd` 的 `STATES` 调整云量、雨强、基准风速与飘雪量，在 `SYSTEMS` 调整地区天气次序。雨天另抽取风强。回放水膜厚度时需要相同的天气种子与日照历史。
- 镜岚与布吕梅尔共用镜头周围的近景粒子。遮挡每格 1 米，细小缝隙、移动物体及多层屋檐只能近似。高空地图总览不绘制贴近镜头的粒子，远景保留云雾和光照。没有模拟多年积雪、洪涝、水位上涨和闪电伤害。
- [雨、风和雷声音效生成脚本](tools/weather_audio.py) 只用 Python 标准库。游戏将独立音轨接到 Environment 总线，遵守音量设置。三个循环素材的导入配置应保留循环模式。对照页试听的是原始音效。
- 图库里的云闪为单帧。实机云闪是单次短脉冲，无持续频闪。截图直接由 Godot 视口保存到本地 `qa/evidence/weather`，此目录按项目惯例由版本控制忽略。

## 雨滴撞击与回弹

[本轮五个机位与前后对照](雨滴落地实机对照.html)　[20 秒有声实机片段](qa/evidence/downpour/impacts/rain_impacts.mp4)

雨滴接触的时刻和位置同时驱动凹陷、回弹波峰、反光和碎水珠。暴雨增加近处的细小落点，在积水上留下较长的波纹，在粗糙表面形成较低的碎溅。喷起的水珠有独立的速度、发射方向和重力轨迹。片中维斯珀排水沟为新增机位，其余四处可拖动分界线比较。人物和车辆会随时间移动。

- 参考了[雨滴高速撞击固体表面的研究](https://www.cambridge.org/core/journals/journal-of-fluid-mechanics/article/abs/mechanism-of-a-splash-on-a-dry-solid-surface/9D8694016228F445D9EEA10295B2C65B)与[SIGGRAPH 的城市雨景渲染资料](https://www.realtimerendering.com/advances/s2006/Chapter3-Artist-Directable_Real-Time_Rain_Rendering_in_City_Environments.pdf)。实际演算使用有限的局部落点、反射扰动和弹道近似。中档保留撞击主体，高档增加两组独立回弹，低档关闭这层细碎飞沫。
- 近景优先使用登记的物体轮廓。车体沿用车辆的两个碰撞盒，长椅按座板的朝向和高度记录。附近最多保留 16 个矩形。维斯珀的街道、坡道、高架和部分棚顶共用遮挡信息。其他物体在 Forward+ 下使用[视口深度和法线](https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html)尝试修正落点。未登记的细小物件、透明物件、视野外表面或多层结构仍可能穿透或漏接。
- 在环境总线加入敲击、溅水和顶棚三条音轨。按地面类型、路沿距离、积水和遮挡混音。视频仅重混各机位记录的六条雨风音轨，不含角色、车辆和其他环境声，未对每个雨点单独定位。

重新拍摄时从项目根目录依次执行，等待上一条退出后再启动下一条。图片、每个机位的音量与音调存放于本地 `qa/evidence/downpour/impacts/after`。对照静帧取自改动前的记录。

```text
godot --path game --audio-driver Dummy --resolution 1600x900 --fixed-fps 30 --script res://tests/air_jing.gd -- review climate downpour impacts quick movie pick setts street arch
godot --path game --audio-driver Dummy --resolution 1600x900 --fixed-fps 30 --script res://tests/air_brumere.gd -- review climate downpour front impacts quick movie pick 0 bench stone arrival shed
godot --path game --audio-driver Dummy --resolution 1600x900 --fixed-fps 30 --script res://tests/air_vesper.gd -- review climate downpour impacts quick movie pick gutter kerb street
godot --headless --path game --script res://tests/rain_motion.gd -- impacts
python tools/weather_impact_reel.py
```

## 大雨与暴雨的近景表现

看[分机位视频和旧版对照](降雨实机对照.html)。每段视频都是同一机位的连续 120 帧，按每秒 30 帧播放。新旧静帧分别选取同一雨量档位，采集时间、风向、交通与天空可能不同。对照页使用本地 `qa/evidence/downpour` 的素材。

- **雨滴如何成像**　[哥伦比亚大学的雨丝实验与数据](https://www.cs.columbia.edu/CAVE/databases/rain_streak_db/rain_database.html)展示了光源方向、视角和水滴振荡造成的明暗差异。[Halder 等人的论文](https://openaccess.thecvf.com/content_ICCV_2019/papers/Halder_Physics-Based_Rendering_for_Improving_Robustness_to_Rain_ICCV_2019_paper.pdf)和[公开实现](https://github.com/astra-vision/rain-rendering)把可分辨水滴与远处消光分开考虑。这里用毫米量级的直径计算像素覆盖，按雨滴相对镜头的速度和投影距离求拖影。靠近镜头时，亮度分散到更宽的模糊区域。亮点位置、断续和两端衰减由着色器计算。
- **中景与灯下的雨**　参考 [SIGGRAPH 实时渲染课程的分层雨幕](https://advances.realtimerendering.com/s2006/Course_26_SIGGRAPH_2006.pdf#page=51)，细雨分布在不同深度，在世界坐标中随风移动。启用时程序生成 16 组细雨与溅雾样本，缩小时使用预过滤。每帧对选中的最多 8 盏点光源和聚光灯更新位置、颜色、范围与光锥，按观察方向近似逆光亮度。光源筛选约每 0.14 秒一次。未逐滴追踪阴影或折射，透过雨滴看到的是渲染近似。
- **遮雨与路面**　[育碧的《孤岛惊魂 6》技术分享](https://www.ubisoft.com/en-us/company/how-we-make-games/technology/articles/simulating-tropical-weather-in-far-cry-6)介绍了遮挡与湿润材质。[Three.js 的雨滴示例](https://threejs.org/examples/webgpu_compute_particles_rain.html)展示落点与水波联动。本项目在镜岚和布吕梅尔保留 24 米见方的精细遮挡区，外层扩展到 48 米见方，每格 3 米。维斯珀沿用街区屋顶、道路和车辆遮挡。大雨下的路面叠加较小的二次扰动，远处以反射粗糙度近似亚像素碎波。较小的檐口和水滴群边缘仍可能漏雨。

复拍新版视频时给下面的图形命令加上 `downpour movie` 两个用户参数，固定为 `--fixed-fps 30`，分别选 `street arch`、`0 arrival shed`、`street lamp kerb`。帧图保存到机位子目录，使用 30 帧每秒和 H.264 编码输出同名 MP4。旧版对照图单独保存在 `before`，复拍不会覆盖。

### 暴雨复拍记录

[连续视频，16 秒](qa/evidence/downpour/rain.mp4)依次经过维斯珀街口、路沿、镜岚长街和布吕梅尔广场。除常规的落水、冠状水花和水圈外，近处用同一套细小落点驱动碎波与回弹。只有较强的降雨会启用这一层，低画质省去这部分。不同画质下的大雨密度会有差异。

旧版强风片段曾测得镜岚雨线倾角 36° 至 40°，布吕梅尔 38° 至 41°。当前版本按不同风速分别验证，见文首表格。所有录像采集均为固定时间步，无法由此推断游戏帧率。

完成三张地图的 `downpour movie` 录制后，用 `godot --headless --path game --script res://tests/rain_motion.gd` 检查四组帧序列并复核两个固定街景的雨丝方向。该测试需要本地录制素材。

## 复验

在根目录使用 Godot 4.8。先导入资源，再依次运行各项。图形测试每次只开一个窗口，上一项退出后再运行下一项。

```text
godot --headless --path game --import
godot --headless --path game --audio-driver Dummy --script res://tests/planet_weather.gd
godot --headless --path game --script res://tests/air_weather.gd
godot --headless --path game --script res://tests/planet_optics.gd
godot --headless --path game --script res://tests/vesper_rain.gd
godot --headless --path game --script res://tests/vesper_rain_cover.gd
godot --headless --path game --script res://tests/rain_lights.gd
godot --path game --audio-driver Dummy --resolution 1600x900 --fixed-fps 60 --script res://tests/air_jing.gd -- review climate pick street ridge arch fig
godot --path game --audio-driver Dummy --resolution 1600x900 --fixed-fps 60 --script res://tests/air_brumere.gd -- review climate front pick 0 arrival shed
godot --path game --audio-driver Dummy --resolution 1600x900 --fixed-fps 60 --script res://tests/air_vesper.gd -- review climate pick street lamp
```
