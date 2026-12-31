# 维斯珀 · 从街面到子午线

[28 秒实机录像](qa/vesper/roads/meridian.mp4) · [16 个同机位对照与 13 个特写](维斯珀枢纽实拍.html) · [四张实机截帧](qa/vesper/meridian_play.jpg)

从玻璃市集进城，按 **7** 标记本区互通。先沿西侧人行道看钢拱，过街到主塔脚下，再按 **B** 沿车流方向俯瞰。上下滚动调高度，再按 **B** 回到原处。离开互通范围后，B 保留原来的城市全景视角。也可以在 **M** 的地图中选择天顶区，按 **7** 标记双螺旋。

## 为什么原来像玩具

先把[原版主桥](qa/vesper/roads/tiers/spine.jpg)、[原版双螺旋](qa/vesper/roads/tiers/double.jpg)和[原版转接区](qa/vesper/roads/tiers/branch.jpg)摆在一起看。三张画面里，桥边亮线的吸引力都超过了车灯，梁底和立柱几乎一样薄。环形道路、圆柱和等间距灯条又共用一个轮廓，看不出几十米的高度。俯瞰时，车道之间的空隙比车队本身更醒目。

| 参考 | 从画面或工程中取用的判断 | 在维斯珀中怎么验证 |
| --- | --- | --- |
| [重庆黄桷湾](https://app.ichongqing.info/mixmedia/a/202405/17/WS6646bc96e4b0db6b334843a9.html)与[大阪阿波座的路口取景](https://nyankoro-camera.com/awaza-junction-nightview/) | 桥面要有不同的延伸方向，路人能看见桥底遮挡、道路交叉和远处车流 | [市集路口](qa/vesper/roads/meridian/dusk.jpg)同时看近处的灯笼、钢拱、箱梁和后方匝道 |
| [FHWA 桥梁上部结构手册，第 69 页](https://www.fhwa.dot.gov/bridge/pubs/nhi15047.pdf#page=69)与[底特律第二大道网式系杆拱桥](https://www.hdrinc.com/portfolio/second-avenue-bridge-over-i-94) | 墩、梁、栏杆的比例决定跨径观感。索、锚固点和支座把各段结构连在一起 | [桥下](qa/vesper/roads/meridian/under.jpg)能沿着吊索找到拱肋和系梁，主桥和双螺旋保留不同梁深 |
| [香港昂船洲大桥](https://www.arup.com/en-us/projects/stonecutters-bridge/)与[香港高架铁路构件剖面](https://www.epd.gov.hk/eia/files/applications/tc/pp_694/vep_3570/progress/action_6838/figure/vep122figure9.pdf) | 主塔锚固区、结构材料过渡、检修走道都能给巨大构件提供尺寸参照 | [索塔](qa/vesper/roads/meridian/coils.jpg)能看到分层控制室和检修空间，[高线](qa/vesper/roads/meridian/eastbound.jpg)有双线轨道、接触支承和设备层 |
| [Simon Urban 的日本街高架概念设计](https://www.artstation.com/artwork/rJ5RNL)与[Mark Foreman 的巨构地标设计](https://oggyart.artstation.com/projects/rAdYwJ) | 高架也要形成街景层次，城区地标应当能够凭轮廓和编号辨认 | 对照[玻璃市集](qa/vesper/roads/meridian/survey.jpg)、[窑港](qa/vesper/roads/meridian/harbor.jpg)和[天顶区](qa/vesper/roads/meridian/zenith.jpg)的同位置俯瞰 |

这些项目用于研究外观和构图。游戏中的桥、列车和主塔均由本工程建模，沿用工程内已有纹理和字体。尺寸和交通参数服务于游戏画面与通行，不代表工程设计验算。

## 修改过程

1. **从路人抬头能看到的部分开始。** 钢拱加入双弦、吊索、横撑、铆接板和锚具。高速直行梁加深到 2.78 米，单螺旋采用 2.05 米梁，双螺旋保留 1.298 米梁。地面 6.4 米低桥之上仍有 22.6 米和 36.6 米两层快速路。参见[结构调整中间稿](qa/vesper/roads/spanTwo/spine.jpg)和[最终街面](qa/vesper/roads/overpass/spine.jpg)。
2. **拉开远近比例。** 两种索塔分别约 130 米和 133 米高，直连互通保留较开阔的视线。新增 58 米高的 MERIDIAN 双线高架铁路，在 49 条东西向走廊中布置 2,205 处斜穿互通和 2,205 处反向回弯。每列 10 节，车厢中心间距 14.4 米。列车按左右轨道各自的弧长行驶，跨街区保留同一个行程与时钟。[双肋钢拱](qa/vesper/roads/meridian/returning.jpg)
3. **把重点交还给行驶中的车辆。** 用分组灯具和局部暖色作业光取代连续轮廓灯，按车速加入轮后水雾，制动灯与车流状态同步。增加快速路车流后修正合流等待和分流提前超车。高架湿膜近处反射车和护栏，掠射角下压低远景天空的高亮倒影。[旧路面](qa/vesper/roads/tiers/guide.jpg) · [中间稿](qa/vesper/roads/spanTwo/guide.jpg) · [最终路面](qa/vesper/roads/overpass/guide.jpg)

图册使用相同的相机位置、朝向和视角，场景内车辆、行人、天气与灯光随时间变化。录像直接从运行中的游戏取景，包含跟随真实班次的镜头。录像为 1600 × 900、30 帧、无声，[846 帧完整解码](qa/vesper/reelVerified.log)。

## 验证

| 范围 | 检查结果 |
| --- | --- |
| [轨道连续性](qa/vesper/alignmentVerified.log) | 88,749 项检查通过，覆盖双线接缝、方向、弯道采样、六区主互通与桥墩位置。抽样最小墩脚至匝道边距约 3.47 米 |
| [快速路](qa/vesper/mergesVerified.log) | 三种互通各模拟 150 秒，121,736 个位置样本，完成 113 次汇入。双螺旋计算净距约 4.92 米。地面转接另模拟 180 秒 |
| [地面路口](qa/vesper/streetsVerified.log)与[低桥](qa/vesper/lower_span.log) | 180 秒内中心路口通过 87 辆车，约 181 万次车身配对检查无重叠。低桥 176,327 项检查通过 |
| [城市通行与俯瞰](qa/vesper/cityVerified.log)及[建筑入口](qa/vesper/accessVerified.log) | 1,760 个街区、473,797 个碰撞形状通过路线检查。六区入口及八个朝向通过，106,572 / 532,860 栋可进入 |
| [主塔模型](qa/vesper/pylon_compile.log) | 两种剪影各有三档细节，最高精度约 1.9 万三角形 |

本机 RTX 5070 Ti Laptop GPU，Godot 4.8，1920 × 1080 高画质，关闭垂直同步。每段预热 1.65 秒，采样 5 秒。对照为上轮相同测试路线的历史实测，期间工程内还有其它画面调整，差值不能全部归于交通改动。

| 位置 | [上轮平均 FPS](qa/vesper/expressBench2.log) | [本轮平均 FPS](qa/vesper/meridianPerf.log) | 本轮最低 1% FPS |
| --- | ---: | ---: | ---: |
| 桥下道路 | 109.1 | 97.6 | 89.6 |
| 互通广场 | 147.1 | 124.1 | 106.2 |
| 北线高架 | 143.5 | 140.2 | 101.2 |

## 仍然可见的局限

城市仍为连续地图，汽车依旧走路面和桥面。高线用于环境车流展示，暂时不能驾驶或乘坐。回弯和枢纽依赖可用地块，部分互通旁是直线段。远处楼窗仍能看出重复，雨面屏幕反射也会在画面边缘淡出。以上检查覆盖代表性路线，未对全城每一条车道逐帧验收。
