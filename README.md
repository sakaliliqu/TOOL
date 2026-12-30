# 冒险岛小助手 · 本地离线版

来源：`https://mxdtool.com/` 的网页版静态镜像（2026-12-06 抓取）。整套工具在你自己电脑的浏览器里运行，画面不离开本机。

## 启动

双击 `start.cmd`，浏览器会自动打开 `http://127.0.0.1:8777/`。

或者手动：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\serve.ps1 -Port 8777
```

停止：关掉那个命令行窗口，或 `Ctrl+C`。

> 只能用 `127.0.0.1` / `localhost` 访问。浏览器只在安全上下文里放行 `getDisplayMedia`（窗口捕获），换成局域网 IP 的 http 地址会拿不到画面。
> 需要 Windows 自带的 PowerShell，无需安装 Node / Python / 任何运行时。
> 推荐 Edge 或 Chrome。

## 使用方法

1. 打开游戏，进入地图，保持经验栏 / BUFF 栏可见。
2. 页面点「选择游戏窗口」，在浏览器弹出的列表里选冒险岛窗口。
3. 经验统计、BUFF 提醒、掉落提醒、小地图监控各自在对应页面开启。

## 这份镜像与线上版的差异

| 项目 | 线上 | 本地版 |
|---|---|---|
| `analytics.js` 统计上报 | 会 POST 到 `/api/stats/collect` | **已移除**，文件也不包含 |
| Cloudflare Insights beacon | 加载 | **已删除** |
| CSP 内容安全策略 | 无 | **已注入**，`connect-src 'self'` 只允许本地同源请求 |
| 掉落图鉴 / BUFF 图标 / OpenCV wasm | 服务器提供 | 全部本地（约 17 MB） |
| 远程推送（PushPlus/Qmsg/Server酱） | 依赖作者后端 `api/remote-push` | **不可用**（本地没有该后端），手动填 token 的第三方通道同样受 CSP 限制 |
| 在线语音音色（残像 API / 万象数据） | 可用 | 降级为浏览器内置语音合成（本地） |

CSP 的实际效果：即使某段 JS 里藏着 `fetch('https://某处', ...)`，浏览器也会在发出前拦下并报 `Refused to connect`。这比"读代码确认没上传"更硬——代码可以变，策略在页面里。

## 断网验证（最彻底的证明）

1. 关掉 Wi-Fi / 拔网线。
2. 刷新 `http://127.0.0.1:8777/`。
3. 页面仍能正常打开、选窗口、识别经验栏、跑 CV 识别。

整站本来就跑在本地，断网只影响在线语音音色，其余功能不受影响。

## 功能清单

- 实时监控（窗口捕获 + 20fps 采样）
- 经验统计 / 经验曲线 / 升级预估 / 经验异常提醒
- BUFF 倒计时提醒
- 掉落物提醒（物品图集 + 图鉴 JSON）
- 小地图监控（来人 / Boss / 平台）
- GM 帽子检测、掉线 / 测谎弹窗检测
- 小组件小窗模式

## 目录

```
mxdtool-local/
├─ start.cmd            一键启动
├─ serve.ps1            本地静态服务器（TcpListener，无需管理员）
├─ index.html           已注入 CSP、移除统计与 beacon
├─ *.js                 页面逻辑与 Worker（buff/drop/experience/minimap）
├─ opencv*.js/.wasm     OpenCV 运行时（8 MB，本地识别用）
├─ theme.css
├─ qrcode.jpg           原作者的打赏码
└─ assets/
   ├─ buff-reminder/    BUFF 图集 + 单图标
   ├─ boss-reminder/    Boss 图标
   ├─ drop-monitor/     图鉴 JSON + 物品图集
   └─ gm-reminder/      GM 帽子模板
```

运行后同目录会生成 `access.log`（每次请求一行，可删）和出错时的 `serve-error.log`。

## 更新

站点更新后重新抓一遍即可（文件名带 hash，旧文件可整体替换）：

```powershell
$b='https://mxdtool.com/'
Invoke-WebRequest ($b+'index.html') -OutFile index.html
```

抓完记得重新做两件事：注入 CSP、删掉 `analytics.js` 引用。

## 边界说明

本地化解决的是"作者端不可控"——线上版随时可能被改脚本、统计开关状态。
本地化**不改变**游戏侧的任何风险：这套工具的产品定位是挂机辅助（GM 帽子 / 测谎 / 来人提醒），
用不用它、怎么用它，才是决定封不封号的东西。纯手动玩 + 只读屏统计，风险极低；配合脚本 / 挂机则风险由挂机行为本身决定。
