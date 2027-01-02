# 热空气折射

打开[实机对照](热空气折射实机对照.html)，半速并排看窑口横缝和爆燃后的亮色竖缝。热流经过时接缝局部弯曲、回正。

## 三种处理

- 空间站与镜岚的 `hearth_heat.gdshader` 按高度读取四个时刻的火力，沿视线分十段累积横向密度梯度，按背景距离调整偏折。炭床整面供热，窑口限制气流，露天热柱随风偏移。
- 布吕梅尔只偏移煤炉内部与灯芯上方的采样，保留铁栅和玻璃高光。以上材质的 `heat_refraction` 默认 1，设为 0 可关闭折射。
- 战斗用 `arsenal_hot_air.gdshader` 复用六个实例。首颗霰弹命中硬表面后热流持续 0.89 秒，爆燃持续 1.38 秒。检查采样中点与终点深度，在镜头附近及屏幕边缘衰减。

## 实测

Godot 4.8，Forward+，1280×720。[旧版](qa/haze_probe0.log)和[新版](qa/haze_finalprobe.log)均关闭抗锯齿，隐藏火焰、火星与灯光。下表为标定墙 16 帧的位移 P95（像素）。

| 场景 | 旧版 | 新版 |
|---|---:|---:|
| 面包窑 | 1.98 | 5.99 |
| 炭烤摊 | 1.85 | 4.03 |
| 火盆近背景 | 2.28 | 4.60 |
| 同一火盆远背景 | 2.42 | 5.88 |

[窑内砖缝](qa/haze_mortar.log)另用 64 帧实拍逐列追踪。两条横缝的纵向摆幅中位数（每列 P90 减 P10）由 0.69、1.36 像素均升至 7.87 像素。[炉火遮挡测试](qa/haze_finalhc.log)有 22,637 个像素变化。[战斗测试](qa/evidence/refraction/combat/guard_gpu.log)每隔两像素取样，命中和爆燃分别有 2,676、5,517 个样点变化。两项测试的前景与外围超阈值计数均为零。

## 复现

在项目根目录用 PowerShell 依次检测标定墙、炉火遮挡、战斗遮挡和已有的两版 `oven.webp`。

```powershell
$gpu = '--path','game','--resolution','1280x720'
godot @gpu --fixed-fps 30 -s res://tests/heat_displacement.gd
godot @gpu --fixed-fps 60 -s res://tests/hearth_check.gd
godot @gpu --fixed-fps 60 -s res://tests/arsenal_fire_review.gd -- refraction guard
godot --headless --path game -s res://tests/oven_seams.gd
```

## 边界与参考

热量未标定真实温度。屏幕采样无法恢复画外或遮挡后的背景。上升形态参考[哈佛纹影实验](https://sciencedemonstrations.fas.harvard.edu/presentations/schlieren-optics)与[火焰背景纹影](https://www.flowvis.org/2025/10/09/luke-freyhof-background-oriented-schlieren/)。深度偏折参考[体积热湍流研究](https://arxiv.org/abs/2603.02048)，未实现完整三维求解器。
