# 水花与回流 · 第十四轮

[左右同步视频](qa/liquids14/REDSHIFT-comparison.mp4)　·　[全幅实录](qa/liquids14/REDSHIFT-motion.mp4)　·　[八组逐帧对照](全地图水效对照.html?v=14)　·　[对比图](qa/liquids14/pairs.png)

先从 00:04 看靴子入水。旧版在脚底还高出平均水面 2.4 厘米时就抛出一大圈水。现在要等脚越过水面，随后还会探测脚下有没有水。实录中第一脚的水深只有 2.77 厘米，水主要贴着鞋边往湖里滑。水深及腰后，可以看到身体两侧的水头向后分开。[旧版事件](qa/liquids14/walk_old.log) · [新版测深](qa/liquids14/walk_final.log)

## 逐镜检查

| 时间 | 对比原帧 | 本轮改动与观察点 |
|---|---|---|
| 00:00 | 撞堤 [前](qa/liquids14/vesper/before/wall/63.jpg) · [后](qa/liquids14/vesper/after/wall/63.jpg) | 撞击沿堤推进。贴墙排水和向外翻出的水团分开，外缘落点会激起第二轮飞溅。墙面湿痕随后下移。 |
| 00:02 | 水冠 [前](qa/liquids14/brumere/before/splash/22.jpg) · [后](qa/liquids14/brumere/after/splash/22.jpg) | 侧拍定点冲量，半速。看水冠边缘和大水珠之间的连接如何收细、断开，随后看落点下方散开的气泡。 |
| 00:04 | 涉水 [前](qa/liquids14/brumere/before/walk/28.jpg) · [后](qa/liquids14/brumere/after/walk/28.jpg) | 实际角色跑跳。看落脚处的岸坡如何限制向岸上的水花，再看[加速后的分流](qa/liquids14/brumere/after/walk/72.jpg)。 |
| 00:06 | 绕桩 [前](qa/liquids14/brumere/before/pile/98.jpg) · [后](qa/liquids14/brumere/after/pile/98.jpg) | 桩前的水贴着铁箍爬升，向两侧溢出，回落后桩脚仍有浮沫。 |
| 00:08 | 浅岸 [前](qa/liquids14/brumere/before/shore/63.jpg) · [后](qa/liquids14/brumere/after/shore/63.jpg) | 第 30 帧附近看浪头上滩，第 60 至 90 帧看退水时碎沫怎样沿湿石滩回流。 |
| 00:10 | 撞石 [前](qa/liquids14/jing/before/rock/46.jpg) · [后](qa/liquids14/jing/after/rock/46.jpg) | 把来流速度投影到弧形石面。迎水处拱起，侧向分离的细流沿岩石切向滑开。 |
| 00:12 | 船尾 [前](qa/liquids14/jing/before/wake/73.jpg) · [后](qa/liquids14/jing/after/wake/73.jpg) | 航速 12 米/秒。近船网格从 25 厘米细化到 12.5 厘米。观察两列尾浪交汇时的细泡、透明空隙和水下混浊区。 |
| 00:14 | 卷浪 [前](qa/liquids14/vesper/before/crest/73.jpg) · [后](qa/liquids14/vesper/after/crest/73.jpg) | 波峰相交时浪唇随坡向弯折。飞沫脱离后，白沫继续随水移动，前后两排波浪在不同时间破碎。 |

## 对照了哪些游戏

