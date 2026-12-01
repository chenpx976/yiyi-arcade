# 推箱子重做交付

## 接入

- 入口：`scripts/games/sokoban_arcade_game.gd`，类 `SokobanArcadeGame`，继承 `ClassicGame → ArcadeGame`，`game_id = "sokoban"`。
- 棋盘：`scripts/ui/sokoban_arcade_board.gd`，类 `SokobanArcadeBoard`。
- 封面：`scripts/ui/sokoban_arcade_cover.gd`，类 `SokobanArcadeCover`。纯代码绘制、忽略鼠标并关闭触摸输入处理，可作为列表封面的满尺寸子节点。
- 规则：`scripts/rules/classic_sokoban_rules.gd`，保留 `start/move/undo/hint/deadlocked` 兼容接口；新增动态 `width/height`、`pushes`、增量求解接口。

集成者须在 `scripts/core/main.gd` 的游戏工厂中把 `sokoban` 从 `ClassicGame` 通用分支移出，添加：

```gdscript
"sokoban": game = preload("res://scripts/games/sokoban_arcade_game.gd").new()
```

继续使用现有 `back_requested.connect(show_home)`、安全区父容器和 `#game=sokoban` 路由。
在 `scripts/ui/game_cover.gd` 中采用俄罗斯方块同样的专属封面分支，实例化
`preload("res://scripts/ui/sokoban_arcade_cover.gd").new()`，设置 `PRESET_FULL_RECT`，然后返回。
建议首页英文标题改为 `WAREHOUSE`，描述改为“规划站位与通道，把每个木箱送入泊位。”
旧 `ClassicBoard` 固定按 6 格计算，不能用于新版 7/8 格关卡。

本对话没有修改上述公共文件，也没有提交、推送、部署或进行共享 Web 构建。

## 玩法与品质

12 个固定人工编排的关卡；第一关保留一步教学，其余围绕转身、绕路、通道和多箱顺序重新设计。
没有运行时随机地图。前四关从一箱到两箱；5–8 关引入柱子和三箱；9–12 关要求跨区域规划并最终调度四箱。
只推不拉、不连推；无限撤销，完成后仍可撤销。屏幕直接提供撤销、重玩、提示和关卡/下一关。
关卡菜单记录各关最少推数，同推数时比较步数；不以倒计时制造压力。

美术为原创代码原生仓库：深青石墙、浅色方砖、金色泊位、木条铆钉箱、戴安全帽的搬运员。
箱子进入目标变为青绿并出现对勾；上方同时显示完成数量，形状和数字不只依赖颜色。
走动 120ms、推箱 160ms 插值，脚步轻微起伏，音效区分走动/推箱。完成在移动动画结束后结算，棋盘保持可见。
美术来源见 `assets/redesign/sokoban/ART.md`；没有新位图、外部素材或生成图片提示词。

输入复用 `BoardCanvas` 的真实触摸/模拟鼠标过滤、单指跟踪、拖动和取消；支持方向键、Z 撤销、H 提示。
方向按钮是两行四列，最小 44×48 点；小屏上的细小棋盘格可通过大方向按钮或整板滑动操作。
布局复用 `ArcadeUI` 与现有安全区父容器，采用逻辑点和原生画布绘制，不创建离屏纹理或放大字号。
横屏覆盖提示并冻结逻辑，转回竖屏保留对局；菜单暂停也冻结插值。重开、撤销、走动会丢弃旧提示搜索。

## 求解、死锁与保存

求解器按推箱动作做广度优先搜索，合并同一箱子布局下玩家可达区域，保留完整合法步行路径。
所有 12 关均逐步执行解路径、验证胜利，再完整撤销恢复初始状态。
`assets/redesign/sokoban/solutions.json` 保存本次验证证书；路径编码为 0上、1右、2下、3左。
这些是最少推箱搜索下的一条合法走法，不声称步数最短。

