# 镜岚 · 仙境实机对照

[地点对照页](镜岚仙境实机对照.html) · [30 秒无声实机短片](qa/evidence/jing_sanctums/jinglan.mp4)

沿用布吕梅尔的流程，先用游戏内相机记录现状，再根据原图生成四幅美术参考。场景内的几何、材质、挂点和光源均在 Godot 内实现。生成图只用于对照。角色沿用原模型。

| 地点 | 美术参考 | 同机位实机 | 补拍 |
|---|---|---|---|
| 太虚宫山门 | [生成图](qa/evidence/jing_sanctums/reference/gate.png) | [改前](qa/evidence/jing_sanctums/before/gate.png) · [改后](qa/evidence/jing_sanctums/after/gate.png) | [匾额与透雕](qa/evidence/jing_sanctums/after/eave.png) · [塔檐与星仪](qa/evidence/jing_sanctums/after/wind.png) |
| 太虚宫悬岛 | [生成图](qa/evidence/jing_sanctums/reference/islands.png) | [改前](qa/evidence/jing_sanctums/before/islands.png) · [改后](qa/evidence/jing_sanctums/after/islands.png) | [桥下托梁](qa/evidence/jing_sanctums/after/bridge.png) · [黄昏云海](qa/evidence/jing_sanctums/after/sunset.png) |
| 问剑崖 | [生成图](qa/evidence/jing_sanctums/reference/sword.png) | [改前](qa/evidence/jing_sanctums/before/sword.png) · [改后](qa/evidence/jing_sanctums/after/sword.png) | [正面](qa/evidence/jing_sanctums/after/sword_gate.png) · [龙首和玉璧](qa/evidence/jing_sanctums/after/guard.png) |
| 千愿古树 | [生成图](qa/evidence/jing_sanctums/reference/wishes.png) | [改前](qa/evidence/jing_sanctums/before/wishes.png) · [改后](qa/evidence/jing_sanctums/after/wishes.png) | [绳结与题字](qa/evidence/jing_sanctums/after/rope.png) · [日照斜枝](qa/evidence/jing_sanctums/after/blossom.png) |

## 从参考图到游戏

- 太虚宫把匾额放到原门梁正反两面，沿用题刻字库。卷云透雕、柱脚铜套、格栅灯罩与两幅青莲幡置于通路之外。八枚卦符和罗盘指针嵌在石盘内。三塔共用檐铃和灯具，两组星仪按不同尺寸安装。
- 两座桥保留原标高和通行宽度，补齐桥下叠梁、吊链、灯幡和两侧石庭。七处落瀑用一批 224 个雾丝实例。高画质另有两块跟随天色和气流的局部云层，分别在桥面下方和后殿以外。
- 问剑崖的双龙剑格、镂空玉璧、锁柱与八角台基在多个角度都能看出厚度。原有祭道保留。锚柱和台基参与碰撞，空中的龙须、纹饰和链节没有逐件设置碰撞。
- 千愿古树两档共用盘根轮廓和六根木桩，挂有 14 组题字，保留六盏局部灯。低枝用独立花瓣，高处花簇仍混合带透明裁切的图集，普通档降低高处花枝密度。碑顶玉环也会出现在复用同一碑体的地点。

## 实测与边界

在 RTX 5070 Ti Laptop GPU 上以 Vulkan Forward+、1600 × 900 和固定 30 Hz 仿真运行。两档各拍 36 个视角，其中 24 个有对应的改前高画质实拍，另外 12 个专看新细节。同机位保持相同镜头、视野和时段，风、飞鸟、烟雾及行人相位可能有差异。

每处取 31 帧 GPU 时间的中位数，再对 24 个相同机位取中位数。首轮全景复测从约 10.71 ms 变为 11.59 ms。树下黄昏是该轮开销最高的视角，约 25.66 ms。这个数字不包含首次加载时长，也不能代替自由移动时的帧率。普通档古树补齐挂件后，两档又各重拍了 8 个树下视角。

- [改前计时](qa/jingarts_pre.log) · [高画质](qa/jingarts_after.log) · [普通画质首轮](qa/jingarts_base.log) · [古树高画质复测](qa/jingarts_treeHigh.log) · [古树普通画质复测](qa/jingarts_treeBase.log)
- 山门通路、灯具与昼夜响应，悬桥桥面 198 个测点，问剑崖祭道 44 个测点、八向台基，古树挂点、根系与卸载重载，以及植被、街道碰撞和风场共七组检查通过。两档在离树心 5.23 米处均有 43 条射线命中树根，共测 48 条，保留根间空隙。

## 复现

在项目根目录运行。下列命令假定 Godot 4.8 和 FFmpeg 已在命令行路径中。成品模型位于 `game/worlds/jing/materials`，仅修改建模来源后需要重新生成。图片、实测日志和短片保存在项目已忽略的 `qa` 目录，分享对照页时需保留对应文件夹。

```powershell
godot --headless --path game -s res://tests/bake_taixu.gd
godot --headless --path game -s res://tests/bake_cloud_walk.gd
foreach ($check in 'jing_taixu','jing_cloud_walk','jing_sword','jing_vow','jinglan_sanctuary','jing_street_solids','planet_air_motion') {
    godot --headless --path game --fixed-fps 60 -s "res://tests/$check.gd"
}
godot --path game --windowed --resolution 1600x900 --disable-vsync --audio-driver Dummy --fixed-fps 30 -s res://tests/jing_sanctums.gd -- photo quality=high after
godot --path game --windowed --resolution 1600x900 --disable-vsync --audio-driver Dummy --fixed-fps 30 -s res://tests/jing_sanctums.gd -- base after
godot --path game --windowed --resolution 1600x900 --disable-vsync --audio-driver Dummy --fixed-fps 30 -s res://tests/jing_sanctums_film.gd -- photo quality=high
ffmpeg -f mjpeg -framerate 30 -i qa/evidence/jing_sanctums/rushes.mjpeg -c:v libx264 -pix_fmt yuv420p -crf 16 -movflags +faststart -an qa/evidence/jing_sanctums/jinglan.mp4
```
