# 镜岚 · 云海与灵兽

[打开实机对照](镜岚云海与灵兽实机对照.html)　·　[播放 42 秒引擎跟拍](qa/evidence/jing_celestial/Immortals.mp4)　·　[查看六张原创参考图](qa/evidence/jing_celestial/reference)

## 先看这几个镜头

| 短片位置 | 画面 | 验收时看哪里 |
| --- | --- | --- |
| 0 至 4 秒 | [太虚宫](qa/evidence/jing_celestial/after/islands.png) | 云遮住一部分岛根，塔、后殿、桥和山脊仍可读。前后云层随视点发生相对位移。 |
| 4 至 13 秒 | [丹顶鹤](qa/evidence/jing_celestial/after/crane_below.png) | 队形拐弯时内外侧速度不同。飞羽分开，白色翼尖下压后逐段回收。 |
| 13 至 22 秒 | [暮色](qa/evidence/jing_celestial/after/halo.png) 与 [凤鸟](qa/evidence/jing_celestial/after/phoenix.png) | 观察侧光下的冠羽、暗褐飞羽和不同长度的尾羽。 |
| 22 至 27 秒 | [云鳐](qa/evidence/jing_celestial/after/gill.png) | 胸鳍的弯曲从根部传到末端。腹斑随身体运动，尾鞭的摆幅向末端递增。 |
| 27 至 34 秒 | [问剑崖](qa/evidence/jing_celestial/after/stars.png) | 崖间雾带下沉，两股剑气从剑后向上卷。玉璧与龙首入夜后有冷色返光。 |
| 34 至 42 秒 | [千愿古树](qa/evidence/jing_celestial/after/wishes.png) 与 [太虚夜空](qa/evidence/jing_celestial/after/river.png) | 观察花枝、落瓣、萤火、低雾的速度差。视线越过塔刹时能看见青色光带。 |

页面中 6 张生成图用于选取构图和质感。35 组改前改后含 29 个环境机位、6 个动物机位，另有 8 个补拍机位。高画质与普通画质各 43 张。环境按相同机位、时段拍摄，云、风和飞禽的相位会变化。动物特写是在绛京上空固定位置、姿态和相机的模型检查，短片按游戏航线跟随飞行，使用专门的摄影机和固定时间步长。无后期贴图合成，无声。

## 美术依据

