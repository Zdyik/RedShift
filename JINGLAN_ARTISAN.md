# 镜岚 · 第七轮印染、彩绘和近景器物

[打开 50 组原图对照](镜岚写实对照.html)　[进入镜岚](Run_Jinglan_Photo.bat)　[图集与生成提示词](game/worlds/jing/materials/artisan/PROMPTS.md)　[色块与长边报告](qa/evidence/jing_audit/index.html)　[第六轮存档](JINGLAN_DETAIL.md)

左列为第六轮，右列为第七轮。三行分别是松风茶舍的茶案、门外布幔、绛京城楼。每张都从游戏主视口采集。人物仍沿用占位模型。

![茶案、松风茶舍、城楼的前后对照](qa/evidence/jing_audit/preview.png)

## 这轮换了哪些表面

内置 image_gen 独立生成了 21 张 PNG，共 105 个可取样区域。原图共约 74.4 MiB，游戏使用 Godot 导入的 BPTC 纹理和多级渐远纹理。保留几何起伏、材料高光、日夜灯光和风动。纸、瓷、木、布等表面的凹凸和反射由着色器计算。图像是写实风格的合成素材，未进行真实物件扫描。

| 范围 | 图案数量 | 游戏内处理 |
| --- | ---: | --- |
| 店招与大匾 | 41 | 三城各 8 幅横匾，水市 8 幅竖招，城名和茶舍 5 幅大匾，另有 4 种茶招。旧漆与金字一体取样。水市竖招正反两面都可正读。 |
| 梁枋、漆画、窗纸与灯纸 | 14 | 长梁根据比例分段，短木件选段。灯纸绕体展开，开灯时按纸面透色，保留细竹骨的阴影。 |
| 棚顶、挂帘与幡 | 12 | 青窑埠 8 家采用 8 组不同搭配。画面中央的四片布共同显示完整纹样，两侧为同色系布料。 |
| 瓷器与罐签 | 12 | 瓶腹、壶身与手柄分别处理。四套杯面各异，同架八枚纸签错开排列。 |
| 市集食物与编织 | 17 | 9 种糕点表面、3 种鳞片、4 种散货及 1 张篾席。压印沿饼面展开，篾席拼缝藏在船篷压条下。 |
| 纸鸢 | 9 | 三幅羽翅、三幅龙首和三幅燕首，组合为 6 款可放飞的纸鸢。按 K 收放可轮换。 |

店招在地点布局建立时分配。优先保留原本的店名，发生邻近冲突时优先选 36 米内尚未用过的款式，全部已用时选择最近同名店离此最远的款式。店面切换区块不重新抽样。同城远处会复用图案。跨物件的图案组合与旋转没有计为额外原图。

## 九个新增实机特写

这些机位从第七轮开始记录。点击链接打开 1600 × 900 原图。

- [水市 · 旧漆茶行竖招](qa/evidence/jing_photo/wharf_sign_photo.png)
- [松风茶舍 · 茶罐纸签](qa/evidence/jing_photo/tea_slips_photo.png)
- [茶案 · 七枚酥饼](qa/evidence/jing_photo/stamps_photo.png)
- [水市 · 莲纹织幡](qa/evidence/jing_photo/pennant_photo.png)
- [旧道 · 木质茶招](qa/evidence/jing_photo/tea_sign_photo.png)
- [街摊 · 染布与垂片](qa/evidence/jing_photo/awning_photo.png)
- [水市 · 四筐干货](qa/evidence/jing_photo/bulk_photo.png)
- [绛京 · 燕鸢](qa/evidence/jing_photo/kite_wing_photo.png)
- [绛京 · 龙头纸鸢](qa/evidence/jing_photo/kite_mask_photo.png)

## 复拍结果

沿用第六轮的 50 个固定机位与同一套 45 米近景分区。43 个机位有可测近景，合计 47,195,282 个有效像素。同期工程内还有地表、崖体和植被修改，整体数值包含这些变化。单处对照更能说明各张贴图的作用。

| 机位或指标 | 第六轮 | 第七轮 |
| --- | ---: | ---: |
| 近景大色块 | 4.719% | 4.100% |
| 全画面大色块 | 10.48% | 10.02% |
| 近景严格小色块 | 109 块 | 82 块 |
| 待复核近景长边 | 26 条 | 26 条 |
| 翰墨居铺面 | 1.410% | 0.685% |
| 松风茶舍入口 | 4.936% | 2.889% |
| 乌篷船与绞盘 | 9.298% | 6.535% |
| 室内茶案 | 1.439% | 1.486% |
| 青瓷摊 | 11.605% | 11.973% |

茶案和青瓷摊的连续平滑区域略增，瓷面留白与薄亮边需要结合实机图判断。灯笼背光处仍会受雾影响，高瓶肩部有轻微拉伸。该检测衡量局部色差和直边，不能衡量画面的全部工艺和真实感。

Godot 4.8 Forward+，RTX 5070 Ti Laptop，1600 × 900，关闭垂直同步。原 12 个性能机位分别预热 17 帧后取 31 帧的 GPU 时间中位数，两次完整采样的机位中位数约 5.37 和 5.26 毫秒。第六轮三次为 5.06、5.35 和 5.42 毫秒，处于相近范围。此处未测其他显卡或长时间行走。

## 复查

使用工程根目录中的 PowerShell。首次导入后，`all_views` 会更新当前版原图。保留旧的 `*_v6.png` 和 `qa/evidence/jing_audit/zones` 分区。若移动工程，手动保留受 Git 忽略的 `qa/evidence/jing_photo`、`jing_audit` 和 `jing_audit_v6` 目录。

~~~powershell
$godot = 'D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe'
& $godot --headless --path game --import
$photo = @('--path','game','--audio-driver','Dummy','--windowed','--resolution','1600x900','--disable-vsync','-s','res://tests/jinglan_photo.gd','--','photo')
& $godot @photo all_views
& $godot @photo artisan
& $godot @photo timing
& $godot --headless --path game -s res://tests/jinglan_artisan.gd -- preview
& $godot --headless --path game -s res://tests/jinglan_exposure.gd -- v6 photo
$env:PYTHONPATH = (Resolve-Path 'qa/evidence/vector/lib').Path
python -m unittest discover -s tools -p "test_*audit.py"
python tools/jinglan_audit.py --scan
~~~

[贴图测试](game/tests/jinglan_artisan.gd)检查真实材质绑定、37 块匾额的取图范围、邻店重名、重复加载后的分配与纸鸢曲面 UV。完整复测还包括门槛、茶舍的进出和家具碰撞、桥下行船、河谷与主世界。
