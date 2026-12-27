# 镜岚 · 第五轮工艺与使用痕迹

本页记录第五轮的实机截图、当时的复拍命令和测试数据。旧截图已保存为 `*_v5.png`。当前版本见[第六轮色块与长边检查](JINGLAN_DETAIL.md)。

[打开同机位对照](镜岚写实对照.html)　[启动第一人称](Run_Jinglan_Photo.bat)　[第四轮存档](JINGLAN_REALISM.md)　[素材和许可](game/worlds/jing/materials/SOURCES.md)

**先看绛京翰墨居的两扇门。** 拖动对照页的分界线，沿门缝往下看，到铜环处留意手握的下半圈，再看门槛中间被鞋底磨浅的部分。点击“新增机位”可打开原始分辨率的局部画面。普通入口和星际抵达使用相同的新版环境。

![绛京铺门、茶席、石阶和栈板的实机画面](qa/evidence/jing_photo/jinglan_overview_5.png)

## 三个容易暴露模型感的地方

- **轮廓。** 直角木条贴上旧木图，侧看仍像切得很齐的长方体。近处的梁框有宽窄不同的刨边，门板有轻微弯曲和扭转，门钹分成浅浮雕底盘、铸座与垂环。码头木板有横向翘曲、端部缺口和局部换板。门槛、踏步与栈桥保留连续的行走碰撞面。
- **接缝。** 近景建筑在生成共享模型时检查相邻四边形的方向，把角点到棱边的距离以米为单位存入顶点。外棱会露出木胎，内角积灰，平面内的三角线不做旧。只在最高细节层写入额外数据。木纹跟随构件，铜环敲击痕以各扇门真实的挂点为准。
- **磨损原因。** 暴露在雨水里的墙脚、被手反复摩擦的铜件和受热的炉口应有不同的光泽。使用剥漆、灰泥破损、金属蚀坑与划伤贴图，按接触位置变化颜色、法线和粗糙度。茶案上的补榫、杯圈和茶渍有特定位置。陶器有拉坯偏心、厚薄变化、露胎和不同的青花笔触。

## 同机位验收

| 第四轮 | 第五轮 |
| --- | --- |
| ![旧铺面](qa/evidence/jing_photo/shop_v4.png) | ![门板、门钹和门槛](qa/evidence/jing_photo/shop_v5.png) |
| ![旧石阶](qa/evidence/jing_photo/steps_v4.png) | ![新石阶与铜炉](qa/evidence/jing_photo/steps_v5.png) |
| ![旧窑铺](qa/evidence/jing_photo/porcelain_v4.png) | ![瓷器、案面与灰泥](qa/evidence/jing_photo/porcelain_v5.png) |

| 新增近景 | 检查内容 |
| --- | --- |
| [翰墨居 · 门钹](qa/evidence/jing_photo/knocker_v5.png) | 铜环、铸座与漆面上的敲击痕迹 |
| [翰墨居 · 门槛](qa/evidence/jing_photo/threshold_v5.png) | 脚步磨出的露木和石基缺口 |
| [翰墨居 · 檐灯](qa/evidence/jing_photo/lantern_v5.png) | 灯纸的横肋、束口和檐下的穗子 |
| [松风茶舍 · 茶案](qa/evidence/jing_photo/tea_table_v5.png) | 沿杯沿、茶圈与拼板看过去 |
| [青窑埠 · 窑铺](qa/evidence/jing_photo/kiln_v5.png) | 细看青花釉色、圈足和拉坯后的轮廓 |
| [山门 · 踏步](qa/evidence/jing_photo/landing_v5.png) | 同一层的沉降、拼缝和补石 |
| [山门 · 铜炉](qa/evidence/jing_photo/censer_v5.png) | 烟熏、锈色和沿炉腹一周的莲瓣纹 |
| [水市 · 栈板](qa/evidence/jing_photo/planks_v5.png) | 补板、木销与板缝的深浅 |

## 仍有明显差距

