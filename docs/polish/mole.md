# 打地鼠专项打磨（2026-12-01）

本次完成公平性、稳定目标供给、逐轮星级成长与退出续玩。保留三轮短局，不机械扩展百关。

## 实际发现

先运行旧 capture 入口并查看 320×568 实际渲染：角色、金冠、头盔和围巾均清楚，九洞可触达。相比记忆大挑战的阶段教学、星级奖励、旅程与稳定续玩，本作仍只有三轮计时和通用结算。规则检查发现露头阶段误罚、命中后重复点按误罚，以及纯随机兔子供给影响达标机会。

## 已实现

- 刷出改为随机袋：第一轮四个计分目标，第二、三轮每五只固定四个计分目标和一只兔子。第三轮组合包括两只护甲，阶段区别来自识别与两击操作。
- 开轮首次刷出留出 0.65 秒；头盔多留 0.35 秒，第一击仍实际去掉头盔。
- 露头前 0.18 秒点按忽略且不打断连击；命中后 0.28 秒同洞重复点按忽略，之后点空仍断连。兔子误击依旧扣分，绝不奖励。
- 洞口白色半环提示露头，最后 0.55 秒金色收缩弧提示即将离开，不遮住角色。

## 文件

`scripts/rules/mole_progress_store.gd`、`scripts/rules/classic_mole_rules.gd`、`scripts/games/mole_arcade_game.gd`、`scripts/ui/mole_arcade_board.gd`、`tests/test_mole_redesign.gd`、`tools/mole_polish_capture.gd`、`docs/polish/mole/`。保留原先角色美术与主题代码，未改公共接入文件、未构建 Web、未提交部署。

## 验证

引擎 `/Applications/Godot.app/Contents/MacOS/Godot`。

- 专项测试：`--headless --path . --script res://tools/GdUnitCmdTool.gd -a res://tests/test_mole_redesign.gd --continue -rd /tmp/mole-polish-report`。覆盖连击、重复点按、头盔、兔子、三轮推进、暂停、重开、露头宽容，以及 30 个随机种子全三轮足量目标。
- 原生渲染：`--path . --script res://tools/mole_polish_capture.gd --log-file /tmp/mole-polish-render.log`，输出 PASS。独立存档 `user://test_mole_polish_capture.cfg`。
- 实际注入触摸覆盖取消、命中、头盔第一击；暂停不耗时、局中尺寸变化分数保持、特效中重开清空均通过。
- 截图：`docs/polish/mole/{440x956,440x780,320x568,768x1024,390x700}.png`，第三轮密集混合角色布局。已查看最小尺寸截图。
- 首次专项测试为 5/5，但启动时其他游戏 classic_breakout_rules.gd 有编译错误；应由统一验收重跑全仓检查。

## 尚未完成 / 接入需求

成长档案、逐轮星级、退出续玩现已实现。主入口返回位置、方向暂停、分享路由和离线缓存仍由统一验收覆盖。多指、系统安全区注入、iOS Safari 和真机触控尚未验证，桌面窗口模拟不等于真机分屏。

## 成长与续玩补充交付

- 达标一星；该轮无兔子误击加一星；无误击且超额命中三只再加一星。个人纪录分别保存三轮最高星级与最长连击，低成绩不覆盖高成绩。
- 更多菜单的「守卫手册与个人纪录」列出阶段目标与评价标准；轮间展示本轮星级，最终结算展示历史逐轮最佳。
- 每秒、暂停与退出保存稳定规则状态，含洞内角色/年龄/护甲/宽容时间、随机袋与随机状态。恢复后冻结，明确显示继续按钮；恢复不会重置半破头盔或消耗窗口。重玩清空旧快照和特效；完成结算清除续玩。未修改角色偏好原有独立持久化路径。
- 专属存档由 ArcadeProgress.storage_path 派生 `_mole.cfg`，schema 版本与字段范围校验；临时文件替换、验证旧主文件后备份、主文件损坏时回退备份。旧版无此文件时自然开始新局，不改旧成绩。
- 最终规则专项 **8/8 通过**，新增半破护甲恢复冻结、坏字段拒绝、损坏主文件备份恢复、星级不倒退。测试存档 `/tmp/test_mole_polish_store_mole.cfg`，测试后清理。初次写 user:// 被沙箱限制，改为 /tmp 后复跑通过。
- 新原生注入触摸回归输出 `MOLE CAPTURE PASS: restore/freeze/button/resumed-hit/reward/restart; 5 sizes, touch/cancel, helmet, pause, restart`。销毁实例模拟退出，再创建实例验证冻结，实际触摸继续按钮，再击中恢复的半破护甲；推进到轮末验证三星，重开清除快照。
- 新增实际渲染并查看 `docs/polish/mole/restored.png`、`reward.png`。日志 `/tmp/mole-growth-render.log`、`/tmp/mole-growth-test-final.log`，报告 `/tmp/mole-polish-report/report_4/`。没有跑共享 Web 构建或全仓验证。
