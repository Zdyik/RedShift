# 镜岚 · 第四轮环境实机记录

本页保留第四轮数据与当时的复拍命令。第四轮的截图现已归档为 `*_v4.png`，当前画面见[第五轮工艺与使用痕迹](JINGLAN_CRAFT.md)。

[同机位对照与新增机位](镜岚写实对照.html)　[游览路线](JINGLAN.md)　[第三轮存档](JINGLAN_V3.md)　[素材、许可与模型处理](game/worlds/jing/materials/SOURCES.md)

**最直观的变化在松风茶舍、梯田与太虚宫泉眼。** 码头茶案后现在能看见窗格后面的树、柜上的茶罐和店内灯光。远处城镇仍有成排复制的屋顶，斜飞过问剑崖还能看出山柱的折面。整体仍容易辨认出实时三维画面。这里没有真实同机位照片或现场测光，差距等级用来安排工作顺序。人物保持占位，未纳入环境评估。

| 上轮 | 本轮 |
| --- | --- |
| ![第三轮白天的茶摊](qa/evidence/jing_photo/teahouse_v3.png) | ![从茶案看到室内](qa/evidence/jing_photo/teahouse_v4.png) |
| ![第三轮的梯田](qa/evidence/jing_photo/rice_v3.png) | ![新田埂、林带和蓄水田](qa/evidence/jing_photo/rice_v4.png) |

## 逐项检查

| 项目 | 观察到的问题 | 本轮处理 | 仍待改进 |
| --- | --- | --- | --- |
| [1. 金穗梯田](qa/evidence/jing_photo/rice_v4.png) | 田埂像等宽的圆环。 | 打断长田带，分出蓄水田、成熟田和林带，近处补上石砌田坎与稻捆。 | **高**　远处有些田块仍沿同一条等高线走，水位固定。 |
| [2. 问剑崖](qa/evidence/jing_photo/cliff_v4.png) | 侧看岩柱像折面石笋。 | 把扫描崖壁按山体走向弯折，增加局部断面、岩层凹口和多尺度表面起伏。 | **高**　几处挑岩仍显突兀，崖壁局部可见三角折面。 |
| [3. 太虚宫瀑布](qa/evidence/jing_photo/tower_v4.png) | 悬山瀑布找不到水源。 | 七条水帘接到山顶泉槽，水流越过崖口后加速、分股，末段散成雾。 | **高**　喷雾依靠透明粒子，未模拟水流冲击。 |
| [4. 松风茶舍](qa/evidence/jing_photo/teahouse_v4.png) | 茶摊后只有一扇关门。 | 打开青窑埠一间茶行的首层，增加窗格、木梁、抽屉和茶具。可从码头进入。 | **中**　折门固定半开，二层与其他店面仍以外观为主。 |
| [5. 灯下茶席](qa/evidence/jing_photo/tea_late_v4.png) | 门后缺少灯影和景深。 | 增加室内两盏灯，窗格和门洞可透出柜台与茶席的光。 | **中**　照明按时段切换，缺少连续的室内间接光。 |
| [6. 五孔桥水色](qa/evidence/jing_photo/river_v4.png) | 近水波纹像重复的皱纹。 | 用两组流动噪声的斜率算反射法线，按像素覆盖范围减弱远处细波。 | **中**　镜头外的桥墩和船只仍会退出屏幕空间倒影。 |
| [7. 船行与系泊](qa/evidence/jing_photo/boat_v4.png) | 早先的航迹只有船后两条白沫。 | 让船速和方向同时改变反射与浪脊。行舟实拍见新增机位，此处是静止的系泊船。 | **中**　急转弯时尾波跟随船身转动，停船后不保留涡流。 |
| [8. 林下植被](qa/evidence/jing_photo/canopy_v4.png) | 树冠之间和树脚缺少层次。 | 加入阔叶小乔木和四种蕨类，根系沿地形贴合，叶片随风摆动。 | **高**　远树仍用简化树冠，靠近时能察觉细节切换。 |
| [9. 郊野林带](qa/evidence/jing_photo/track_v4.png) | 林缘缺少幼树和喜阴植物。 | 在部分林木位置换入较矮的树种，按坡度和路距在树脚散布蕨丛。 | **中**　近看枝叶数量有限，部分地面仍然偏空。 |
| [10. 长街排水](qa/evidence/jing_photo/street_v4.png) | 排水沟没有真实深度。 | 两侧铺面沿沟槽下切，沟底留积水与泥痕，沿街加石篦和落叶。 | **中**　石篦的间距仍然较规则，沟内不模拟汇流。 |
| [11. 夜间湿石](qa/evidence/jing_photo/night_v4.png) | 潮湿石面缺少局部反光层次。 | 把沟底水膜与外沿干石区分开，保留暗处湿石上反射的天光。 | **中**　整条街远处的灯色与铺面仍显重复。 |
| [12. 远景山谷](qa/evidence/jing_photo/hills_v4.png) | 视觉上仍能认出重复山体。 | 沿用原来的山脊和侵蚀地形，用新的林下层与小乔木补中近景。 | **高**　这一轮未重建远山，天际线仍是下一轮的重点。 |