- 《最后生还者 第二部》的开发者介绍了水流撞上几何体后怎样把位置交给飞溅系统，海滩特效作者则说明了浪头、退水和湿沙的衔接。本轮让水束起点跟随实际卷边，回落位置控制后续波纹和气泡。[Naughty Dog 的 SIGGRAPH 论文，第 2 页](https://history.siggraph.org/wp-content/uploads/2022/08/2020-Talks-Kovalovs_GPU-Driven-Effects-of-The-Last-of-Us-Part-Two.pdf#page=2) · [海滩特效分解](https://quinnkay.artstation.com/projects/ELLvPK) · [水体作品集](https://taylor-duval.artstation.com/projects/bKaAZo)
- 《盗贼之海》把浪尖和相交物体作为泡沫来源，让已有泡沫逐渐扩散。本作在[桩脚和滩面](game/worlds/brumere/surf.gdshader)回算之前的波况，外海用几个历史时刻重建白沫，避免摄像机转动时重置。[Rare 的水面与浅水技术](https://history.siggraph.org/wp-content/uploads/2022/09/2018-Talks-Ang_The-Technical-Art-of-Sea-of-Thieves.pdf) · [官方视觉特效访谈](https://www.youtube.com/watch?v=bJTYLZcqUqo)
- 《战舰世界》把旋转的表层泡沫与水下泡沫分层。本轮在[镜岚尾浪](game/worlds/jing/river_displacement.gdshaderinc)分开处理翻卷前缘和较深的含气水体。船位按历史时间戳插值，最新一段接回实时船位，消除把 60 Hz 下 11 个物理步误当作固定 0.175 秒带来的跳步。[GDC 2018 第 85 页](https://media.gdcvault.com/gdc2018/presentations/Kryachko_Yury_SeaUpToHorizon.pdf#page=85)
- 《神秘海域 4》河道制作访谈说明了如何沿地形分别控制流向、流强和波高。《暗黑破坏神 IV》的河流分解展示了石间滞留泡沫、湍流和下游运动的差别。镜岚沿用自己的流场，把这些区域分开检查。[SideFX 开发者访谈](https://www.sidefx.com/community/fx-adventures-in-uncharted-4-a-thiefs-end/) · [GDC 2024 河流分解，第 23 至 25 页](https://media.gdcvault.com/gdc2024/Slides/GDC%2Bslide%2Bpresentations/Aikman_Aaron_H2O_in_H3LL.pdf#page=23)
- 《孤岛惊魂 5》的开发者讨论了坡面急流对平面反射的限制。在布鲁梅尔，倾斜波面上的倒影按反射覆盖范围过滤，折射下的石子保留独立采样。[SIGGRAPH 2018 第 15 页](https://advances.realtimerendering.com/s2018/The%20Challenges%20of%20Rendering%20an%20Open%20World%20in%20Far%20Cry%205%20%28With%20Notes%29.pdf#page=15)
- 海面和多层泡沫还参考了[育碧《碧海黑帆》海洋制作视频介绍](https://www.youtube.com/watch?v=JiZ4hFgE5tE)和 [Eidos 关于《刺客信条 IV 黑旗》泡沫密度的说明，第 64 页](https://media.gdcvault.com/gdc2017/Presentations/Longchamps_Nicolas_ShoreToHorizon_NOTES.pdf#page=64)。本轮用开发者公开资料、讲义和视频页面说明核对技术思路。逐帧对比使用本作实录，未移植第三方游戏资产。

## 性能与验证

Godot 4.8，Forward+，Vulkan，RTX 5070 Ti Laptop，1600 × 900。表内是关闭存图时的整帧 GPU 中位数 / 第 90 百分位，单位为毫秒。采集帧率和实际渲染帧率是两个指标。

| 镜头 | 改前 | 本轮 |
|---|---|---|
| 撞堤 | [5.70 / 5.84](qa/liquids14/vesper/base.log) | [5.63 / 5.73](qa/liquids14/vesper_bench.log) |
| 水冠 | [11.08 / 11.42](qa/liquids14/splash_old.log) | [14.45 / 15.16](qa/liquids14/splash_production.log) |
| 涉水 | [12.75 / 13.51](qa/liquids14/walk_old.log) | [15.60 / 16.36](qa/liquids14/walk_production.log) |
| 绕桩 | [11.89 / 15.67](qa/liquids14/brumere/baseline.log) | [14.41 / 16.81](qa/liquids14/brumere_bench.log) |
| 浅岸 | [11.64 / 15.78](qa/liquids14/brumere/baseline.log) | [17.41 / 20.10](qa/liquids14/brumere_bench.log) |
| 撞石 | [9.51 / 10.37](qa/liquids14/jing/base_perf.log) | [9.75 / 10.71](qa/liquids14/jing_bench.log) |
| 船尾 | [7.65 / 8.06](qa/liquids14/jing/base_perf.log) | [8.43 / 10.46](qa/liquids14/jing_bench.log) |
| 卷浪 | [4.98 / 5.03](qa/liquids14/vesper/base.log) | [4.78 / 4.81](qa/liquids14/vesper_bench.log) |

- 浅岸仍超过每帧 16.67 毫秒的预算。用固定范围过滤近水面阴影后，涉水从[试验版 28.11 毫秒](qa/liquids14/walk_profile.log)回落到 15.60 毫秒。改前后采集期间，场景植被、城市场景和全局光照也有并行变动，机器负载有波动，差值不能全部归到水效。镜岚改前重新实录，其他六组改前沿用第十三轮改后画面。
- [1,920 张原始帧检查](qa/liquids14/frames.log)覆盖八组前后各 120 帧。每段组内帧互异。水冠用每秒 120 帧的渲染时间步，物理仍为 60 Hz，影片以每秒 60 帧播放。其余镜头按 60 Hz 捕获。两条影片和八条分屏素材均已解码检查。
- [入水事件](qa/liquids14/water_entry_response.log)、[水束截面与真实碰撞箱](qa/liquids14/entry_shells.log)、[GPU 波场](qa/liquids14/packets.log)、[岸浪](qa/liquids14/brumere_surf.log)、[浪头封口](qa/liquids14/brumere_rollers.log)、[溪流](qa/liquids14/spring_flow.log)、[镜岚水束](qa/liquids14/jing_volume.log)、[海港波浪](qa/liquids14/vesper_volume.log)、[港区](qa/liquids14/vesper_harbor.log)、[海面切换](qa/liquids14/vesper_dive.log)和[雨水](qa/liquids14/vesper_rain.log)合计 172 条通过记录。另外检查了[七处撞石源](qa/liquids14/jing_strike.log)与[湖面潜入、浮出和原点重定位](qa/liquids14/brumere_dive.log)。

## 剩余限制

[入水判断](game/scripts/water_entry.gd)用平均水面和落脚点附近的静态坡面近似岸线，遇到悬挑岩石或很窄的台阶仍可能误判。每次入水只有三颗代表性重滴能向求解器回写冲量，落在干地上的回写会被跳过。[水束](game/shaders/water_entry.gdshader)用变化的截面连接卷边和水珠。极近处仍会看到偏圆的泡团和尖锐的浪缘，屏幕外的景物也无法完整参与折射。当前采用局部波场与几何近似，没有求解全场三维水气混合。

## 复录

在工程根目录使用本机 Godot 4.8，通用参数为 `--path game --resolution 1600x900 --disable-vsync --audio-driver Dummy`。下列脚本继承第十三轮机位，输出到 `qa/liquids14`。重新录制会覆盖本轮对应的改后帧。

```text
--fixed-fps 60  --script res://tests/vesper_breaker_motion.gd -- review after
--fixed-fps 120 --script res://tests/entry_motion.gd -- after splash
--fixed-fps 60  --script res://tests/entry_motion.gd -- after walk
--fixed-fps 60  --script res://tests/brumere_motion.gd -- after
--fixed-fps 60  --script res://tests/jing_motion.gd -- after rock wake
```

使用 [pack_splash.ps1](tools/pack_splash.ps1) 的 `-Motion` 参数重建全幅片和八组同步素材，再用 [compare_water.ps1](tools/compare_water.ps1) 导出左右对照。两个脚本都支持 `-Encoder` 指定 FFmpeg 路径。
