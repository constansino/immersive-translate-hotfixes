## 问题

在 Chrome 中启用沉浸式翻译的视频字幕附着能力后，X/Twitter 视频播放器底部进度条无法点击或拖动，seek 行为失效。

## 根因

扩展注入的字幕容器 `.imt-caption-window` 使用了 `pointer-events: auto;`。在 X/Twitter 页面上，该绝对定位层会覆盖播放器控制区，导致点击事件被字幕层拦截。

## 修复思路

- 将 `.imt-caption-window` 调整为 `pointer-events: none;`
- 将 `.imt-captions-text` 和 `.imt-cue` 补充为 `pointer-events: auto;`
- 让字幕空白区域对底层播放器点击透明，同时保留字幕文字本身的交互能力

## 说明

由于本机可见的是已安装扩展的编译产物，且未定位到与当前 `1.26.6` 版本严格对应的公开源码仓库，因此本 PR 采用“补丁脚本 + 文档”的方式沉淀修复方案，避免直接分发扩展原始构建文件。
