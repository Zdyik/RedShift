# 镜岚窗景复查

打开 [12 组实机对照](../../qa/evidence/jing_trim/index.html#porcelain) 可用左右键切换、按住空格看改前、按 Z 放大。另有 [横移录像](../../qa/evidence/jing_trim/windows.mp4)，先看二楼青花瓶，再看一楼青瓷盆栽。录像为 192 帧、30 fps 的无声实机采样。截图与录像在本机 QA 目录，仓库默认忽略。

## 结构和范围

- `game/worlds/jing/architecture.gd` 用原楼层、柱距和朝向记录最近一档的窗位。跳过正门和封闭山墙。可进入的茶馆仅在原本封闭的二层使用新窗，首层保持原有开孔。沿街、码头、山崖和岛上的建筑复用同一套窗格。
- `window_layout.gdshaderinc` 让墙面、窗扇、窗台陈设用同一栋房屋的方向和开间编号选样，修正墨色木窗下两行的开窗分布。原图集保留，着色器对窗前旧器物所在的区域一起替换色彩、发光和凹凸信息。
- `casements.gd` 和配套着色器把粉墙、窗楣、窗扇、窗棂、滴水边和窗台托座合批。柱边收口与墙面同图定位。雕花窗后面保留窗纸，窗后房间使用随视线变化的室内投影。细节在约 21–32 米间过渡到原有远景立面。合批以建筑组为单位，筛选半径 41 米，每移动约 2 米更新一次附近窗位。
- `window_stock.gd` 使用街市陶器的旋制方法制作带圈足、瓶口和内壁的青花瓶与青瓷盆，另外制作分枝叶片和三册带线缝的书。在选定窗位摆放，避开卷帘。这些装饰不增加碰撞或可拾取物。更远处的室内陈设仍有贴图细节。
- `architecture_detail.gd` 负责店铺二层的回廊，包括缩进楼层的转角回栏。

## 本机记录

同一台 RTX 5070 Ti Laptop，1600 × 900，每机位预热 22 帧后从 24 帧取中间样本。两次不带录像的 12 机位取中位数，视口 GPU 耗时从约 5.81 毫秒到 6.01 毫秒，每机位多 1–2 次绘制。机位间有波动，例如挑檐从 5.42 到 7.24 毫秒。单次静态记录不能代表实际游玩帧率。

## 复测

在项目根目录逐行运行，每个实例退出后再开始下一项。截图脚本的 `tag` 仅决定写入目录。要保留旧版实机图，请使用 `tag=after`。末尾加 `track` 时会额外输出两段横移的逐帧 JPG，单独测时请省略它。

```powershell
godot --headless --path game --script res://tests/town_facades.gd
godot --headless --path game --script res://tests/jinglan_artisan.gd
godot --headless --path game --script res://tests/jinglan_wear.gd
godot --headless --path game --fixed-fps 60 --script res://tests/jinglan_teahall.gd -- photo
godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --audio-driver Dummy --script res://tests/jing_trim.gd -- photo tag=after track
ffmpeg -framerate 30 -i qa/evidence/jing_trim/after/track/porcelain_%03d.jpg -framerate 30 -i qa/evidence/jing_trim/after/track/planter_%03d.jpg -filter_complex "[0:v][1:v]concat=n=2:v=1:a=0,format=yuv420p[out]" -map "[out]" -c:v libx264 -crf 16 -an -movflags +faststart qa/evidence/jing_trim/windows.mp4
```
