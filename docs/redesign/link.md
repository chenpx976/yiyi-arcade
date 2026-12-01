# 连连看 · 珐琅花园

## 接入

- 独立入口：`scripts/games/link_arcade_game.gd`，类 `LinkArcadeGame`，继承 `ArcadeGame`，`game_id = "link"`。保留 `back_requested`、菜单暂停、轮次序号校验和 `ArcadeProgress` 统计。
- 独立棋盘：`scripts/ui/link_arcade_board.gd`，类 `LinkArcadeBoard`。
- 独立封面：`scripts/ui/link_arcade_cover.gd`，类 `LinkArcadeCover`；实例化为 Control 并按封面容器铺满。封面复用同一套矢量图案。
- 规则：`scripts/rules/classic_link_rules.gd`；保留原有 `start/select/hint/connection/shuffle_remaining` API，新增 `start_mode/settle`，旧 ClassicGame 仍可工作。
- 集成者需在 `main.gd` 的 link 工厂分支实例化 `LinkArcadeGame`，在 `game_cover.gd` 的 link 分支挂载 `LinkArcadeCover`。本次没有修改这两个公共文件。
- 仍由主入口提供 DeviceLayout 安全区、canvas_items 高清缩放、横屏转回提示和暂停恢复。游戏接收缩小后的逻辑可用尺寸；局中尺寸变化不重开。共享返回按钮直接发出返回信号。

## 玩法与表现

三种模式：静谧花园（无时限）、潮汐下落（消除后按列下落）、90 秒连消（首个选择后计时，清空自动续盘）。非限时通关可以进入下一庭。满庭、回廊、双岛三种布局循环，保持六列六行并利用中间／侧面通道改变路线策略，后期增加到十二种图案。

最多两次转弯，允许外围一格绕行，障碍与目标规则独立于渲染。每对基础100分，4秒内连消增加25分／层，最多8层；每个转角再加20分。提示、手动洗牌中断连消，不扣已有分。棋盘不是预计算整盘解：每次消除／下落后检测，死局自动重排且通知玩家；重排保持剩余图案多重集合，并确保存在下一对合法连接。稀疏棋盘也按实际连通性寻找可交换位置。

十二种原创代码矢量珐琅图案，以轮廓区分，配奶油瓷片、深青绿底、细描边和阴影。选中／提示金边；连线沿实际路线绘制，带行进亮点、消除扩散圈与碎光；潮汐下落使用0.24秒缓动。连消反馈和倒计时条位于棋盘边缘，不覆盖棋子。动画中暂停计时，重开清除所有动画状态，结算延迟有轮次校验。

不加载新位图或第三方图片。来源记录：`assets/redesign/link/ART.md`。音效复用现有资源。移动输入复用 BoardCanvas 的点按、取消、拖动、多指与模拟鼠标过滤。

## 验证

引擎：Godot 4.7.2 stable；macOS Apple M2 Pro，Compatibility OpenGL/Metal。专用测试4项全部通过，0失败／0孤儿节点，包含27组模式与阶段完整清盘、最多两折、外围路径、阻挡、下落、洗牌数量守恒、80个随机稀疏局面。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --log-file /tmp/link-tests-final.log --script res://tools/GdUnitCmdTool.gd -a res://tests/test_link_redesign.gd --continue -rd /tmp/link-gdunit-final
/Applications/Godot.app/Contents/MacOS/Godot --path . --log-file /tmp/link-render-final.log --script res://tools/capture_link_redesign.gd
```

原生渲染脚本直接实例化新游戏，不依赖主入口接入。注入真实 Godot InputEventScreenTouch／Drag，检查点按消除、取消、多指、模拟鼠标、拖动不误点、重开动画清除、局中尺寸变化、暂停计时与限时结算后的旧回调失效。覆盖440×956、440×780、320×568、834×1194、400×780分屏，以及320×472短安全区可用高度。覆盖开局、第8庭密集布局和十次消除后的后期状态。触控中心间距与可用按钮均检查≥44逻辑点。极短屏隐藏顶部得分行以保护棋盘触控尺寸。

截图采用独立 `user://capture_link_redesign.cfg` 并于结束删除；规则测试不写存档，报告独立输出 `/tmp/link-gdunit-final/`。没有覆盖玩家数据。运行器在沙箱内读取系统证书会输出 macOS `get_system_ca_certificates` 环境错误，但四个测试实际执行并通过；原生渲染日志没有脚本错误。

截图在 `docs/redesign/link-captures/`：

- `440x956-start.png`、`440x956-dense.png`、`440x956-late.png`
- 各尺寸同名 start／dense／late 截图
- `animation-00.png` 至 `animation-17.png`：实际渲染的消除帧
- `link-clear.gif`：上述帧生成的动画演示

## 限制与后续集成验证

这是桌面原生渲染与注入触摸验证，不等同于 iOS Safari、真机触控或传感器测试。未运行共享 Web 构建或发布。公共入口的横屏／安全区／PWA／分享路由需集成后统一回归。当前对局保留于内存，调整尺寸与菜单暂停保持对局；退出游戏不持久化未完成棋盘，只记录完成局统计。独立封面已解析校验，主页封面挂载由集成者完成。RTK.md 在项目根不存在，未据此添加其他规则。
