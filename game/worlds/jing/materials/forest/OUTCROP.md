# 岩壁几何高度

[Poly Haven · Rock Face](https://polyhaven.com/a/rock_face) 的 `rock_face_disp_1k.jpg`，1024 × 1024，[CC0](https://polyhaven.com/license)。从[官方清单](https://api.polyhaven.com/files/rock_face)选择 Displacement 的 1k JPG，下载后核验原始文件 MD5 为 `d62dbfc8ac05ec72c2b66f862028c03c`。

岩壁与浮岛的主材质复用已有同组的 2K 颜色、法线与粗糙度贴图。新高度图作为线性数据导入，使用多级纹理。岩面以米为单位投影，置换参与阴影绘制。扫描的灰阶描述相对起伏，实际振幅按镜岚的弯折和岩层尺度确定。

## 近景断口和层理

[Poly Haven · Marble Cliff 03](https://polyhaven.com/a/marble_cliff_03) 的 2048 × 2048 原始 JPG，使用 [CC0](https://polyhaven.com/license)。从[官方清单](https://api.polyhaven.com/files/marble_cliff_03)选取四个通道，文件名中的 `nor_gl` 表示 OpenGL 切线空间法线。只有颜色按 sRGB 解码。高度、法线、明暗遮蔽与粗糙度共享相同的倾斜投影。

| 文件 | MD5 |
| --- | --- |
| marble_cliff_03_diff_2k.jpg | `3cbe8619112065b98260c3507e77bf28` |
| marble_cliff_03_nor_gl_2k.jpg | `e991fc38fdc039cf646da0846c781162` |
| marble_cliff_03_disp_2k.jpg | `d4a6410d30b90db6f0a5f0b894131398` |
| marble_cliff_03_arm_2k.jpg | `4d4d29385e4c9e28dacfa93aa0eed227` |
