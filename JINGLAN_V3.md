# 镜岚 · 第三轮写实存档

这里保留第三轮测量和截图。后续记录见[第四轮环境记录](JINGLAN_REALISM.md)与[第五轮工艺与使用痕迹](JINGLAN_CRAFT.md)。

[打开同机位对照页](镜岚写实对照.html)　[普通入口](Run_Jinglan.bat)　[第一人称入口](Run_Jinglan_Photo.bat)　[上一轮记录](JINGLAN_PHOTO.md)

**目前仍能一眼认出是游戏画面。** 夜间茶摊、背光门面和木栈道在小幅图里最有实景感。近看时，重复的器皿纹样、硬边和缺少室内纵深仍能暴露模型。最难达到实拍水平的是从空中看山谷、梯田与整座城市。远景里房屋间距、山峰形状和农田边界同时落在一个画面里，重复规律比近处更醒目。

本轮用 12 个场景、18 处近景对照前一轮开发版本。每项都已修改并复拍。下表的等级是对目前剩余差距的目测判断。高表示在整幅画面仍显眼，中表示在局部、特定视角或运动时能看出。没有同机位真实照片、现场测光或盲测数据，不能换算成可信的“实拍还原率”。保留悬山、法阵、巨剑和纸鸢，评估它们在镜头里的材质、重力表现和受光。人物仍用占位模型，不计入本次环境评级。

## 逐项检查

| 项目 | 上轮破绽 | 已完成的改动 | 剩余差距 | 同机位原图 |
| --- | --- | --- | --- | --- |
| 1. 山脊与岩层 | 山峰反复呈尖锥，坡面显得很光滑。 | 拉长山脊、切出冲沟，增加断层、坡脚碎石和中距网格。 | **高**　远山仍是高度场，陡坡的林木偏稀。 | [上轮](qa/evidence/jing_photo/hills_v2.png) / [本轮](qa/evidence/jing_photo/hills_v3.png) |
| 2. 街巷与建筑 | 连续铺面几乎同宽，屋顶连成一条线。 | 分配直脊山墙、挑檐和退台楼，增加竹帘与通风窗。 | **高**　主街仍沿四条直轴展开，店铺缺少室内纵深。 | [上轮](qa/evidence/jing_photo/street_v2.png) / [本轮](qa/evidence/jing_photo/street_v3.png) |
| 3. 梯田与林缘 | 大片金黄条纹盖过地势。 | 田埂、沟渠和成熟度按地块变化，稻穗在田边留空。 | **高**　高空仍能看出环形田块，远处田沟靠材质表现。 | [上轮](qa/evidence/jing_photo/rice_v2.png) / [本轮](qa/evidence/jing_photo/rice_v3.png) |
| 4. 悬山与瀑布 | 平台下方的尖锥重复，瀑布像竖直水柱。 | 保留落脚面，重建三种倾斜岩台，改成多股抛落水帘。 | **高**　还缺上游溪流、落水冲击和体积水雾。 | [上轮](qa/evidence/jing_photo/tower_v2.png) / [本轮](qa/evidence/jing_photo/tower_v3.png) |
| 5. 林冠与地表 | 树根像支架，林下局部空白。 | 加宽根颈，压低侧根，弯曲叶簇，补短草和枯叶。 | **高**　侧看仍能识别叶片贴图，林冠透光随距离变化。 | [上轮](qa/evidence/jing_photo/canopy_v2.png) / [本轮](qa/evidence/jing_photo/canopy_v3.png) |
| 6. 崖壁与索桥 | 岩柱轮廓过于笔直。 | 加入挑檐状岩层、断口和内凹，调整主柱碰撞。 | **中**　部分远景岩层仍有横纹，巨剑保留幻想造型。 | [上轮](qa/evidence/jing_photo/cliff_v2.png) / [本轮](qa/evidence/jing_photo/cliff_v3.png) |
| 7. 木构与灰泥 | 门板、窗纸和墙脚的质感太均匀。 | 补铜环磨痕、灰泥水渍、冲刷和连续的窗纸透光。 | **中**　两侧墙面仍能看出同一种老化方式。 | [上轮](qa/evidence/jing_photo/shop_v2.png) / [本轮](qa/evidence/jing_photo/shop_v3.png) |
| 8. 灯市与街面 | 灯笼像硬壳，石路过于平整。 | 用分层灯骨、纸缝和不同吊绳长度，铺面增加水沟和湿痕。 | **中**　沟槽由着色器表现，街灯间距仍较规则。 | [上轮](qa/evidence/jing_photo/night_v2.png) / [本轮](qa/evidence/jing_photo/night_v3.png) |
| 9. 栈道与码头 | 木板等宽，接缝和钉帽重复。 | 错开板端、宽度和钉位，补铁钉氧化与水溅湿痕。 | **中**　码头仍按相同尺寸分段建造。 | [上轮](qa/evidence/jing_photo/wharf_v2.png) / [本轮](qa/evidence/jing_photo/wharf_v3.png) |
| 10. 桥墩与水面 | 水边颜色过渡单一，倒影随波纹跳变。 | 分开反光法线与水深估算，增加分色吸收、冲刷线和附着物。 | **中**　镜头外的物体仍会退出屏幕空间倒影。 | [上轮](qa/evidence/jing_photo/river_v2.png) / [本轮](qa/evidence/jing_photo/river_v3.png) |
| 11. 暗部与局部光 | 夜间店铺的暗面几乎融成黑块。 | 减轻高反差调色，调整月夜环境光与接触遮蔽。 | **中**　深檐下仍有暗区，曝光没有按真实相机标定。 | [上轮](qa/evidence/jing_photo/storefront_v2.png) / [本轮](qa/evidence/jing_photo/storefront_v3.png) |
| 12. 空气与天光 | 远山、屋脊和悬山容易淹没在同一层雾中。 | 按高度分配薄雾，收敛晨雾和晚照高光。 | **中**　远雾仍含朝向镜头的面片，缺少完整气象模拟。 | [上轮](qa/evidence/jing_photo/mist_v2.png) / [本轮](qa/evidence/jing_photo/mist_v3.png) |