## 新增机位

下列机位均为游戏内渲染，首轮采集，单独列出。打开对照页后点「新增机位」可看缩略图和原图。进入游戏后用数字键标记路线，沿路步行或按 R 御剑。数字键不会在星球内切换地图。

| 位置 | 观察点 |
| --- | --- |
| 7 · 青窑埠 | [从码头看入口](qa/evidence/jing_photo/entrance_v4.png) · [白天的茶架](qa/evidence/jing_photo/teahall_v4.png) · [夜间的茶席](qa/evidence/jing_photo/tea_inside_v4.png) |
| 4 · 澄江府五孔桥 | [实船加速两秒后的尾波](qa/evidence/jing_photo/wake_v4.png)。按 B 登船，按 W 前行，Shift 加速。 |
| 6 · 太虚宫 | [山顶泉眼](qa/evidence/jing_photo/spring_v4.png) · [崖口水帘](qa/evidence/jing_photo/brook_v4.png) |
| 9 · 金穗梯田 | [站在稻穗间看谷底](qa/evidence/jing_photo/harvest_v4.png) |
| 绛京 | [南门外的小乔木](qa/evidence/jing_photo/grove_v4.png) · [根颈与蕨丛](qa/evidence/jing_photo/fern_v4.png) · [长街石篦与沟底](qa/evidence/jing_photo/gutter_v4.png) |
| 8 · 问剑崖 | [铁索下的石柱](qa/evidence/jing_photo/needle_v4.png) · [从山崖回望雁回关](qa/evidence/jing_photo/ravine_v4.png) |

## 模型与光照

- [四组 Poly Haven 资源](game/worlds/jing/materials/SOURCES.md)新增 24.58 MiB 源文件。阔叶树由 206 万降至约 13.9 万个三角形。近处使用独立树干、树枝及带遮罩的叶片。中远处由较轻的绿色树冠接替。蕨类复用四套网格，坡度大、靠水过近或侵入道路时跳过林下种植。
- 问剑崖加载 36 片弯折崖壁和 76 组局部断面。按 112 米的水平网格拆分绘制批次，按视距选择细节。岩层附着物沿用原有山体的碰撞轮廓，装饰凸起无法逐一落脚。
- 松风茶舍的门洞、后窗与桌台可现场检验。新茶具近景模型 63,372 个三角形，在 34 米处裁剪。木作细节 5,640 个三角形，在 84 米处裁剪。按 N 切换时辰可比较室内外受光。
- 按[曝光脚本](game/tests/jinglan_exposure.gd)对 30 对 1600 × 900 PNG 隔行交错采样。灯下茶摊亮度低于 9 的像素比例从 11.95% 降至 9.98%，长街暗处的另一家铺面仍为 13.28%。梯田亮度中位值从 132 降到 113，五孔桥保持 134。数值反映整幅图，包括田块和门面变化。全局曝光保持原设定。

## 渲染成本

Godot 4.8 Forward+，RTX 5070 Ti Laptop，1600 × 900，禁用垂直同步。相机就位后等待 17 帧，取随后 31 帧的主视口 GPU 耗时中位数，单位为毫秒。上轮列沿用同机位记录。本轮列展示完成分区与细节调整后的三次完整测量，右列先对每个机位取三次的中位数。最后一行再对 12 个机位取中位数。

