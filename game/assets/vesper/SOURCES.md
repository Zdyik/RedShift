# 珠母城 · 外部资源

## 第七轮 · 本项目生成的广告原画

本轮通过内置 ImageGen 生成 30 组入选原稿，按分界裁切并打包为 5 张全彩图集。没有取用其他游戏或影片中的广告。海报题材取自珠母城六区与跃迁旅客的生活。新图采用拉丁字母、数字或无字摄影构图。天气、灯色、灯箱边缘和积水倒影在游戏里计算。

| 图集 | 格数 | 单格像素 | 用途 |
|---|---|---|---|
| [wall](adverts/wall.png) | 6 × 4 | 512 × 1024 | 入口屏、楼体、大堂、天顶区终端 |
| [blades](adverts/blades.png) | 6 × 2 | 384 × 1152 | 塔楼检修轨道之间的灯箱 |
| [shops](adverts/shops.png) | 4 × 8 | 1024 × 256 | 店铺横招、摊位、湿地反射 |
| [fins](adverts/fins.png) | 8 × 4 | 256 × 1024 | 同店的另一幅竖图、广场立招 |
| [paper](adverts/paper.png) | 3 × 4 | 640 × 320 | 后巷纸质张贴物 |

[完整提示词与输入编号](../../../tools/vesper_adverts/PROMPTS.md) · [本地打包脚本](../../../tools/vesper_adverts/pack.ps1) · [浏览器图册](../../../维斯珀广告图册.html)

游戏使用已打包的 PNG，原始分组图只用于重打包。Godot 导入采用高质量显存压缩和多级渐远纹理。原有 `assets/ui/prints/campaign.png` 的 12 张英文摄影风格画报继续用于橱窗、餐档背墙与售货机，未计入上述 112 幅。旧版 `skyboards.png` 和 `shop_type.png` 留作历史素材，不再由维斯珀加载。

## 第六轮 · 接触阴影和材质孔隙