### 现场感最容易暴露的三个位置

1. **沿绛京长街进城，再回头看两排铺面。** 灯笼已能看到纸骨和缝线。门面有三类轮廓，但正街仍宽，檐下缺少店内陈设和纵深。下一步先把相邻的几间店做成有内部空间、转角和院落的独立建筑，检验连续步行的效果。
2. **御剑斜穿问剑崖，看近处剪影和对岸山体。** 独立岩柱有局部悬挑，普通山体在陡坡处仍有圆滑外缘。下一步用不规则岩壁网格补高差最大的山段，逐个检查山脚、坡面植物和碰撞。地貌侵蚀目前用程序近似。
3. **在青窑埠沿水边横向移动。** 水线污迹、天光和水深已有分层。屏幕外的栈桥仍不能稳定倒映，极近处灯笼、菜品和陶瓷仍有统一的轮廓和纹样。下一步可对主要河湾测试平面反射，并优先替换会反复经过的摊位。

| 绛京街面 · 上轮 | 同机位 · 本轮 |
| --- | --- |
| ![以前的长街](qa/evidence/jing_photo/street_v2.png) | ![现在的长街](qa/evidence/jing_photo/street_v3.png) |
| ![以前的山谷](qa/evidence/jing_photo/hills_v2.png) | ![现在的山谷](qa/evidence/jing_photo/hills_v3.png) |
| ![以前的夜间铺面](qa/evidence/jing_photo/storefront_v2.png) | ![现在的夜间铺面](qa/evidence/jing_photo/storefront_v3.png) |

## 曝光和色彩

使用 [jinglan_exposure.gd](game/tests/jinglan_exposure.gd) 对每张 PNG 作隔行交错采样。按 8 位显示值计算近似亮度 `(54R + 183G + 19B + 128) >> 8`。暗部列计算亮度低于 9 的采样比例，亮部列计算任一通道为 255 的比例。比例小于 0.005% 按 0.00% 显示。这两个数字只用于定位丢失层次的区域。相机位置、视角和时辰固定，树木、楼面、人物位置和水波可能发生变化，差值反映整幅画面的变化。

| 机位 | 上轮暗部 | 本轮暗部 | 上轮亮部 | 本轮亮部 |
| --- | ---: | ---: | ---: | ---: |
| 长街夜间铺面 | 39.64% | 13.28% | 0.12% | 0.00% |
| 青窑埠夜间茶摊 | 21.64% | 11.95% | 0.03% | 0.00% |
| 夜间灯市 | 15.03% | 4.43% | 0.28% | 0.00% |
| 林下盘根 | 33.01% | 0.00% | 0.00% | 0.00% |
| 绛京晚照 | 0.00% | 0.00% | 1.78% | 0.01% |