- 太虚宫的层次参考[黄山云海摄影](https://www.news.cn/travel/20240214/91e485310b87446da38ac611aca49188/c.html)、[《新神榜：杨戬》主创对仙岛和云瀑的介绍](https://news.jstv.com/a/20220825/1661396084791.shtml)与[《凡人修仙传》黄枫谷场景概念](https://www.bilibili.com/video/BV1gm4y1F7qe/)。借鉴云层在低处聚集、给峰顶留出空间的处理。
- 对照[《剑网3》蓬莱群岛鸟瞰](https://games.sina.cn/wm/2019-01-04/detail-ihqfskcn4020721.d.html)和[《逆水寒》与三清山](https://i.ifeng.com/c/8fTmo8vVdE1)，从桥上、山门、河面和高处复核遮挡关系。问剑崖的双股紫气借用了[福建地名故事里的双剑传说](https://mzt.fj.gov.cn/ztzl/xczmxd/dmwh/202408/t20240826_6506561.htm)。
- [史密森尼国家动物园的丹顶鹤羽色资料](https://nationalzoo.si.edu/animals/red-crowned-crane)用于校正初级飞羽与次级飞羽的黑白分布。[上野动物园的红腹锦鸡资料](https://www.tokyo-zoo.net/en/ueno/encyclopedia/golden-pheasant/index.html)用于凤鸟的色彩参照。云鳐的腹斑、头鳍和胸鳍运动参考[佛罗里达博物馆的蝠鲼档案](https://www.floridamuseum.ufl.edu/discover-fish/species-profiles/manta-ray/)与[鳐类运动研究](https://pmc.ncbi.nlm.nih.gov/articles/PMC2739381/)。
- 游戏中的几何和着色由项目生成，云鳐复用项目现有表面法线与粗糙度。外部图像、剧照和生成参考图都未放进游戏作为背景或动物贴片。

## 实现范围

两档均启用太虚宫两层局部云，逐像素用场景深度截断。普通档最多采样 14 步，高画质最多 24 步，高画质另在远山加入 10 步的低密度云层。高处的流云与星河使用天空方向和天气时钟，和使用同一套天空函数的水面保持方向一致。保留原有四个时段，未改变全局曝光。局部体积光和云内遮光是近似计算。

问剑崖新增五个局部体积，千愿古树新增两处。高画质在已有树枝上接出 144 丛花枝，另有 468 片动态花瓣和 144 只萤火虫。雾与花雨随地点一起加载、移除及重定位。没有改动地图连接方式、任务、人物或骑乘系统。

| 单只网格顶点数 | 普通 | 高画质 |
| --- | ---: | ---: |
| 丹顶鹤 | 7,335 | 21,253 |
| 凤鸟 | 8,672 | 26,602 |
| 云鳐 | 5,986 | 15,224 |

保留三个飞行批次，普通 17 个位置，高画质 31 个位置。鹤、凤分别有不同的振翅速度、收翼幅度和滑翔间隔。云鳐沿翼展分四段积分。各自投射动态阴影。动作使用程序动画，远距离依然存在像素采样限制。近距离查看云鳐时头鳍与躯干的连接仍有一道浅折痕。

## 复核

[航线结果](qa/jingcel_jing_flight.log)覆盖两档画质，按 0.05 秒间隔检查 105 秒盘旋和五条跨岛路线的危险区段。盘旋轨迹与六岛及建筑保守包围体的最小余量为 6.64 米，跨岛路线最小余量为 18.08 米。按剑柄最高顶点及飞鳐完整包围球校验，中心越过问剑崖时余量为 16.92 米。测试覆盖指定路径和地标，未逐片检查整个地图的树枝与羽尖。

[改前](qa/jingcel_before.log)、[改后](qa/jingcel_after.log)和[普通档](qa/jingcel_base.log)均在 RTX 5070 Ti Laptop、Godot 4.8 Forward+、1600 × 900 下录制。取 29 个共同环境机位，每机位预热后采集 31 帧的 GPU 时间中位数，再对机位取中位数。动物摆位耗时不计。下表取完整批次，后续对剑柄越障与云鳐唇缘的局部修正另做复拍。时间包含整个视口渲染，测试没有锁显卡频率，无法据此单独归因，亦不代表完整游玩帧率。

| 机位 | 改前高画质 | 改后高画质 | 改后普通 |
| --- | ---: | ---: | ---: |
| 29 景中位数 | 11.55 ms | 12.57 ms | 5.75 ms |
| 太虚宫全景 | 11.70 ms | 11.80 ms | 5.86 ms |
| 塔桥夕照 | 11.85 ms | 13.13 ms | 5.79 ms |
| 问剑崖日景 | 8.94 ms | 9.28 ms | 4.17 ms |
| 千愿古树黄昏 | 25.92 ms | 27.13 ms | 8.28 ms |

古树黄昏开销仍高于 60 帧的 16.67 ms 预算。后续可优先分离测试花冠阴影、灯光重叠和穿过枝叶的雾层开销。

复拍脚本在项目根目录执行。已有改前截图保存在 `qa/evidence/jing_celestial/before`，直接运行以下命令只会更新改后画面和视频源。

```powershell
godot --headless --path game -s res://tests/jing_flight.gd
godot --path game --disable-vsync --resolution 1600x900 --fixed-fps 30 -s res://tests/jing_celestial.gd -- photo quality=high after
godot --path game --disable-vsync --resolution 1600x900 --fixed-fps 30 -s res://tests/jing_celestial.gd -- base after
godot --path game --disable-vsync --resolution 1600x900 --fixed-fps 30 -s res://tests/jing_celestial_film.gd -- photo quality=high
```

飞羽和云噪声资源的构建入口为 `game/tests/bake_auspice.gd` 与 `game/tests/bake_jing_clouds.gd`。已生成的资源随工程存放。
