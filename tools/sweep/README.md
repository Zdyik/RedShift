# REDSHIFT 巡检复跑

[分类清单](complete.md) · [本地相册](../../qa/evidence/sweep/index.html) · [本轮新增原始记录](findings.tsv)

游戏改动集中在维斯珀。窗台出挑标称 10.2 到 15.5 厘米，窗面与外皮相差 10.5 到 18.9 厘米。控制了窗框的外缘轮廓，保留玻璃后方的明暗、遮挡与窗洞侧壁。灯槽只让中心透镜和局部周边发光。街区号单独传入，避免做旧程度影响配色。Glass Market、Zenith 的部分商业层约 30 秒一轮，Afterglow 约 18 秒。其余区域保留常亮配色。

光源布置参考 CDPR 讨论的霓虹、标牌、交通灯和周围受光的关系。[夜之城灯光访谈](https://www.nvidia.com/en-us/geforce/news/cyberpunk-2077-ray-tracing-overdrive-mode-interview/)
本项目用材质模拟窗内漫反射与侧壁染色，未引入路径追踪或新增逐窗灯光。全局泛光设置保持原样，局部控制亮度和远距滤波。[Godot 环境与辉光文档](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html)

## 复跑顺序

从项目根目录运行。以下命令使用 Godot 4.8 的控制台可执行文件。一次仅启动一个调试窗口，退出后再运行下一项。复跑会替换相应目录中同名的本地截图。若要对照不同版本，请先保存上一批图。使用 Forward+，录制按固定时间步推进，不能作为帧率测试。

```powershell
godot --headless --path game --script res://tests/vesper_envelopes.gd
godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --audio-driver Dummy --script res://tests/vesper_neon.gd -- review edges tag=after
godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --audio-driver Dummy --script res://tests/audit_vesper.gd -- review
godot --path game --resolution 1280x720 --fixed-fps 30 --disable-vsync --audio-driver Dummy --script res://tests/audit_jing.gd
godot --path game --resolution 1280x720 --fixed-fps 60 --disable-vsync --audio-driver Dummy --script res://tests/audit_brumere.gd
godot --path game --resolution 1280x720 --fixed-fps 60 --disable-vsync --audio-driver Dummy --script res://tests/audit_station.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 *> qa/evidence/sweep/station.log
godot --path game --resolution 1280x720 --fixed-fps 24 --disable-vsync --audio-driver Dummy --script res://tests/vesper_neon_cycle.gd -- review
ffmpeg -framerate 24 -i qa/evidence/sweep/cycle/%04d.jpg -frames:v 432 -c:v libx264 -crf 15 -preset veryfast -pix_fmt yuv420p -movflags +faststart -an qa/evidence/sweep/afterglow.mp4
python tools/sweep/build.py
```

- 空间站含飞船。附加 `resume=1` 跳过已有截图，或 `only=D0_jobs,R6_tower_35` 仅复测特定机位。单项测试请另存日志。完整的 station.log 用于核对各层数量。
- 镜岚也支持 `-- only=pass_ring,village_farm_beds`。镜岚按 3 个主城、专项实景、6 种基础村型与全图 26 种非主城组合取景。全量聚落点见 jing_sites.tsv。
- 分类页由 Python 标准库离线生成。构建时核对站点两面、地标逐层、房型、镜岚组合、布吕梅尔站点和证据文件。保留上轮 qa/evidence/relief2 及关联目录。两张缩略拼图 vesper_compare.jpg 与 neon_shift.jpg 是本轮输出的静态参考，最新单帧对照直接读取 neon_after 和 relief2/after。
- 布吕梅尔本机日志在完成后包含 OpVectorExtractDynamic is not supported yet. 提示。135 张保存成功，未确认提示影响哪一处材质。相机有遮挡时应结合另一面和补拍图判断。
