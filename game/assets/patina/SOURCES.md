# 四地材质图鉴

[查看图鉴](../../../四地材质图鉴.html)　·　[打包好的 144 张 PNG](../../../qa/patina/REDSHIFT-144.zip)　·　[逐图索引](../../../qa/patina/tiles.csv)　·　[完整提示词](../../../tools/patina/PROMPTS.md)

内置 ImageGen 生成 16 张原创九宫格，每张包含九幅独立图样。每格按从左到右、从上到下编号 0 至 8。每幅独立贴图为 384 × 384，供游戏使用的图集合计 16 张，每张 1152 × 1152。未把同一张图的缩放、重复铺贴或着色差异另计。适合小件、设备面板、橱窗后景和材质混合。占满屏幕的大件近看仍受单格分辨率限制。美术按虚构世界生成，未使用实物测量数据。

| 地图 | 图集 0 | 图集 1 | 图集 2 | 图集 3 |
|---|---|---|---|---|
| 维斯珀 vesper | 冷凝机组 | 夹层工坊 | 滚动卷帘 | 花槽叶丛 |
| 空间站与飞船 relay | 货品包装 | 维修图牌 | 织物、皮革与装帧 | 建筑、台面与铺地石材 |
| 镜岚 jing | 瓦当、木雕与铜座 | 摊位纸包 | 桌布、竹藤麻编 | 桥面、水渠与石阶 |
| 布雾星 brume | 房间与作坊 | 店面釉砖 | 站台与街道石材 | 篷布、门帘和旧金属 |

图集启用 mipmap 和 BPTC，16 个导入文件合计约 27.0 MiB。单个场景按需要取用，运行时无需读取散图。共用的 [patina.gdshaderinc](../../shaders/patina.gdshaderinc) 在每个细节层级限制取样边界。单幅图案夹紧边沿，表面材料镜向铺设。几何体上的纹样与物体一起移动。橱窗内景以有限深度的背墙表现，不能逐件绕行。全城会复用同一类装饰。

## 复查与维护

- 原稿在项目本机 `qa/patina/source`。确认持有原稿后，从根目录运行 `pwsh -File tools/patina/pack.ps1` 可更新图集及独立图。脚本核对原稿尺寸、独立文件数量与哈希。重新生图后需人工复核分格、方向与内容。
- `game/assets/patina` 及导入文件参与项目构建。原始图、分格图、实拍及下载包位于本机 qa 下，遵循项目已有忽略规则。复制图鉴到其他机器时请带上 qa 及相关旧照片。
- [导入与网格测试](../../../qa/vesper/photo/pat-mesh.log)检查图集尺寸，另有[机舱图牌定位与室内实拍](../../../qa/patina/relay_close.log)、[镜岚复拍](../../../qa/patina/jing.log)、[布雾星复拍](../../../qa/patina/brume.log)、[空间站街区](../../../qa/patina/relay.log)、[空间站室内](../../../qa/patina/relay_items.log)、[维斯珀街拍及性能](../../../VESPER_PHOTO.md)。测试包含重点机位抽查，未逐一遍历所有建筑。
- 独立图索引中的 `file` 对应 `qa/patina/tiles` 下的文件，`atlas` 和 `cell` 指向游戏中使用的图集及格号。

```powershell
godot --headless --path game --import
godot --headless --path game --script res://tests/environment_finishes.gd
godot --path game --resolution 1600x900 --disable-vsync --fixed-fps 30 --audio-driver Dummy --script res://tests/vesper_optics.gd -- review patina
godot --path game --resolution 1600x900 --disable-vsync --fixed-fps 30 --audio-driver Dummy --script res://tests/vesper_optics.gd -- review patina_close
godot --path game --resolution 1600x900 --disable-vsync --fixed-fps 30 --audio-driver Dummy --script res://tests/jinglan_photo.gd -- photo all_views patina only=knocker,tiled_eave,gate,street,teahall,river,tea_table,planks,censer,shop,steps,teahouse,lantern,fish,wharf,landing,gutter,bulk,pennant,awning,drygoods
godot --path game --resolution 1600x900 --disable-vsync --fixed-fps 30 --audio-driver Dummy --script res://tests/brumere_contact.gd -- patina
godot --path game --resolution 1600x960 --disable-vsync --fixed-fps 60 --audio-driver Dummy --script res://tests/ch01_surfaces.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 capture_set=patina detail=1
godot --path game --resolution 1600x960 --disable-vsync --fixed-fps 60 --audio-driver Dummy --script res://tests/ch01_wear.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 capture_set=patina_items inspect_wear=1
godot --path game --resolution 1600x960 --disable-vsync --fixed-fps 60 --audio-driver Dummy --script res://tests/ch01_patina.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1
```
