# 俄罗斯方块品质复查

## 差距与改动

已有七袋、暂存、三块预览、墙踢、0.45 秒落地调整、连续消行与三模式，保留这些规则。真实缺口是返回丢盘、不同目标混用最高分，以及开场不说明落点/操作。

- 开场就地解释移动、旋转、虚线落点及当前模式目标；恢复显示「继续这一局」，等待主动点按，计时不自动走。
- 分模式最高分，40 行竞速保存最快完成用时，模式选择与结算显示对应纪录。
- 独立 `_tetris.cfg`，保存棋盘、当前块、袋/预览/暂存、随机状态、分数/行数/连消、锁定缓冲与计时。退出、暂停、挂起及每 2 秒检查点保存；重开覆盖旧盘，结束清空续局。
- 校验棋格、形状、范围、时钟、终局状态；临时替换与有效备份回退，坏主档不会污染备份。
- 简化模式选择卡，恢复与教学只在未开始时显示，不盖住进行中的棋子。侧栏预览名称改为中文。

## 文件与证据

`scripts/games/tetris_arcade_game.gd`、新增 `scripts/games/tetris_session.gd`、`scripts/ui/tetris_arcade_board.gd`、`tests/test_tetris_redesign.gd`、`tools/capture_tetris.gd`。

非 headless `tools/capture_tetris.gd` 已通过真实 GPU 渲染和注入点按/长按；440×956、440×780、320×568、320×472、834×1194，四行消除、暂存、模式、计时结算、返回后冻结续局、密集顶出。截图 `docs/polish/tetris/`，原始序列 `/tmp/yiyi-tetris-*.png`，日志 `/tmp/tetris-polish-render3.log`。继续与退出使用真实按钮，续盘比较完整逻辑快照。

专项 gdUnit 最终 10/10 通过，包含损坏主档/备份防污染；`/tmp/tetris-final-tests.log`、`/tmp/tetris-polish-report/report_2/`。模式卡缩减重复操作后最终渲染 `/tmp/tetris-polish-final-render.log` PASS，320×568三种模式完整可见。截图/单测跟随专属 ArcadeProgress 路径，不写玩家存档。统一安全区、方向与分屏回归由 integration capture 执行。

## 限制

原生桌面尺寸模拟和注入触摸，不是 iOS Safari 或真机测试。异常强杀最多丢失最近约 2 秒；正常返回即时保存。没有把俄罗斯方块强制改为百关闯关；模式目标与稳定续玩比形式上的章节数更适合本作。
