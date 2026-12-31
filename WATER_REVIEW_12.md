# 水的质感 · 逐镜检查

[同机位逐帧对照](全地图水效对照.html?v=12)　·　[22 秒改后实录](qa/liquids12/REDSHIFT-materials.mp4)　·　[实现和往期记录](WATER.md)

本轮先留存改前画面，再按镜头列问题、改材质并回录。下表链接直接打开改前帧，改后帧及 GPU 计时见下方。工程期间合入了并行改动，堤灯亮度等环境细节也有变化。前后镜头可比较观感，无法把所有差异单独归因于水材质。

| 游戏内原始帧 | 差距 | 修改目标与验收 |
|---|---|---|
| [湖心](qa/liquids12/brumere/before/lake/86.jpg) | 近处暗绿，远处灰，十几米外细波几乎消失。 | 增加斜看时的碎反光与横向风纹。平移相机检查天际线下的水面仍有起伏，避免整面提亮。 |
| [浅滩](qa/liquids12/brumere/before/shallows/24.jpg) | 扰动变成截断的黑弧，水底石头一起变形。 | 限制反射法线翻到背面，分离透射和镜面足迹，观察第二圈波经过时石子能否继续辨认。 |
| [栈桥](qa/liquids12/brumere/before/pier/62.jpg) | 立柱下方大块发黑，柱边与开阔水面层次弱。 | 分开甲板遮蔽、水平天光和入水处明暗，保留桩体正确遮挡。 |
| [水底](qa/liquids12/brumere/before/dive/59.jpg) | 近处石面像铺了一层灰蓝漆，受光面与石缝不容易分辨。 | 增强浅层受光差异与随水移动的聚光，保留石头位置和水下雾的距离感。 |
| [湖面水滴](qa/liquids12/brumere/before/return/54.jpg) | 冠缘、射流与顶端小球像磨砂模具，折射物和明暗带不连续。 | 让曲面带入背后的颜色、明暗倒转与局部高光，检查缩颈和落水前后的过渡。 |
| [江面](qa/liquids12/jing/before/channel/60.jpg) | 桥影边缘有硬块，转弯的泡沫拉成白线。 | 区分反射命中与失配，降低白沫平铺感，保留桥涡走向。 |
| [溪水](qa/liquids12/jing/before/brook/60.jpg) | 前景泡膜被纵向拉长，石边灰白。 | 校正斜坡上的纹理尺度，分开薄膜与水下浮泡，恢复浅水石色。 |
| [海港](qa/liquids12/vesper/before/harbor/60.jpg) | 暖灯落水后呈零散棕斑，中景有分界。 | 调整灯光反射范围和远近过渡，移动观察反光是否仍贴着浪面。 |
| [近浪](qa/liquids12/vesper/before/swell/60.jpg) | 浪坡偏亮青，泡沫厚度过于均一。 | 区别迎光薄浪与谷底，给泡沫留下暗沟和薄边。 |
| [街面](qa/liquids12/vesper/before/road/60.jpg) | 斜看雨线亮度相近，积水波纹像一圈光晕。 | 分开波峰和波谷，保留窗光和水洼的整体明度。 |
| [雨滴](qa/liquids12/vesper/before/bead/50.jpg) | 水冠缺少透光感，断滴在水面没有对应倒影。 | 改善环境折射和波面上的反射，慢看光带是否随液面弯曲。 |

## 参照和取舍