主光、环境光与雾按时辰和相机位置调整。夜市亮度中位数从 42 变到 44，暗面的细节保留得更多。午后石板比之前深，减弱了整条街反光发白的现象。日间林下仍有光线偏均匀的区域。

## 渲染成本和通行

Godot 4.8 Forward+，Vulkan，NVIDIA GeForce RTX 5070 Ti Laptop GPU，1600 × 900。每处预热 17 帧后读取 31 帧主视口 GPU 耗时的中位数，单位为毫秒。上轮取上一份报告的最终复测，本轮列出两次完整采集。期间另一次采集因窗口失焦切换到角色相机而中止使用，现已隔离自动拍摄的焦点逻辑，并在拍摄和计时期间检查相机状态。运行负载会波动，数据没有覆盖 CPU、首次编译和高速移动中的区块生成。

| 场景 | 上轮 | 本轮第一次 | 本轮复测 |
| --- | ---: | ---: | ---: |
| 青窑埠 | 4.50 | 4.90 | 5.00 |
| 水市栈道 | 4.53 | 4.93 | 5.08 |
| 五孔桥 | 3.89 | 4.12 | 4.26 |
| 绛京南门 | 3.71 | 3.87 | 4.67 |
| 绛京长街 | 4.05 | 4.27 | 4.34 |
| 太虚宫 | 3.60 | 3.88 | 3.99 |
| 绛京晚照 | 4.16 | 4.49 | 4.61 |
| 夜间灯市 | 4.24 | 4.41 | 4.53 |
| 晨雾悬山 | 3.90 | 4.14 | 4.23 |
| 问剑崖 | 3.95 | 4.61 | 4.71 |
| 山谷远眺 | 6.25 | 6.55 | 6.61 |
| 金穗梯田 | 4.66 | 6.01 | 5.84 |
| **机位中位数** | 4.11 | 4.45 | 4.64 |

山谷远眺最费时，梯田的增幅也明显。按中位数计算，本轮较上轮多用约 0.34 至 0.53 毫秒的主视口 GPU 时间。长街机位的绘制调用从上轮 2,348 次增到约 2,580 次。额外房屋变体、草丛和中距地形要付出批次或三角形成本。复测时应继续关注实际飞行的帧时间波动。

- 普通入口、第一人称入口和旧画面开关通过回归。覆盖门楼、台阶、桥洞、登船、骑马、御剑、地图标记和区块回收。
- 道路端点可达 961/961。实际连续输入抽测了去浮鹤院的 1,589 米步行、去落梅庄的 1,781 米御剑和去澄江府的 22,897 米御剑。跨城移动原点 39 次，落地恢复步行。没有遍历验证每条路的障碍物。
- 三颗星球间的六个方向均已重新实测。早期一次运行里 Vesper 的独立脚本编译报错，末次复查确认六次落地且无脚本错误。本轮未修改 Vesper 或空间站代码。

## 当时使用的命令

以下命令针对第三轮代码。用当前代码会拍摄当前环境。

在工程根目录运行下面的命令。普通入口和第一人称入口共用本轮环境。按 V 切换步行视角，按 N 切换时辰，数字键只设置地图标记。测试脚本支持 `-- photo only=cliff,hills,rice` 等机位筛选。

```sh
godot --headless --path game --import
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo details
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo timing
godot --headless --path game -s res://tests/jinglan_exposure.gd -- photo
godot --headless --path game --fixed-fps 60 -s res://tests/jinglan.gd -- photo
godot --headless --path game --fixed-fps 60 -s res://tests/jinglan_continuity.gd -- photo intercity
godot --headless --path game --fixed-fps 60 -s res://tests/surface_travel.gd
```

本机对照页用到 `qa/evidence/jing_photo/` 里的 96 张截图。30 张 `*_v2.png` 是本轮开始前存档，30 张 `*_v3.png` 来自本轮引擎，另外 36 张用于更早的三个版本。该目录由 Git 忽略，重新检出后当前脚本只能复拍当前代码的画面。保留上轮存档时，可给曝光脚本传入 `-- v2 photo` 比较。林下机位 `stump` 保留原坐标，地形与植物分布变化后原来的树桩已移出画面。