| 关 | 验证路径步数 | 推箱数 |
|---|---:|---:|
| 1 | 1 | 1 |
| 2 | 9 | 2 |
| 3 | 14 | 3 |
| 4 | 19 | 4 |
| 5 | 18 | 6 |
| 6 | 18 | 6 |
| 7 | 29 | 7 |
| 8 | 22 | 8 |
| 9 | 17 | 7 |
| 10 | 19 | 6 |
| 11 | 39 | 8 |
| 12 | 38 | 10 |

提示使用同一个求解器，每帧最多 8 个状态，并在状态之间检查 2500μs 预算；无需线程，兼容当前
`variant/thread_support=false` Web 配置。搜索上限 40000 状态；达到上限和穷尽证明无解显示不同消息。
反向可达分析标记不可能到目标的死格，另检测箱墙冻结 2×2；不是所有动态死锁都能立即标红，完整提示搜索可进一步证明无解。

玩家独立存档 `user://arcade_progress_sokoban_v2.cfg`（随 ArcadeProgress 存档命名空间隔离）：关卡、合法动作历史和逐关成绩，临时文件替换写入。
重新打开通过规则回放恢复局面和撤销历史；不会信任直接序列化的任意箱子位置。
通关汇总沿用 `ArcadeProgress`。测试/截图在实例化之前切换独立存档名，结束后删除测试存档。

## 验证结果与复现

Godot 4.7.2 stable，macOS Apple M2 Pro，Compatibility / OpenGL。规则 **5/5 通过**，0 failures、0 orphans。
原生渲染脚本最终输出 **SOKOBAN RENDER/INPUT: PASS**。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --log-file /tmp/sokoban-tests-release.log --path . --script res://tools/GdUnitCmdTool.gd -a res://tests/test_sokoban_redesign.gd --continue -rd /tmp/sokoban-test-reports-release
/Applications/Godot.app/Contents/MacOS/Godot --log-file /tmp/sokoban-render-release.log --path . --script res://tools/capture_sokoban_redesign.gd
```

规则覆盖全部关卡可解与完整撤销、禁止拉箱/连推、静态及冻结死锁、非法方向、搜索上限、增量搜索让出执行且不修改玩家状态。
渲染使用实际原生图形环境，**没有 `--headless`**；测试尺寸 440×956、440×780、320×568、834×1194 和 390×780 分屏模拟。
每尺寸截取 1、7、12 关与通关状态，并注入原生屏幕触摸事件验证按钮推动、滑动、通关撤销、第二指过滤、取消触摸和模拟鼠标过滤。
验证按钮尺寸、底栏边界、横竖屏来回保留局面、提示及重开清理、菜单暂停动画、重新实例化续局与撤销历史。
专项脚本只创建独立游戏，不打开主首页。测试报告 `/tmp/sokoban-test-reports-release/report_1/`。
规则运行器启动时打印过 macOS 系统证书读取告警；测试本身无解析或断言错误。原生运行日志无错误。

截图和日志：

- [440×956 后期](sokoban-captures/440x956-late.png)
- [440×780 中段](sokoban-captures/440x780-middle.png)
- [320×568 密集布局](sokoban-captures/320x568-late.png)
- [iPad 834×1194](sokoban-captures/834x1194-late.png)
- [分屏 390×780](sokoban-captures/390x780-late.png)
- [原生推箱动画 GIF](sokoban-captures/push-animation.gif)（12 张真实渲染帧，慢放）
- [专属封面](sokoban-captures/cover.png)
- [规则日志](sokoban-captures/rules.log)、[原生日志](sokoban-captures/native-render.log)

## 限制与集成后检查

没有宣称 iOS Safari、iPhone/iPad 真机触控或传感器已验证。本次是桌面原生尺寸模拟和注入触摸；
Web 构建、Safari、真实安全区、分享路由及 PWA 离线回归由集成流程执行。
没有并行跑全套验证；旧公共封面、旧版首页文案和 `ClassicBoard` 入口必须按上文切换。
单个搜索状态的扩展无法中途打断，因此每帧预算不是硬实时保证；本地规则求解全部 12 关合计约 5 秒，后期提示可能需等待数秒。
