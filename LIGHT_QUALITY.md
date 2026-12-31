# REDSHIFT 灯光精修记录

[打开 65 组游戏实拍对照](全游戏灯光精修对照.html) · [上一轮](全游戏灯光对照.html) · [初版灯光说明](EMITTERS.md)

首看建议选[海关门楣](全游戏灯光精修对照.html#0-aperture)、[车门开启](全游戏灯光精修对照.html#1-boarding)、[维斯珀街灯](全游戏灯光精修对照.html#2-collar)、[布雾星气灯](全游戏灯光精修对照.html#3-mantle)、[镜岚纸灯](全游戏灯光精修对照.html#4-paper)、[光束命中](全游戏灯光精修对照.html#6-impact)。拖动分界线，按 Z 放大，空格切换两版。对照页需要保留本地 qa 目录。

## 对着实拍找原因

第一轮已降低部分大面积纯色，但门楣下的光条仍在两个面上同时发亮，亮得像两根并排的管。金属接缝几乎不接光。车门打开时，脚下的黄线也没有随车内光线变化。布雾星气灯的补光在玻璃上产生高亮斑，像凭空多了一根灯芯。改善这些地方要分别控制发光体、灯罩、周边材料和相机成像。

- 《Killzone Shadow Fall》制作团队把有面积的光源纳入实时照明。Epic 对长光源反射的示例和代表点方法说明了灯管长度、表面粗糙度与观察角度如何影响高光形状。[Guerrilla 技术分享](https://www.guerrilla-games.com/read/lighting-killzone-shadow-fall) · [Epic SIGGRAPH 技术笔记，第 15–18 页](https://cdn2.unrealengine.com/Resources/files/2013SiggraphPresentationsNotes-26915738.pdf#page=15) · [光源长度与反射实验](https://dev.epicgames.com/documentation/unreal-engine/5.3---lightsource-length?application_version=4.27)
- 灯罩局部明暗与平均亮度是两个不同指标。擦过材料表面的光会强化纹理和阴影，尤其要检查金属上的眩光。这里借鉴这些观察来选检查机位，未将游戏像素换算成真实眩光评级。[CIE 非均匀发光面研究](https://www.cie.co.at/publications/discomfort-caused-glare-luminaires-non-uniform-source-luminance) · [ERCO 材料与入射角示例](https://www.erco.com/en_us/knowledge/culture/emphasising-materials-with-light/)
- 线光源的实时积分参考了开源 LTC 示例。工程自行实现了简化的有限线段漫反射和高光近似，未引入 LTC 查表或外部运行库。罩面使用项目已有的两张 CC0 扫描材质，分别控制毛细划痕、污膜、透光损失和反光粗糙度。[selfshadow/ltc_code](https://github.com/selfshadow/ltc_code) · [ambientCG Scratches 005](https://ambientcg.com/view?id=Scratches005) · [Surface Imperfections 001](https://ambientcg.com/view?id=SurfaceImperfections001)
- 可见光束借鉴了体积散射对介质密度的依赖。武器效果把空气扰动固定到场景坐标，接触点另算火花、光斑和余热，仍使用现有的条带与粒子池。[Ubisoft 的实时体积雾研究](https://www.advances.realtimerendering.com/s2014/wronski/bwronski_volumetric_fog_siggraph2014.pdf#page=8)

## 哪些地方变了

| 位置 | 实装细节 |
| --- | --- |
| 海关、吧台、舰桥和机库 | 门楣分成六个灯舱，压边、遮光片、散热槽、螺栓均有实体。吧台加入黄铜接头与木面受光，显示器补足机壳。光源板、面罩和密封条分层，近看能辨识封装，远看按像素覆盖范围平滑合并。 |
| 船长舱 | 新版书桌使用灯罩下方的投影灯，杯身接收来自木面的暖色反光。低画质保留弱环境补光。测试按杯子在当前分辨率下的投影采样。 |
| 轨交和街区 | 站牌增加压边和灯箱扩散层，车窗增加雨膜，车门开度控制门边和站台的漏光。高架市场与前景纸灯增加独立灯罩。 |
| 维斯珀 | 路桩、雨棚、车灯、穹顶、室内灯和纸灯分别处理。灯柱增加反光碗、散热结构和电气检修标。按区块收集发光段，低中高画质最多选择 4、7、12 条近场回光，随街区移动和卸载更新。 |
| 布雾星 | 区分火焰、气灯纱罩、支架、受污染的玻璃和车头反光碗。部分高柱灯玻璃分批渲染，允许透见背面的金属笼。 |
| 镜岚 | 纸罩的几何竹肋和透光阴影统一坐标，校准纸纤维、偏心灯芯、舟灯、木栏与店面窗纸。近处共享四盏投影灯预算。 |
| 激光和电弧 | 光束沿途的亮度随空气密度变化，电弧与辅助丝从 40 段细化为 88 段。命中金属有瞬时火花、贴面热点和冷却残痕。持续光束仍使用两个常驻槽。 |

## 如何验证

以下截图指标基于 Godot 4.8 的 Vulkan 输出。数值为 0–255 的显示通道或按 RGB 加权得到的画面亮度。不同地图之间不拿这些数字比较照度。

| 检查项 | 结果 | 复测入口 |
| --- | --- | --- |
| 固定站台上 1,080 点，关门 → 开门 | 旧版 70.24 → 68.61，精修后 55.38 → 125.42 | [对照检查脚本](tools/check_light_quality.py) |
| 布雾星气灯左侧 49 × 242 区域内的近白像素 | 2,903 → 0，主灯芯仍可见 | [原图](qa/emitters/brume_fine/mantle.png) |
| 车头灯 330 × 340 区域内红绿通道同时封顶 | 1,740 → 680 | [原图](qa/emitters/brume_fine/headlamp.png) |
| 单条灯在木面上的开关差值 | 正下方 RGB 约 149、93、48，沿灯身偏移 68 cm 后约 147、91、47，横向离开 57 cm 后约 15、5、1。把灯放到板背后，差值为零。 | [独立光源实验](game/tests/strip_optics.gd) |
| 新船长舱书桌 | 杯子暗面红通道由 211 升至 220。换冷色反射面后暗面蓝通道从 191 升至 197。换冷色灯后，受光一侧蓝通道从 199 升至 207。 | [直接光](qa/emitters/response/direct.jpg) · [木面反光](qa/emitters/response/warm.jpg) · [冷色反射面](qa/emitters/response/ice.jpg) · [冷色灯](qa/emitters/response/cool.jpg) |

空间站通行检查覆盖 113 处设施和 2,520 个视点，报告 0 个故障。另跑了步行、低画质航道、跨星球旅行、武器过热熄灭和护盾受击检查。光源实验、舱室反光、站台与武器的入口分别是 [strip_optics.gd](game/tests/strip_optics.gd)、[ch01_light_response.gd](game/tests/ch01_light_response.gd)、[ch01_platform_optics.gd](game/tests/ch01_platform_optics.gd) 和 [light_bench.gd](game/tests/light_bench.gd)。

维斯珀在本机 RTX 5070 Ti Laptop GPU、1920 × 1080、高画质、关闭垂直同步下实测。每段预热 1.65 秒后采样 5 秒。市场、路口和天球仪路线平均分别为 90.7、129.1、120.7 FPS，1% 低帧分别为 56.0、69.5、73.4 FPS。[原始性能记录](qa/emitters/motion_fine.log)

## 对照边界与后续重点

- 截图期间主工程合入了其他场景更新，部分舰内仪表、舱壁、街景和人物也会不同。武器测试间用同一套更新后的墙面分别渲染两版。固定相机降低了视角差异，雨滴、人物和动态相位仍可能变化。
- 接近光源时的反射采用局部近似。背向面会被排除，任意物体之间的遮挡仍依赖已有投影灯。远处纸灯、玻璃多次折射以及光束穿过真实烟雾的散射仍可继续细化。
- 部分站台是平面，列车沿弧形轨道运动，门槛与站台还存在局部高差。本轮未更改轨道、上下车判定或碰撞体。
