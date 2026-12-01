# 推箱子专项打磨（2026-12-01）

## 对标与实际差距

对照记忆大挑战的 game、levels、result、journey menu 和 campaign store，保留推箱子自己的无计时、无限撤销和固定题目。先运行桌面真实 OpenGL 渲染与注入触摸：修正旧截图工具的硬编码按钮序号后，原版交互通过。原版第 1 关通关只在底部写“配送完成”，没有结算评价、下一站学习目标或阶段反馈；关卡手册是一列名称和最好推数；提示只有下一步箭头，玩家看不出要搬哪个箱子、为何先绕路。320×568 的棋盘还为两行重复章节标题预留了较多空间。

初次旧工具失败是测试按钮序号已被先前“搬运伙伴”菜单入口改变，并非移动规则失败。已改为按按钮文字查找。

## 实际实现

- 通关后展示配送结算卡：三颗星、推数/步数、个人纪录、明确二/三星门槛、下一关站位课题；第一关与第 4/8/12 关有对应标题。下一关为绿色主操作，仍可撤销最后一步、重玩或直接返回。
- 三阶段配送手册：站位学徒、通道能手、调度大师。显示 12 关完成数、各关星级、个人最好推数和三星目标；自由选择关卡，不增加解锁限制。旧最好推数直接派生星级，不迁移或重置成绩。
- 评价只取有效路线推数：完成至少一星；三星为求解器核验的最少推数；二星为最少推数加 max(2, floor(最少推数/2))。撤销、提示和用时均不扣星。最少推数依次为 1/2/3/4/6/6/7/8/7/6/8/10，测试逐关重新求解核验，并未将路径步数冒充最短步数。
- 教学提示基于当前局面求解结果，标出下一次推箱的目标箱、可达站位和第一步方向，区分站位准备与推入泊位。玩家沿提示行走时保留这次站位计划，推箱或偏离路线后取消，不自动走路、不代玩家推箱。撤销、重开、过期搜索会清除提示。
- 小屏棋盘省去重复章节副标题并缩短装饰预留，扩大密集关卡格子；保留底部 44 点以上方向键，窄屏无需精确点小格才能操作。
- 沿用原 ConfigFile 路线存档，补全字段类型、关卡范围及整条合法路线验证；损坏时回退 `.bak`，采用 `.tmp` 后原子替换主文件；损坏主文件不会覆盖正常备份。保存失败会显示提示。
- 最后一步动画期间离开后，续玩能完成结算；已结算局续玩重现结算卡且不重复写入全局完成次数。通关后撤销仍可改善本关推数纪录。
- 保留共享 104 角色与经典搬运工，不改变地图、难度顺序、求解器搜索预算、分享路由或返回信号。

## 负责文件

- `scripts/games/sokoban_arcade_game.gd`
- `scripts/rules/classic_sokoban_rules.gd`
- `scripts/ui/sokoban_arcade_board.gd`
- `tests/test_sokoban_redesign.gd`（最少推数证书、教学站位及星级断言）
- `tests/test_sokoban_polish.gd`（旧存档兼容、非法路线和损坏回退）
- `tools/capture_sokoban_polish.gd`
- `tools/capture_sokoban_redesign.gd`（旧命令兼容入口，委托当前专项驱动）
- 本文及 `docs/polish/sokoban-captures/` 本地截图。

当前 cover 文件已有的未提交改动属于先前角色外观工作，本专项未改该文件。公共文件只读，无公共接入代码需求。测试只写 `capture_sokoban_polish_*` 独立 user 存档及 `/tmp/sokoban-polish-store.cfg`；不写玩家存档。未提交、推送、部署或运行共享 Web 构建。

## 验证命令与结果

引擎：`/Applications/Godot.app/Contents/MacOS/Godot`，4.7.2 stable，Compatibility / Apple M2 Pro。

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/GdUnitCmdTool.gd -a res://tests/test_sokoban_redesign.gd -a res://tests/test_sokoban_polish.gd --continue -rd /tmp/sokoban-polish-report --log-file /tmp/sokoban-tests-final.log
/Applications/Godot.app/Contents/MacOS/Godot --path . --script res://tools/capture_sokoban_polish.gd --log-file /tmp/sokoban-render-final.log
```

- gdUnit：2 套 / 10 项，0 failures、0 errors、0 orphans；报告 `/tmp/sokoban-polish-report/report_2/`。日志有 macOS 系统 CA 获取警告，未发生专项脚本错误。早期共享打砖块代码短暂解析失败，最终测试已不再出现该依赖错误。
- 桌面实际渲染与输入：最终 `SOKOBAN RENDER/INPUT: PASS`，无脚本错误。440×956、440×780、320×568、834×1194（iPad 模拟）、507×1000（分屏模拟）；各尺寸保存第 1/7/12 关和结算截图，检查操作栏边界与至少 44×44 按钮。
- 输入：注入方向按钮点按、棋盘滑动、取消手势、多指及模拟鼠标过滤；实际按方向按钮走完第 12 关 38 步 / 10 推；实际点击通关撤销、下一关、手册选关、返回。
- 状态：局中横竖屏切换不重开、横屏禁走；菜单暂停冻结动画，暂停中旋转后仍保持原暂停；重开清掉动画与搜索；中途退出再实例化恢复路线且可撤销；已通关存档恢复结算且不重复奖励；页面模拟顶部 59 / 底部 34 安全区。

## 截图

目录 `docs/polish/sokoban-captures/`：

- `320x568-win.png`：最小屏完整奖励卡。
- `320x568-late.png`：四箱密集棋盘及方向操作栏。
- `440x956-start.png`、`440x780-middle.png`、`834x1194-late.png`、`507x1000-late.png`：早中后期与设备尺寸。
- `hint.png`：目标箱、站位圈及方向箭头。
- `handbook.png`：最小屏配送手册。
- `final-reward.png`：第 12 关实际按键完成。
- `safe-area.png`：模拟安全区。

## 统一验收与限制

- 这是 macOS 桌面 SubViewport 模拟和注入触摸，不是 iOS Safari、真机触摸或实际安全区测量。Safari/PWA 离线、分享路由与返回列表滚动位置由统一集成验收验证；本专项只验证原有返回信号正常发出。
- 保留地图与原教学梯度，未新增关卡；后期解题难度不是单调推数增加，涉及绕柱和调度。教学提示解释下一次推箱及站位，不声称能给出人类专家的完整战术讲解。
- 结算和手册使用公共 GameMenu 的可滚动容器；其他设备安全区仍需真机验收。存档临时替换沿用本地 ConfigFile，不等于已测试浏览器存储耗尽或断电。
- 用户引用的 `RTK.md` 在项目与上级常见路径均未找到；依照本次提供的 AGENTS 与任务约束执行。
