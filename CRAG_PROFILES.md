# 两地山石近景几何 · 第四轮

本轮恢复近景岩石的扫描细节，给镜岚主峰增加斜向节理和断裂唇，并将坡脚片岩从 7 个角、3 层轮廓改为 14 个角、5 层轮廓。片岩近景 126 个三角形，远景 35 个。主峰横向分段从 4 份增加到 6 份，纵向目标间距从 1.63 米缩至 1.32 米。岩层共用边界顶点，桥面净空、步道和地形接缝仍受原有约束。布吕梅尔河道继续使用原扫描网格生成碰撞体。

## 扫描来源与授权

下列模型和材质均来自 Poly Haven，按其[资产许可说明](https://polyhaven.com/license)采用 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。游戏内 9 份新增几何资源合计 6,049,740 字节，沿用本地纹理，无需联网加载。

- 布吕梅尔使用 Kless Gyzen 的 [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01)。重新取得六块高精度岩石的原始 glTF 和网格二进制，按[官方文件清单](https://api.polyhaven.com/files/rock_moss_set_01)核对两份文件，合计 1,476,367 字节。近景恢复 63,127 个扫描三角形，再细分第三块的长边，总计 63,951 个。原场景的六块近景合计 13,248 个。
- 镜岚使用项目保留的 [Boulder 01](https://polyhaven.com/a/boulder_01)、[Rock Face 02](https://polyhaven.com/a/rock_face_02) 和 [Coastal Cliff 01](https://polyhaven.com/a/coastal_cliff_01)。弯崖层从 461,824 个原始三角形选取 84,051 个，再按原山柱形状弯折并细分长边。巨石和弯崖的切面补点采样 [Rock Face](https://polyhaven.com/a/rock_face) 高度图。坡脚片岩继续使用 [Mossy Rock](https://polyhaven.com/a/mossy_rock) 的照片、法线和粗糙度。
- 离线使用 [meshoptimizer 的 gltfpack 0.25](https://github.com/zeux/meshoptimizer/tree/v0.25/gltf)，采用 [MIT 许可](https://github.com/zeux/meshoptimizer/blob/v0.25/LICENSE.md)。工具不随游戏运行。早期加工细节见[镜岚来源记录](game/worlds/jing/materials/SOURCES.md)和[布吕梅尔来源记录](game/worlds/brumere/nature/outcrop/SOURCES.md)。

## 复核结果

下表来自 [crag_profile.gd](game/tests/crag_profile.gd)。边长均为原型模型空间的厘米数，统计每个三角形的三条边。实例缩放、着色器位移和机位距离会影响实际画面。数字衡量网格细化程度，不能直接代表画面真实度。

| 原型 | 近景三角形 | 第 95 百分位边长 | 最长边 |
| --- | ---: | ---: | ---: |
| 布吕梅尔 1 | 2,308 → 11,000 | 18.69 → 7.86 | 33.65 → 16.14 |
| 布吕梅尔 2 | 2,308 → 10,996 | 19.58 → 8.70 | 45.41 → 18.36 |
| 布吕梅尔 3 | 1,048 → 5,824 | 29.49 → 10.00 | 94.05 → 13.64 |
| 布吕梅尔 4 | 2,222 → 10,589 | 17.53 → 6.38 | 34.02 → 11.12 |
| 布吕梅尔 5 | 3,474 → 16,548 | 15.93 → 6.53 | 30.30 → 17.04 |
| 布吕梅尔 6 | 1,888 → 8,994 | 20.17 → 8.42 | 47.80 → 18.51 |
| 镜岚嵌岩 | 12,713 → 29,566 | 10.47 → 6.76 | 32.67 → 22.16 |
| 镜岚弯崖 | 24,938 → 86,730 | 141.70 → 77.47 | 406.62 → 174.64 |
| 镜岚巨石 | 66,122 → 82,774 | 3.01 → 2.47 | 14.47 → 7.25 |

9 份模型的 UV、切线、中心偏移及原有各档细节层级的三角形索引检查通过。原始细节层级作为新增近景层的后备。另以 [jinglan_outcrop.gd](game/tests/jinglan_outcrop.gd) 检查岩墙各层边界、绕序、净空和破损面预算，0 项失败。镜岚实机复测的 [主峰近景](qa/evidence/relief/after/jing_joint.png) 和 [长焦岩缝](qa/evidence/relief/after/jing_split.png) 分别记录到 14.19 和 10.11 毫秒 GPU 时间。两个机位的图元数都增加了，固定机位采样不能保证整张地图的帧率。

## 复现

项目根目录运行以下两条命令即可校验现有几何。使用和项目相同的 Godot 4.8。

```powershell
godot --path game --headless -s res://tests/crag_profile.gd
godot --path game --headless -s res://tests/jinglan_outcrop.gd
```

仅在需要重新制作近景资源时使用 [bake_crags.gd](game/tests/bake_crags.gd)。该脚本会写入九份项目内的压缩网格。将上述岩石组 2K、岩面 2K 和海崖 1K 原始 glTF 及对应二进制放在 `qa/jing_sources/valley/`，按脚本顶部命令在该目录生成 `near_cliff.gltf`，之后回到项目根目录运行 `godot --path game --headless -s res://tests/bake_crags.gd`。