| 机位 | 上轮 | 实测一 | 实测二 | 实测三 | 本轮中位数 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 青窑埠 | 5.00 | 7.52 | 4.91 | 4.81 | 4.91 |
| 水市栈道 | 5.08 | 10.04 | 4.87 | 4.82 | 4.87 |
| 五孔桥 | 4.26 | 8.85 | 4.14 | 4.07 | 4.14 |
| 绛京南门 | 4.67 | 6.12 | 3.94 | 3.92 | 3.94 |
| 绛京长街 | 4.34 | 8.10 | 4.24 | 4.22 | 4.24 |
| 太虚宫 | 3.99 | 4.16 | 3.81 | 3.80 | 3.81 |
| 绛京晚照 | 4.61 | 7.98 | 4.75 | 4.73 | 4.75 |
| 夜间灯市 | 4.53 | 8.96 | 4.46 | 4.45 | 4.46 |
| 晨雾悬山 | 4.23 | 6.61 | 4.09 | 4.09 | 4.09 |
| 问剑崖 | 4.71 | 10.78 | 5.81 | 5.97 | 5.97 |
| 山谷远眺 | 6.61 | 10.45 | 6.61 | 6.70 | 6.70 |
| 金穗梯田 | 5.84 | 6.11 | 6.12 | 13.21 | 6.12 |
| **机位中位数** | 4.64 | 8.04 | 4.61 | 4.59 | 4.61 |

三次测量有明显波动，第一次大部分机位偏高，第三次梯田升到 13.21 毫秒。问剑崖比上轮多用 1.26 毫秒，仍是重点。视口 GPU 数据不覆盖地图生成、输入、物理、CPU 等待和高速飞行时的停顿，不能据此承诺整机帧率。

## 连通性与复测

- 普通入口、第一人称入口与旧画面开关通过地图和操作回归。茶舍测试验证从码头走进、后窗和柜台阻挡、返回码头。林地测试核对七个网格及叶片通道，实测南门周边近景地块有 7 棵新树、116 株新蕨。船速从每秒 3 米升至 4.92 米时，尾波方向和船速一致，离船后归零。
- 道路端点图覆盖 961 / 961 个聚落。连续输入抽测从绛京步行至浮鹤院约 1,589 米，御剑至落梅庄约 1,781 米，至澄江府约 22,897 米。跨城途中平移坐标原点 39 次，玩家与场景保持不变。三颗星球六个方向的往返测试另行通过。没有逐段巡检全部道路或连续步行两小时。

```sh
godot --headless --path game --import
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo details
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo tour
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo timing
godot --headless --path game -s res://tests/jinglan_exposure.gd -- v3 photo
godot --headless --path game --fixed-fps 60 -s res://tests/jinglan_valley.gd
godot --headless --path game --fixed-fps 60 -s res://tests/jinglan_teahall.gd
godot --headless --path game --fixed-fps 60 -s res://tests/jinglan.gd -- photo
godot --headless --path game --fixed-fps 60 -s res://tests/jinglan_continuity.gd -- photo foot
godot --headless --path game --fixed-fps 60 -s res://tests/jinglan_continuity.gd -- photo intercity
godot --headless --path game --fixed-fps 60 -s res://tests/surface_travel.gd
```

对照页读取本机 `qa/evidence/jing_photo/` 中的 138 张 PNG。前三轮及更早版本共 96 张，本轮 42 张。该目录由 Git 忽略。当前代码可复拍本轮，历史视角需保留旧图片。单独生成当前亮度数据时，把曝光脚本的参数改为 `-- photo`。

## 下一轮优先级

1. **连续商街。** 让相邻铺面、侧巷和后院形成可步行的转角。用绛京长街的日夜机位检查连续的门面轮廓和屋内纵深。
2. **岩柱与山谷。** 从铁索下看岩层接缝，减少重复的外挑岩块，补有落脚面的岩棚。高速飞行记录每帧耗时，定位问剑崖和梯田的波动。
3. **田野与水岸。** 打破剩余的整圈田埂，加入顺坡泄水口和下游湿痕。转向时让船尾波保留过去的水路。