新增 3 张 2048 × 2048 的环境遮蔽图，合计 6,989,488 字节。直接取自 Poly Haven，三张均为 [CC0](https://polyhaven.com/license)。原图与官方清单逐项核对，Godot 导入启用显存压缩与多级渐远纹理。按线性数据读取红通道，沿用每组原有的颜色和法线坐标。水面会减弱下方石材孔隙的遮蔽。大件的接触范围则由实际支撑脚的位置计算。

| 来源与制作人 | 原图和用途 | 官方清单中的 MD5 |
| --- | --- | --- |
| [Concrete Pavement 02](https://polyhaven.com/a/concrete_pavement_02) · Charlotte Baglioni | [人行道与广场砖](paving/concrete_pavement_02_ao_2k.jpg) | [2a3242291fff60dc10f29eea8fded23c](https://api.polyhaven.com/files/concrete_pavement_02) |
| [Asphalt 04](https://polyhaven.com/a/asphalt_04) · Sergej Majboroda、Jenelle van Heerden | [路面骨料](paving/asphalt_04_ao_2k.jpg) | [c14ac15614876aff2e22aaac1f9b7e06](https://api.polyhaven.com/files/asphalt_04) |
| [Concrete Layers 02](https://polyhaven.com/a/concrete_layers_02) · Rob Tuytel | [路缘与建筑墙脚](wear/concrete_layers_02_ao_2k.jpg) | [243a21706cf63fc7754ffb4ea4fc21b1](https://api.polyhaven.com/files/concrete_layers_02) |

技术参考包括 [Intel XeGTAO](https://github.com/GameTechDev/XeGTAO)、[AMD FidelityFX CACAO](https://gpuopen.com/fidelityfx-cacao/) 和 [Godot SSAO](https://github.com/godotengine/godot/blob/master/servers/rendering/renderer_rd/shaders/effects/ssao.glsl)。项目使用 Godot 原有的屏幕空间渲染，在本场景内自行实现接触几何和材质响应。没有移植这几个项目的源码或其他游戏的资产。

## 第四轮 · 构件与表面风化

本轮新增 16 个原始文件，共 18,978,240 字节，约 18.1 MiB。下列资源采用 [Poly Haven 的 CC0 许可](https://polyhaven.com/license)。已逐一核对官方文件清单中的校验值，保留原始 glTF 和图像，导入时使用显存压缩与多级渐远纹理。

| 原始资源与制作人 | 项目文件 | 游戏中的用途 |
| --- | --- | --- |
| [Utility Box 01](https://polyhaven.com/a/utility_box_01) · James Ray Cock | `utility_box_01/` | 窄柜，单套网格和 1K 颜色、法线及合并材质贴图。 |
| [Utility Box 02](https://polyhaven.com/a/utility_box_02) · James Ray Cock | `utility_box_02/` | 宽柜，与窄柜共用本项目制作的防潮台座、进线管、卡箍和铭牌。 |
| [Rusty Metal 03](https://polyhaven.com/a/rusty_metal_03) · Amal Kumar | `wear/rusty_metal_03_*_2k.jpg` | 使用颜色通道区分漆层与氧化层。用法线和粗糙度还原蚀坑，也借用剥落的形状控制路缘旧漆。 |
| [Concrete Layers 02](https://polyhaven.com/a/concrete_layers_02) · Rob Tuytel | `wear/concrete_layers_02_*_2k.jpg` | 预制路缘的颜色、表面起伏和粗糙度。缺口、斜面与沉降由网格生成。 |

复用项目已有的 Wood Table Worn、Wood Cabinet Worn Long、Scratches 005 等材质。原始出处及作者见[空间站表面素材记录](../surfaces/SOURCES.md)。

边缘处理参考 [Blender 倒角与法线设置](https://docs.blender.org/manual/en/4.3/modeling/meshes/editing/edge/bevel.html)与 [Material Maker 曲率节点](https://rodzill4.github.io/material-maker/doc/node_filter_smoothcurvature2.html)的凸边和凹缝区分。网格、材质混合与工艺细节由项目内的 GDScript 和 Godot 着色器实现。未复制这两个项目的程序，也不依赖外部插件。

## 第三轮 · 雨夜街道

以下五组资源来自 Poly Haven，采用 [CC0 1.0](https://polyhaven.com/license)。游戏直接读取项目内的本地副本。没有接入网站、在线素材库或第三方运行时插件。

| 原始资源与制作人 | 本地内容 | 游戏中的用途 |
| --- | --- | --- |
| [Modern Buildings Night](https://polyhaven.com/a/modern_buildings_night) · Greg Zaal | `modern_buildings_night_2k.hdr` | 仅向天空反射环境补充夜间窗光和灯具亮度。镜头看到的天空仍由维斯珀的云层、行星和行星环组成。 |
| [Asphalt 04](https://polyhaven.com/a/asphalt_04) · Sergej Majboroda 摄影，Jenelle van Heerden 处理 | `paving/asphalt_04_*_2k.jpg` | 沥青的颜色、法线、粗糙度及高度，与原有磨损路面交错使用。 |
| [Concrete Pavement 02](https://polyhaven.com/a/concrete_pavement_02) · Charlotte Baglioni | `paving/concrete_pavement_02_*_2k.jpg` | 人行道和广场铺装。以六排为一个重复单元，缩放至每块 40 厘米。 |
| [Plastic Crate 01](https://polyhaven.com/a/plastic_crate_01) · PierreB3D | `plastic_crate_01/` | 餐档下的周转箱，按店铺堆放一至三层。 |
| [Trashbag](https://polyhaven.com/a/trashbag) · Benny Weimer | `trashbag/` | 灯柱旁等待收运的打包垃圾，使用两种朝向和尺寸。 |

两个模型均保留原始 glTF、网格缓冲、1K 颜色贴图、OpenGL 法线及遮蔽／粗糙度／金属度合并贴图。十份文件逐一与发布方文件清单核对。贴图采用 Godot 的显存压缩与多级渐远纹理。共新增 19 个原始文件，约 36.1 MiB。旧有材质的来源见[空间站表面素材](../surfaces/SOURCES.md)和[植物素材](../botanical/SOURCES.md)。

## 开源项目参考

参考 [Lexpartizan 的 Godot Rain Shader](https://github.com/Lexpartizan/Godot_rain_shader) 的屋檐遮雨思路，以及 [Daniel Ilett 的 Rain URP](https://github.com/daniel-ilett/rain-urp) 将水洼分布和动态雨滴分开处理的做法。珠母城使用自写的[地面着色器](../../shaders/vesper/pavement.gdshader)与[摊棚遮雨函数](../../shaders/vesper/cart_cover.gdshaderinc)，未复制上述仓库的源码、贴图或样例场景。雨点采用分层解析波纹，脚步使用四个有时限的撞击点。店招反射从本场景实际生成的商铺读取。
