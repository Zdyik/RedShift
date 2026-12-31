# 水花与碰撞 · 第十三轮

[八组同机位对照](全地图水效对照.html?v=13)　·　[16 秒改后实录](qa/liquids13/REDSHIFT-volume.mp4)　·　[三组静帧](qa/liquids13/pairs.png)　·　[技术记录](WATER.md)

## 薄片感从哪里来

旧版的入水水花、撞堤水幕和撞石水束都存在只有一层的部位。斜看时两侧轮廓会合成一条线，水幕靠透明度变淡，最厚的迎水面也能看穿。另一个问题是冲击退去后水珠和水面泡沫之间缺少过渡。回看时建议先用正常速度看冲击节奏，再拖动竖线检查同一帧的背光面、卷边及回落位置。

| 片段 | 改前与改后原图 | 回看要点 | 改后整帧 GPU 中位 / P90，毫秒 |
|---|---|---|---|
| 00:00 撞堤 | [前](qa/liquids13/vesper/before/wall/61.jpg) · [后](qa/liquids13/vesper/after/wall/61.jpg) | 堤脚聚起水头，翻卷时有暗部，近处水体遮住远侧飞沫。看第 52、61、70 帧。 | [5.79 / 5.91](qa/liquids13/vesper/cost.log) |
| 00:02 水冠 | [前](qa/liquids13/brumere/before/splash/27.jpg) · [后](qa/liquids13/brumere/after/splash/27.jpg) | 湖面上定点施加一次入水冲量，侧面观察。看 [14](qa/liquids13/brumere/after/splash/14.jpg)、[34](qa/liquids13/brumere/after/splash/34.jpg)、[54](qa/liquids13/brumere/after/splash/54.jpg) 帧，从内外壁到分离的水团和残沫。 | [11.68 / 13.03](qa/liquids13/splash_repeat.log) |
| 00:04 涉水 | [前](qa/liquids13/brumere/before/walk/28.jpg) · [后](qa/liquids13/brumere/after/walk/28.jpg) | 使用真实角色输入。先看落脚，再看[加速时的迎水面](qa/liquids13/brumere/after/walk/78.jpg)。压力脊贴着身体分向两侧，脚步留下的水团会继续回落。 | [13.06 / 13.77](qa/liquids13/walk_repeat.log) |
| 00:06 桩脚 | [前](qa/liquids13/brumere/before/pile/75.jpg) · [后](qa/liquids13/brumere/after/pile/75.jpg) | 铁箍前的水头被挤高，沿两边分叉。高档有 8 个闭合水头和 17 个细分支，低档保留水头。 | [10.41 / 12.71](qa/liquids13/brumere/pile_cost.log) |
| 00:08 浅岸 | [前](qa/liquids13/brumere/before/shore/32.jpg) · [后](qa/liquids13/brumere/after/shore/32.jpg) | 贴近水面检查岸坡和泡团的交界。落水时水团随浪坡压扁，碎沫保留间隙。 | [10.67 / 14.42](qa/liquids13/brumere/pile_cost.log) |
| 00:10 撞石 | [前](qa/liquids13/jing/before/rock/23.jpg) · [后](qa/liquids13/jing/after/rock/23.jpg) | 受压的流束采用封口截面，沿程缩颈并脱出小滴。变化集中在石角和右侧水道。 | [10.09 / 12.32](qa/liquids13/jing/volume_cost.log) |
| 00:12 船舷 | [前](qa/liquids13/jing/before/wake/94.jpg) · [后](qa/liquids13/jing/after/wake/94.jpg) | 看船壳旁的水束和尾沫。第一版飞滴像青色硬块，回看后缩小并让边缘透光。同期有船桨改动，前后桨的位置不同。 | [8.28 / 9.91](qa/liquids13/jing/volume_cost.log) |
| 00:14 卷浪 | [前](qa/liquids13/vesper/before/crest/55.jpg) · [后](qa/liquids13/vesper/after/crest/55.jpg) | 浪唇由连续的环形截面组成，观察下方背光面与上沿离开浪面的飞沫。 | [4.43 / 4.46](qa/liquids13/vesper/cost.log) |

Godot 4.8，Forward+，Vulkan，RTX 5070 Ti Laptop，1600 × 900。每组前后各 120 帧。第二组按 120 Hz 固定步长采集并放慢两倍，其余按 60 Hz 采集。所有片段以 60 帧播放。表中为关闭存图时的整帧 GPU 计时，包含环境、角色和阴影。并行负载会影响数据，首次[涉水](qa/liquids13/walk_bench.log)和[水冠](qa/liquids13/splash_bench.log)的 P90 分别为 18.48 和 17.01 毫秒，不能据此承诺全程 60 帧。

## 验证与局限

- [闭合面与碰撞](qa/liquids13/entry_shells.log)检查高低两档内外壁和卷边是否共边，另放置真实静态碰撞箱验证正碰、擦过、旋转坐标和探测距离。入水事件发射时，八条水平射线只记录最近的陡直静态面，影响范围有限。窄小物体、运动物体和同一水团连续碰撞多面墙仍可能漏判。角色水线按身体半径近似。
- [入水事件](qa/liquids13/water_entry_response.log)与[波场](qa/liquids13/packets.log)检查回落冲量、相长相消、平流和重定位。三颗代表性重滴反馈到波场。细沫和雾滴采用有数量上限的视觉近似。
- [岸边封口](qa/liquids13/brumere_rollers.log)、[岸浪](qa/liquids13/brumere_surf.log)、[溪流](qa/liquids13/spring_flow.log)、[镜岚水束](qa/liquids13/jing_volume.log)、[海港网格](qa/liquids13/vesper_volume.log)、[海港](qa/liquids13/vesper_harbor.log)、[入海](qa/liquids13/vesper_dive.log)与[雨水](qa/liquids13/vesper_rain.log)连同上述测试共 163 条 PASS。另验证了[七个撞石源](qa/liquids13/jing_strike.log)与[湖面潜入和浮出](qa/liquids13/brumere_dive.log)。
- 部分浪尖近看仍偏尖，船边可见少量轮廓偏圆的泡团。厚度来自动画截面、表面采样和局部受力估算，没有逐体素求解三维水和空气的混合。水冠透射受屏幕内可见景物限制。

## 参照与取舍

[圆盘撞水实验](https://ivopeters.org/wp-content/uploads/2014/11/2013-splash-wave-and-crown-breakup-after-disc-impact-on-a-liquid-surface.pdf#page=3)给出了水片向外传播、边缘破碎的高速记录。本轮据此分开水壁、卷边和离开的水团。产生泡沫和飞沫的区域参考 [FLIP Fluids 的白水发射设置](https://github.com/rlguy/Blender-FLIP-Fluids/wiki/Domain-Whitewater-Settings)。泡团从水面浮起、排水和回落的分层处理参考 [Wētā 的气泡与湿泡沫研究](https://alexey.stomakhin.com/research/siggraph2022_whitewater.pdf)。运行时复用工程里的泡孔和噪声资源，未引入离线求解器或外部游戏资产。