最明显的是重复的整栋房屋、同款窗格和大段齐平的屋檐。近距离还有几个具体问题，铜件纹饰种类有限，灰泥脱落主要由表面凹凸表现，杯盘的摆放和花样会重复。物品上的痕迹随模型生成，玩家经过后不会持续累积。人物保持占位。没有同机位真实摄影基准，无法给出有意义的“实拍相似度”。

下一步优先替换重复频率高的整套门窗与铺面，把同一街区维修时间不同的局部换材、推拉留下的擦痕、墙裙补灰及招牌固定方式分开设计。再按镜头距离减少小五金和远处器物的三角面。

## 实测

Godot 4.8 Forward+，RTX 5070 Ti Laptop，1600 × 900，禁用垂直同步。固定镜头等待 17 帧，每处取随后 31 帧主视口 GPU 时间的中位数，单位为毫秒。第四轮采用上轮汇总值。第五轮记录两次完整测量，之后仅调整不同门高的敲击痕定位，重新采集了截图。

| 机位 | 第四轮 | 第五轮第一次 | 第五轮第二次 |
| --- | ---: | ---: | ---: |
| 青窑埠 | 4.91 | 5.44 | 5.15 |
| 水市栈道 | 4.87 | 5.43 | 5.20 |
| 五孔桥 | 4.14 | 4.23 | 4.09 |
| 绛京南门 | 3.94 | 4.37 | 4.29 |
| 绛京长街 | 4.24 | 4.73 | 4.68 |
| 太虚宫 | 3.81 | 4.08 | 4.05 |
| 绛京晚照 | 4.75 | 5.03 | 4.99 |
| 夜间灯市 | 4.46 | 4.88 | 4.86 |
| 晨雾悬山 | 4.09 | 4.39 | 4.34 |
| 问剑崖 | 5.97 | 5.99 | 5.94 |
| 山谷远眺 | 6.70 | 6.59 | 6.59 |
| 金穗梯田 | 6.12 | 6.25 | 6.18 |
| **机位中位数** | 4.61 | 4.96 | 4.93 |

12 个机位的 GPU 时间中位数比第四轮增加 0.32 至 0.35 毫秒。木作和商铺集中的长街、栈道更明显。该数据不能推算包含世界生成、物理和移动中加载的整机帧率。

- 近景网格检查覆盖凸角、凹角、共面接缝、材质绑定、三种石阶与远处简化模型。逐块建造的石阶在近景按米生成，避免用极端非等比缩放拉伸法线产生黑纹。
- 第一、第三人称入口均通过。茶舍测试从栈道穿过室内，触及后屏，再返回原栈道。该测试以固定步长加速运行，单独停用测试场景的一次性音效播放，避免引擎在音频线程处理脚步声之前结束。游戏音效设置不变。
- 路网检查覆盖 961 个地点。实际连续步行抽测南门至浮鹤院 1,589 米，御剑跨城至澄江府 22,897 米，经过 39 次坐标原点移动并落地。保留星球内部的连续地图。
- 对 42 个已有机位和 8 个新机位检查亮度分布。新增近景中，接近全黑及任一颜色通道达到 255 的抽样占比均小于 0.01%。夜间茶舍仍有较大面积的暗部。

## 复拍与检查

在工程根目录运行，将 `godot` 替换为本机 Godot 4.8 可执行文件路径。初次打开先完成资源导入。

```sh
godot --headless --path game --import
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo details
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo tour
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo craft
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo timing
godot --headless --path game -s res://tests/jinglan_exposure.gd -- photo
godot --headless --path game -s res://tests/jinglan_wear.gd
godot --headless --path game --fixed-fps 60 -s res://tests/jinglan_teahall.gd
godot --headless --path game --fixed-fps 60 -s res://tests/jinglan.gd -- photo
godot --headless --path game --fixed-fps 60 -s res://tests/jinglan_continuity.gd -- photo foot
godot --headless --path game --fixed-fps 60 -s res://tests/jinglan_continuity.gd -- photo intercity
```

对照页读取本机 `qa/evidence/jing_photo/` 的 188 张 PNG，其中 138 张为往期存档，50 张为当前版本。本机已留存前四轮。该目录由 Git 忽略，迁移工程时需一起复制。当前版本可复拍第五轮，无法重建之前的画面。
