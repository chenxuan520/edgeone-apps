# edgeone-apps

纯前端效率工具聚合与自动同步仓库，将 GitHub 上常用的绘图、Markdown 排版、Prompt 管理与 MBTI 测评工具统一部署到腾讯云 EdgeOne Makers 中国大陆节点（免费自动 HTTPS + 国内 CDN）。

## 线上站点

### 1. 聚合工具大厅（EdgeOne 项目 `apps`）：<https://apps.androidftp.top/>

| 路径 | 工具 | 上游仓库 |
| --- | --- | --- |
| `/` | 工具大厅首页 | 本仓库 `portal/` |
| `/md/` | Modern MD Editor（Markdown 社交排版器） | [chenxuan520/mdeditor](https://github.com/chenxuan520/mdeditor) |
| `/drawio/` | Draw.io（WebDAV 定制版） | [chenxuan520/drawio](https://github.com/chenxuan520/drawio) |
| `/mbti/` | MBTI 性格测评 | [chenxuan520/mbti](https://github.com/chenxuan520/mbti) |
| `/prompt/` | LLM Prompt 卡片库 | [chenxuan520/llm_prompt](https://github.com/chenxuan520/llm_prompt) |
| `/mind/` | KitMind 思维导图（WebDAV + 暗黑模式） | [gitee: chenxuan520/kitmind](https://gitee.com/chenxuan520/kitmind) |
| `/ps/` | miniPaint 在线 PS（v4.14.2） | [viliusle/miniPaint](https://github.com/viliusle/miniPaint/tree/v4.14.2) |

### 2. 中文 + LaTeX 版 Excalidraw 独立站（EdgeOne 项目 `excalidraw`）：<https://draw.androidftp.top/>

- 上游仓库：[chenxuan520/excalidraw](https://github.com/chenxuan520/excalidraw)
- 独立根域部署确保中文字体 `.woff2` 与 PWA Service Worker 正常加载。

## 自动同步

两个 workflow 分别在每日北京时间 **06:20 / 06:30** 对比上游 `HEAD` SHA 与线上 `build-meta.json`，无改动跳过（0 额度消耗），有更新自动重建发布。
