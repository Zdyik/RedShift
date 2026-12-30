# 四张地图的固定表面

[四地实录](../../../全地图材质对照.html)收录 18 组同机位实机图。新图由游戏主视口直接拍摄。各地图旧档取自不同阶段，画面还会受其他同期改动、天气和交通影响。

本目录来自内置 ImageGen 的 26 张原创图。19 张连续表面与 7 张四格画稿共提供 47 个图样。输入要求不出现文字或招牌。图样模拟的是真实材料外观，未经实物标定，不应当作测量得到的 PBR 数据。已有模型仍负责遮挡，游戏原有的法线、粗糙度、接触、雨水和照明层继续参与着色。窗内照片只用于无需交互的背景陈设。

| 贴图 | 内容与用途 |
|---|---|
| `relay_0…3` | 空间站与飞船的白色搪漆、烟熏胡桃木、橡胶地材和钛合金 |
| `jing_0…3` | 镜岚的杉木、石灰墙、烧制青瓦和旧铜 |
| `brume_0…3` | 布雾星的石灰抹面、砂岩、漆木和皮革 |
| `vesper_0…3` | 维斯珀的冷色烤漆、风化混凝土、拉丝金属和旧座面 |
| `canopy`、`luminaire`、`ceramic` | 雨棚表面残留、透光罩、碎贝壳磨石。雨棚取灰度数据，其余两张按颜色采样 |
| `carving` | 两行两列的波浪、远山、飞鹤、百合嵌饰 |
| `cabinets` | 12 种橱窗后墙，按行业搭配。机械铺、药房、餐馆、酒吧、花店等可以在其他街道再次出现 |
| `windows` | 前两行是 8 种塔楼内景，末行是 4 种机房、风道和管线 |

[原始生成提示词](../../../tools/finishes/PROMPTS.md)按文件名排列。原稿在本机 `qa/finishes/stock`，由项目的 qa 忽略规则排除。游戏只读取本目录的 22 张运行时 PNG 和相应导入配置。两张 4 × 3 图集为 2048 × 1536，每格 512 像素见方，其余均为 1024 × 1024。已开启 mipmap 与 BPTC，导入文件合计约 34.7 MiB，实际显存占用随场景与设备而变。

## 复核

从项目根目录运行。仅在原稿齐全且需要重建运行时贴图时执行第一行。重新生成的四格图可能有不同的分界位置，请先核对裁切范围。

```powershell
pwsh -File tools/finishes/pack.ps1
godot --headless --path game --import
godot --headless --path game --script res://tests/environment_finishes.gd
```

[网格检查](../../../qa/vesper/photo/fin-mesh.log)涵盖 22 张贴图的尺寸、橱窗分配表、锅柄、蒸汽管、龙头和炉塔三个细节等级的三角面朝向。维斯珀的[验收记录](../../../VESPER_PHOTO.md)另有固定机位检测、步行与冲刺数据。

其余地图复拍命令如下。每组写入独立目录，保留旧版照片。第一章复拍的输出目录在 `qa/evidence/surfaces` 下，镜岚和布雾星的在 `qa/finishes` 下。

```powershell
godot --path game --resolution 1600x960 --fixed-fps 60 --disable-vsync --audio-driver Dummy --script res://tests/ch01_surfaces.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 capture_set=finishes
godot --path game --resolution 1600x960 --fixed-fps 60 --disable-vsync --audio-driver Dummy --script res://tests/ch01_wear.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 capture_set=finish_items inspect_wear=1
godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --audio-driver Dummy --script res://tests/jinglan_photo.gd -- photo all_views finishes only=knocker,tiled_eave,gate,street,teahall,river,tea_table,planks,censer,shop,steps,teahouse,lantern
godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --audio-driver Dummy --script res://tests/brumere_contact.gd -- finishes
```
