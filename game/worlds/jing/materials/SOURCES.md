# 镜岚 · 资源记录

本目录包含供 Godot 本地导入的贴图、矢量图标和授权文件。进入场景不需要联网。

| 内容 | 用途 | 来源与许可 |
| --- | --- | --- |
| `mossy_rock_diff_1k.jpg`、`mossy_rock_nor_gl_1k.jpg`、`mossy_rock_rough_1k.jpg` | 1K 漫反射、OpenGL 切线空间法线和粗糙度，分别供山石、灵岛、古树及近岸使用 | [Poly Haven · Mossy Rock](https://polyhaven.com/a/mossy_rock)，[CC0](https://polyhaven.com/license) |
| `anchor.svg`、`compass.svg`、`feather.svg`、`wind.svg` | 行舟、骑马、纸鸢和御剑时的操作提示。画布改为 64 像素，描边改为白色，由界面着色 | [Feather Icons 4.29.2](https://www.npmjs.com/package/feather-icons/v/4.29.2)，Cole Bemis，[MIT 授权原文](LICENSE) |

地形和花丛的噪声由引擎内置的 [FastNoiseLite](https://github.com/Auburn/FastNoiseLite) 提供。复用工程中的 `assets/surfaces`、环境音、几何构造工具和角色控制器。没有额外的运行时插件依赖。

## 写实试验版

新增的八个源文件约 23.5 MiB，许可均为 [Poly Haven CC0](https://polyhaven.com/license)。HDR 贴图用于天空与环境反射，表面贴图按漫反射、OpenGL 法线与粗糙度导入。

| 文件 | 内容与出处 |
| --- | --- |
| `kloppenheim_03_puresky_2k.hdr` | 日间多云天空，[Kloppenheim 03 Pure Sky](https://polyhaven.com/a/kloppenheim_03_puresky) |
| `qwantani_dusk_2_puresky_2k.hdr` | 暮色云层，晨雾和夜景也基于这张贴图调色，[Qwantani Dusk 2 Pure Sky](https://polyhaven.com/a/qwantani_dusk_2_puresky) |
| `weathered_planks_*_2k.jpg` | 栈桥、船板、店铺与建筑木构，[Weathered Planks](https://polyhaven.com/a/weathered_planks) |
| `rock_face_*_2k.jpg` | 峭壁与悬山下侧，[Rock Face](https://polyhaven.com/a/rock_face) |

## 造型参考

- 燕形纸鸢的展翅和尾穗参考[中国非物质文化遗产网的风筝资料](https://www.ihchina.cn/art/detail/id/29831.html)。
- 氛围参考包括[《燕云十六声》预告页](https://www.youtube.com/watch?v=e8S4yoXNMPU)、[《凡人修仙传》相关视频页](https://www.bilibili.com/video/BV1iGwwe8EyN/)与[《鬼谷八荒》作品页](https://store.steampowered.com/app/1468810/)。未将这些作品的画面、角色、音视频或模型放入工程。
