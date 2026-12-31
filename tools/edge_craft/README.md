# REDSHIFT 边缘工艺检查

[56 组实机对照](../../qa/evidence/edge_craft/index.html) · [查看五组模型轮廓](../../qa/evidence/edge_craft/profiles.html) · [建筑局部对照](../../qa/evidence/edge_craft/compare.jpg)

## 制作依据

- [顽皮狗环境主美对《最后生还者 Part I》的讲解与演示](https://trevelyan.artstation.com/projects/qQGK6y)展示了在不同道具上复用倒角法线和磨损遮罩的做法。项目沿用以米计量的表面坐标，用同一段着色器处理小尺度磨损，避免给每件物品再烘一套贴图。
- [《对马岛之魂》环境师的屋面和端头拆解](https://phillipjenne.artstation.com/projects/Kr3EmG)将连续屋面和边缘构件分开处理。[ACA-Builder 瓦作说明](https://deepwiki.com/willimxp/ACA-Builder/4.3-roof-tile-generation)给出了檐线、瓦垄、滴水、脊瓦的排布关系。镜岚近景按同一檐线放样，瓦当和滴水相隔半个节距，远景沿用已有屋面。
- [Insomniac 在 SIGGRAPH 介绍的城市制作流程](https://history.siggraph.org/wp-content/uploads/2022/09/2019-Talks-Santiago_Procedural-System-Assisted-Authoring.pdf)会在建筑表面实例化模块。维斯珀与布吕梅尔从现有墙面和楼层记录派生转角，避免另起一套坐标。
- [Blender 倒角源码](https://github.com/blender/blender/blob/main/source/blender/bmesh/tools/bmesh_bevel.cc)及[法线与重叠限制](https://docs.blender.org/manual/en/3.0/modeling/meshes/editing/edge/bevel.html)提供了截面和薄件限幅的参考。木板大面保持平整，端头单独展开，倒角半径受最薄方向约束。
- [SideFX 曲率磨损视频与讲义](https://www.sidefx.com/tutorials/curvature-vop/)和 [Adobe 金属磨损说明](https://experienceleague.adobe.com/en/docs/substance-3d-designer/using/substance-graphs/nodes-reference-for-substance-graphs/node-library/mesh-based-generators/mask-generators/metal-edge-wear)把几何暴露程度与表面噪声结合。飞船使用已有凸边遮罩，边缘底漆和露底金属分开。视频参考以作者的配套图文及公开演示说明为依据。
- 沿用项目内 Poly Haven 的 CC0 扫描材质，包括[旧木板](https://polyhaven.com/a/weathered_brown_planks)、[钢板](https://polyhaven.com/a/metal_plate_02)、[混凝土](https://polyhaven.com/a/concrete_layers_02)和[砂岩](https://polyhaven.com/a/sandstone_blocks_05)。没有引入第三方游戏模型、代码或新贴图包。

## 机位与验收

| 位置 | 要看什么 | 保留条件 |
| --- | --- | --- |
| 维斯珀塔楼与裙楼 | 黑色直缝闭合、压板转折和灯带连续 | 25–38 米随窗套收回，圆塔跳过直角件 |
| 布吕梅尔 | 楼角隅石长短交错、台口滴水、拱石分缝、木作和板岩边 | 25–37 米随窗墙收回，板岩边使用材质方案 |
| 镜岚 | 厚瓦唇、滴水、接搭脊瓦、木檐和栏杆接头 | 远景不铺整片实体瓦，窗台上表面仍承托原陈设 |
| 空间站与街市 | 座板接头在横撑上，紧固件成对，书架与摊位边口有局部缺棱 | 原有碰撞、物品落点和交互不变 |
| 飞船、货品与设备 | 裸露边缘影响颜色、反光和高度 | 使用物体局部坐标，跳过印刷图集、玻璃和动画轴心等特殊通道 |

普通木板每块 192 个三角面。检查器按实际位置焊接后验证每条边都有两个相邻面，同时检查三角形朝向、尺寸、法线和部件标签。楼角模具按楼层复用，维斯珀 798 面，布吕梅尔 524 面。近景窗套模具 6048 面。模型检查页省略材质、光照、着色器位移和场景遮挡，使用网格原型及示例缩放。它用于判断几何轮廓，实机光影请看对照页。

## 复验

在仓库根目录运行。截图脚本会检查现有 Godot 进程，依次执行四个场景，检测着色器错误、结束标记、图片数量和生成时间。拍摄前版本需要使用修改前的代码与同一套测试机位，Stage 仅选择文件夹。日常回归保留 before 文件夹。

```powershell
$engine = "D:/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe"
& ./tools/edge_craft/review.ps1 -Godot $engine -Stage after
```

可单独复查网格和交互，不需要调试窗口。

```powershell
foreach ($test in "edge_profiles","ch01_fabrication","ch01_cache","town_facades","vesper_envelopes","vesper_access","jinglan_wear","jinglan_artisan","jinglan_teahall","brumere_joinery") {
    & $engine --headless --path game --fixed-fps 60 --script "res://tests/$test.gd" -- photo
    if ($LASTEXITCODE -ne 0) { throw $test }
}
& $engine --headless --path game --fixed-fps 60 --script res://tests/ch01_street_goods.gd -- test=vendors ch=1 q=2 docked=1
```

截图和日志留在本机 qa 目录。实机对照中三地建筑使用 1600 × 900，空间站及飞船使用 1600 × 960。各相机在两轮使用同一位置和视角。GPU 读数随机器负载和并行任务变化，单次路线数据不构成帧率保证。
