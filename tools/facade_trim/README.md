# 维斯珀与布吕梅尔的近景外墙

打开 `qa/evidence/facade_trim/index.html` 查看 17 组同机位实机图。按住空格看改前，用左右方向键换机位，按 Z 放大。页面源文件在本目录，和截图目录中的副本一致。

| 机位 | 检查重点 |
| --- | --- |
| reactor、kiln | 窗间砖柱、过梁、层间压顶和排水管，砖缝跨窗格和楼层连续 |
| arch、terraces | 17 块拱石沿弧排列，拱顶石外挑，横档与玻璃背板无重复 |
| soffit、jamb、ledge、mullion、glazing | 酒店托座、办公室折边、住宅和幕墙的侧面厚度，以及远景 |
| brume_rail、brume_return、brume_stone、brume_sill | 窗洞内侧、窗台下的斜托座、石贝壳、镂空铁环、扶手回墙和花箱 |
| brume_brick、brume_underside | 木窗板、铰链、红砖窗拱及店铺上沿 |
| brume_arch、brume_iron | 独立双联凸窗的圆拱分块、窗台和竖框 |

## 运行时

- 维斯珀的 `facade_trim.gd` 随 `window_profiles.gd` 烘进七套可复用的窗格网格。立面以米为单位连续采样已有的红砖、层状混凝土和金属材质。窗洞内沿、檐底和玻璃交界处结合材质遮蔽与窗光近似，附加几何沿用关闭动态投影的设置。
- 布吕梅尔的 `bay_relief.gd` 用街区生成器的房屋轮廓、楼层和列距放置四套窗型。上层从离地 4 米处开始。浅石楼的栏杆从墙面向外伸出约 37 厘米，石台再向外伸约 7 厘米。带窗板和花箱的开间跟随原图位置。突出的双联窗用 `streets.gd` 单独处理。
- 近处实例按街区和窗型合批。两地普通窗格在 25 米内保留完整深度，维斯珀到 38 米、布吕梅尔到 37 米逐渐收回，由原有立面材质接管。生成半径为 46 米，方便相机移动。砖粒、石头细纹与部分浮雕依靠贴图表现。新细节不增加玩家碰撞。

## 复测

在项目根目录依次执行，每次等待上一个 Godot 进程退出。两组画面使用相同的镜头表和固定种子。截图脚本的 `tag` 只指定写入目录，保留改前图时请使用 `tag=after`。

```powershell
godot --headless --path game --script res://tests/vesper_envelopes.gd
godot --headless --path game --script res://tests/vesper_access.gd
godot --headless --path game --script res://tests/town_facades.gd
godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --audio-driver Dummy --script res://tests/vesper_trim.gd -- review tag=after
godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --audio-driver Dummy --script res://tests/brumere_trim.gd -- review tag=after
```

维斯珀每个机位预热 22 帧后记录 24 帧的视口 GPU 时间。布吕梅尔只记录可见绘制调用数。静态截图不反映整段游戏的帧率、移动加载或不同设备上的表现。
