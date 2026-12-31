# 镜岚整树资源

松、枫、花树、垂柳各有三种树形，每种树形由独立的 Godot ArrayMesh 保存。树根、干、枝、针叶束、花瓣和枝梢通过本地生成器建模。树种样式由树龄、侧风和分枝方式变化。林地已有的扫描树 `jl_tree` 与这十二个模型共存。实例共用 `crown_material.res`，风摆、坡面贴合与透光由 [树木着色器](../flora_photo.gdshader) 计算。

## 资源重建

在项目根目录运行以下命令。应先完成 Godot 导入，再生成整树。调整骨架、叶片排布、扫描图绑定或材质参数后要重新烘焙。保留 [生成器](whole_tree.gd) 和 [原型缓存](../flora.gd) 后，缺少预制模型时仍可按需生成。只修改着色器函数无需重新生成几何。

```powershell
godot --headless --path game --import
godot --headless --path game -s res://worlds/jing/trees/bake_boughs.gd
godot --headless --path game -s res://worlds/jing/trees/bake.gd
godot --headless --path game -s res://tests/jinglan_trees.gd
```

最后一条命令检查磁盘中的模型和现场重建的几何是否相同，校验树形唯一性、材质和索引完整性，并逐株列出顶点数量及各级三角数。

下表对应本轮重新烘焙的近景网格。枝梢独立叶片、完整三角形数和贴图授权见[叶面采样记录](../materials/canopy_detail/SOURCES.md)。

| 文件名前缀 | 树形 | 完整网格三角形数 |
| --- | --- | ---: |
| pine | 松树 | 27,353 |
| maple | 秋枫 | 38,656 |
| blossom | 花树 | 40,966 |
| willow | 垂柳 | 42,220 |

每棵近景树包含一套额外的精简三角形索引，视投影大小切换。中、远景使用同一树形的分叉点生成简化模型。近景树冠用扫描枝束覆盖细枝，松树每株另有 6,097 枚独立三角形针叶。另行生成的幼松每株有 1,500 枚。镜头穿过松枝时，离镜头极近的扫描枝束会收窄、隐去，独立针叶保留。阔叶树在小枝上增加卷曲单叶，柳条的叶柄跟随各段枝条摆动。花树另有五瓣小花，花心与花尖的颜色分别计算。

## 中远距离

[枝簇烘焙工具](bake_boughs.gd) 将现有针叶、枝梢与单叶的实拍遮罩和颜色组装为 16 组非对称枝簇，写入 `bough_atlas.res`。每组保留亮度、梢端明暗、色差与覆盖率。纹理预乘覆盖率后再生成多级纹理，减少缩小时透明背景对叶色的污染。重新烘焙只需 Godot 与项目中的三组 JPG。

树冠、榕树和千愿古树共用[枝簇遮罩曲线](branch_cut.gdshaderinc)。主视图和阴影分别查询投影采样的纹理层级，再连续插值裁切阈值。原始图集的二值覆盖率为 28.87%。第 1 至 6 级每个纹素取四个双线性样点，固定阈值 0.5 的覆盖率范围为 22.66% 至 30.86%。将图集边缘保护计入后，拟合阈值约为 0.500、0.563、0.578、0.563、0.535、0.480、0.398。此项度量只检查纹理面积。实机阴影还取决于视角、灯光、遮挡与投影分辨率。

在仓库根目录运行以下命令可在内存中重新测量，不会改写资源文件。

```powershell
godot --headless --path game -s res://worlds/jing/trees/bake_boughs.gd -- coverage
```

[中远树模型](boughs.gd) 复用同一棵整树的高度、干形、枝位和朝向，保留三维主枝、内外层枝梢、受风方向及垂柳叶幕。最远层仍有独立的三维枝条，细针和单叶使用带遮罩的枝束表示。近树、远树和地面使用不同的阴影方案，远场地面树影是根据树位和太阳方向估计的软投影。

## 纹理来源

- 松皮使用 Dimitrios Savva 的 [Knotted Pine Bark](https://polyhaven.com/a/knotted_pine_bark)，复用 [Brumere 的 2K 树皮、法线和 1K 遮蔽粗糙度图](../../brumere/nature/canopy/SOURCES.md)。
- 近处针叶、松果和小叶使用 [镜岚林地扫描图集](../materials/forest/SOURCES.md) 中的 Pine Tree 01 与 Tree Small 02。独立阔叶使用同目录 Island Tree 02 图集的三片叶子，读取颜色、轮廓与表面法线。
- 细枝及阔叶树皮沿用 [共用表面贴图](../../../assets/surfaces/SOURCES.md) 中的 Bark Willow。苔斑使用 [镜岚山石材料](../materials/SOURCES.md) 中的 Mossy Rock。
- 以上 Poly Haven 资源均用 [CC0](https://polyhaven.com/license) 发布。中远景树冠由 [分枝生成器](boughs.gd) 构建。本地 [枝叶图集生成器](../flora_sprays.gd) 仍用于其他植被和简化画质。