- **实拍目视对照**　[15min 湖岸原图](https://s1.15min.lt/images/photos/2017/07/19/big/aukstaitijos-ezerai-miskai-ir-pievos-596f772ce9372.jpg)里，近处石子有灰白、黄褐和深棕，缝隙很暗。沿水面向远处看，天光和树林倒影逐渐盖过湖底。游戏第 24 帧过早泛青，右岸有一道浅灰亮边。改后缩短浅水中的红光损失范围，收窄岸边反光，保留原来的阴天。比较[同一帧](qa/liquids12/brumere/after/shallows/24.jpg)和[第二道波经过时](qa/liquids12/brumere/after/shallows/67.jpg)。[原图所在图集](https://www.15min.lt/galerija/aukstaitijos-ezerai-miskai-ir-pievos-126560)可查看拍摄环境。
- **游戏技术对照**　Guerrilla 的[《地平线 西之绝境》水体讲义](https://advances.realtimerendering.com/s2022/SIGGRAPH2022-Advances-Water-Malan.pdf#page=12)描述了沿波峰展开的不同阶段和[卷浪后出现的泡沫](https://advances.realtimerendering.com/s2022/SIGGRAPH2022-Advances-Water-Malan.pdf#page=21)。[近浪第 53 帧](qa/liquids12/vesper/before/swell/53.jpg)的白沫在圆拱上连成一片，堤边已有独立飞沫。改后以局部波峰受压历史控制前卷和破碎，比较[第 53 帧](qa/liquids12/vesper/after/swell/53.jpg)与[第 83 帧](qa/liquids12/vesper/after/swell/83.jpg)的浪坡和浪后。这里按技术讲义及画面说明对照，外部游戏截图未加载成功，没有直接目视校验。
- **其他参考线索**　[太浩湖岸](https://www.colourbox.com/image/beautiful-shoreline-of-lake-tahoe-image-11035790)、[雨夜街道摄影](https://dmoranphoto.com/journals/urban-exploration.html)、[《地平线 西之绝境》公开演示](https://www.t3.com/news/horizon-forbidden-wests-water-is-the-most-next-gen-thing-ive-seen-on-ps5-yet)用于采景和查阅图注，未使用外部游戏资产。
- 大波决定轮廓，细波影响反射的宽度和方向。折射采样要排除前景遮挡。方法参考 [GPU Gems 水面建模](https://developer.nvidia.com/gpugems/gpugems/part-i-natural-effects/chapter-1-effective-water-simulation-physical-models)和[折射处理](https://developer.nvidia.com/gpugems/gpugems2/part-ii-shading-lighting-and-shadows/chapter-19-generic-refraction-simulation)。

## 回录结果

每个片段 120 帧。GPU 耗时按第 50 和第 90 百分位记录，单位为毫秒。计时关闭图片保存，测量整幅画面，包含地形、树影、天空与后处理。运行环境为 Godot 4.8、Forward+、Vulkan、RTX 5070 Ti Laptop、1600 × 900。计时有并发负载波动，尤其是石桥。固定步长方便复现波形，录像播放帧率不代表实玩帧率。

| 时间与改后原帧 | 回看结果与局限 | GPU 中位 / P90 |
|---|---|---|
| [00:00 湖心](qa/liquids12/brumere/after/lake/84.jpg) | 近处风纹切开反光，远处横向亮带更连续。低角度仍能辨认重复的波向。 | [10.01 / 12.58](qa/liquids12/lake_clear_cost.log) |
| [00:02 湖面重滴](qa/liquids12/brumere/after/return/56.jpg) | 放慢四倍。水珠内能看到明暗变化，缩颈处更透。屏幕外的折射仍需近似。 | [15.90 / 18.54](qa/liquids12/jet_zoom_cost.log) |
| [00:04 浅滩](qa/liquids12/brumere/after/shallows/24.jpg) | 近岸石色和卵石缝隙更明显，波谷黑弧变浅。交叉波的局部高光还有过亮处。 | [14.77 / 17.73](qa/liquids12/lake_clear_cost.log) |
| [00:06 栈桥](qa/liquids12/brumere/after/pier/60.jpg) | 桩边不再大幅改变水色。第一版回录中出现的绿色直带已消退，这个镜头前后整体差异较小。 | [11.72 / 15.03](qa/liquids12/lake_clear_cost.log) |
| [00:08 水下](qa/liquids12/brumere/after/dive/60.jpg) | 加强受光面和凹处的差别，远端保留水雾。中景仍能看出重复的卵石分布。 | [9.16 / 11.25](qa/liquids12/lake_clear_cost.log) |
| [00:10 石桥](qa/liquids12/jing/after/channel/60.jpg) | 桥拱倒影边缘过渡更细。初测 [25.55 / 27.33](qa/liquids12/main_jing_cost.log)，同版复测波动大。 | [7.89 / 9.54](qa/liquids12/repeat_jing_cost.log) |
| [00:12 山溪](qa/liquids12/jing/after/brook/60.jpg) | 纵向白条变短，泡群之间露出水底。前景仍可看出部分拉伸。 | [13.65 / 14.35](qa/liquids12/repeat_jing_cost.log) |
| [00:14 夜港](qa/liquids12/vesper/after/harbor/96.jpg) | 堤灯映在各段浪坡上，天际水色转向夜空。远处结构依赖环境近似。 | [4.91 / 7.63](qa/liquids12/sea_roll_cost.log) |
| [00:16 近浪](qa/liquids12/vesper/after/swell/53.jpg) | 背光面变暗，局部前卷和余沫错开。大浪腹依然偏圆，近看有重复泡斑。 | [5.97 / 6.70](qa/liquids12/sea_roll_cost.log) |
| [00:18 雨街](qa/liquids12/vesper/after/road/45.jpg) | 保留原有水洼形状和灯影，细小雨纹在车道线附近较易观察。 | [6.69 / 6.81](qa/liquids12/main_road_cost.log) |
| [00:20 雨滴](qa/liquids12/vesper/after/bead/50.jpg) | 放慢十倍。水柱下方有反射，波峰分开。极近处透明水珠的轮廓仍偏硬。 | [6.16 / 6.21](qa/liquids12/main_bead_cost.log) |

[重滴特写的分项测试](qa/liquids12/cost_profile.log)显示，固定镜头下，关掉树林投影会把中位 GPU 耗时从 20.19 降到 6.89 毫秒。这个开关只做定位。实装保留投影，在[小于 45° 的镜头](game/worlds/brumere/weather.gd)内扩大近处阴影级联的覆盖范围，代价是近景阴影的空间精度有所降低。相同特写由[调整前 23.16 / 25.22](qa/liquids12/main_jet_cost.log)变为[调整后 15.90 / 18.54](qa/liquids12/jet_zoom_cost.log)。浅滩和微距的 P90 都超过 16.67 毫秒。

[有符号波包与干涉](qa/liquids12/packets.log)、[入水与飞溅](qa/liquids12/water_entry_response.log)、[雨水输运](qa/liquids12/vesper_rain.log)、[海港破浪](qa/liquids12/vesper_harbor.log)、[近岸](qa/liquids12/brumere_surf.log)和[山溪](qa/liquids12/spring_flow.log)共 106 项通过。水下切换另测了[高档](qa/liquids12/brumere_dive.log)和[低档](qa/liquids12/brumere_dive_low.log)。视觉检查仍以逐帧画面为准。
