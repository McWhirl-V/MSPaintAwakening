# untitled - Paint (Awakening)

一个用 **Godot 4.3 / 4.4** 制作的 Windows 98 / XP 复古画板元艺术（Meta-Art）自动演出工程。零外部图片、音频或字体依赖，全部 UI、像素绘制、物理演出、着色器与复古音效均为 100% 实时程序化生成。

## 快速运行
1. 解压本文件夹。
2. 打开 **Godot 4.3 或 4.4**，点击 **导入 (Import)**，选择本目录中的 `project.godot`。
3. 点击右上角运行按钮（或按 `F5`），演出即自动开始。

## 一键录制演示视频 & 导出直接可运行版本
本工程内置了 `export_presets.cfg` 与 `record_and_export.sh`，在终端进入工程目录即可执行：

```bash
chmod +x record_and_export.sh

# 1. 录制 60fps 完整演示视频（自动调用 Godot Movie Maker，若装有 ffmpeg 会自动转成推特直传的 build/demo.mp4）
./record_and_export.sh record

# 2. 导出 macOS 直接可运行版本（需在 Godot 中已安装 Export Templates）
./record_and_export.sh export-mac

# 3. 导出 Windows 直接可运行 .exe 版本
./record_and_export.sh export-win
```

## 上传到 GitHub（含附带的 Skill）
工程目录内已包含可复用的 `skills/godot-meta-art-paint/SKILL.md`。在本地终端运行：

```bash
git init -b main
git add .
git commit -m "feat: add MS Paint Awakening Godot 4 meta-art project and skill"
git remote add origin https://github.com/<你的用户名>/<你的仓库名>.git
git push -u origin main
```

## 播放控制热键
- **`R`**：从头重播完整演出
- **`Space`**：暂停 / 继续
- **`C`**：开关复古 CRT 扫描线滤镜
- **`Esc`**：恢复显示系统鼠标

## License

MIT License. See [LICENSE](LICENSE).
