# Immersive Translate Hotfixes

这个仓库用于沉淀本机可复用的沉浸式翻译热修复脚本，而不是分发扩展原始编译产物。

## 当前补丁

### X/Twitter 视频进度条无法点击

- 受影响扩展：沉浸式翻译 Chrome 扩展
- 扩展 ID：`bpoadfkcbjbfhfodiogcnhhhpibjhbnh`
- 本次定位版本：`1.26.6`
- 现象：打开视频字幕附着能力后，X/Twitter 视频底部进度条区域无法点击和拖动

## 根因

沉浸式翻译会向页面注入字幕附着层 `attach_subtitle.css`。其中 `.imt-caption-window` 是覆盖在视频上的绝对定位容器，原本启用了 `pointer-events: auto;`。在 X/Twitter 上，这个容器会落在播放器底部控制区上方，导致点击事件被字幕层截获，进度条无法正常 seek。

## 修复思路

- 将 `.imt-caption-window` 改为 `pointer-events: none;`，让空白遮罩区域不再拦截点击
- 将 `.imt-captions-text` 和 `.imt-cue` 明确设为 `pointer-events: auto;`
- 保留字幕文本自身的交互能力，尽量减少副作用

## 使用方式

1. 运行补丁脚本：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch-twitter-video-progress.ps1
```

2. 强制重启 Chrome：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\restart-chrome.ps1
```

## 风险说明

- 这是对本机已安装扩展编译文件的热修复，不会自动跟随后续扩展升级
- 扩展升级后，如果目标文件被覆盖，需要重新执行补丁
- 由于保留了字幕文本节点的交互，字幕拖拽行为可能会更依赖文字区域，而不是整块空白区域

