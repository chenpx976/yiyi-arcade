# 游戏入口与更多菜单验收（2026-12-01）

本轮为游戏入口与菜单 UI 改进；本地验收及发布范围分别记录如下。保留工作区已有记忆游戏、泡泡龙、itch 发布资料等其他改动。

## 改动

- 首页整张游戏卡片的封面、标题、说明和留白都可进入。原开始按钮与收藏按钮仍可独立操作；拖动、取消、多指及模拟鼠标重复事件不会误启动。
- 全部 19 款游戏有开始入口。UNO 保留专用四人难度准备页，其余游戏统一在计时/动画冻结时选择开始。已有可恢复存档的游戏显示「继续上次游戏」；新局配置折叠在独立操作下，点击开始才应用并替换旧局。
- 本轮没有新增原本不具备的跨退出存档能力。续局入口接入现有记忆、方块、泡泡龙、打砖块、推箱子、连连看、找不同、打地鼠、扫雷存档；无有效存档不显示虚假的继续按钮。已经结算的存档保留原奖励/下一关流程。
- 更多菜单按游戏使用森林绿、航道蓝、海岸青、仓库木色、卡牌暖红、画册紫等配色。常用操作和游戏设置优先，说明默认收起，重开/返回放后面；固定顶部关闭按钮，主体可滚动。
- 修复嵌套弹窗错误释放上一级暂停的问题。章节地图与找不同画册也使用显式触摸滚动和固定顶部关闭，嵌套详情不会带动背景地图。返回和旋转保持原有对局与暂停状态。
- 俄罗斯方块模式切换移至更多菜单；推箱子的配送手册增加更多入口；删除 2048 更多菜单里不合适的四个方向操作。移动、旋转、提示、撤销、发球、交换弹药等高频操作留在局内。
- UNO 准备页加入固定返回、紧凑布局和卡牌暖色；角色选择器的分页按钮明确保留 80 点宽度，避免小屏压成窄条。所有通用菜单按钮至少 44×44 逻辑点。

## 开局配置

| 游戏 | 基础选择 |
| --- | --- |
| 记忆大挑战 | 观察难度，续接当前旅程；章节地图仍在更多中 |
| 合成大西瓜、2048、打地鼠 | 简洁开始，不增加无意义选项 |
| UNO | 三档电脑难度，四人牌局 |
| 五子棋、翻转棋 | 电脑/双人，电脑难度 |
| 飞行棋 | 单人/四人，经典/极速航程 |
| 贪吃蛇 | 三档速度，经典/穿墙 |
| 森林拼图 | 9/16/25 片 |
| 摇骰子 | 1/2/3 颗，局内也保留数量快选 |
| 俄罗斯方块 | 马拉松/40 行/两分钟 |
| 连连看 | 静谧/下落/90 秒 |
| 扫雷 | 初级/中级 |
| Tap Match、泡泡龙、打砖块、推箱子、找不同 | 起始关卡 |

## 验证证据

- `tools/capture_game_menus.gd`：19 款实际 GPU 渲染，模拟屏幕触摸开始/关闭/返回，440×956、320×568、440×780、834×1194、507×768，加入上下安全区，滚动可达性、宽度、44 点目标。最终 `MENU REVIEW: PASS`，日志 `/tmp/menu-render-release-console.log`。
- `tools/capture_nested_menus.gd`：18 个二级难度/模式/关卡/记录面板及角色选择器，320×568。首轮发现角色分页按钮过窄，修复后 `NESTED MENU REVIEW: PASS`，日志 `/tmp/menu-touch-scroll-native-console.log`。
- `tests/test_game_entry.gd`：6 项通过，覆盖确认前不应用配置、方块真实恢复后不换盘、取消入口、嵌套暂停、卡片拖动/取消、长菜单实际滚动且不触发按钮。原导航套件 5 项通过。
- `tools/check_web_menus.mjs`：独立 Chromium 档案，真实触摸封面/标题/收藏隔离/滚动取消；HTTP 下离线冷启动，19 个开局入口与返回、320 宽 DPR3、横竖屏保留弹窗，全部通过。日志 `/tmp/menu-browser-final-release.log`。
- `tools/check_web_menu_scroll.mjs`：最终 Web 构建，320×568 DPR2，在飞行棋长菜单中实际手指拖动至底部并点中屏外的返回列表，且拖动未触发设置按钮，通过。日志 `/tmp/menu-web-scroll-final.log`。首轮仅检查返回而未确认位移，截图复核后推翻该结论；现已新增 `menu_scroll.gd` 显式触摸处理，并在原生断言 `scroll_vertical > 60`、Web 断言底部按钮实际返回首页。
- `tools/capture_collection_menus.gd`：320×568 章节地图、嵌套关卡详情和找不同画册，实际滚动、固定关闭、背景不误滚、借用暂停状态全部通过。日志 `/tmp/menu-collections-console.log`。
- Web 构建成功；加载/PWA/分享脚本通过。最终 `bash tools/verify.sh` 完整通过：39 套件、270 项测试，0 错误、0 失败、0 跳过、0 孤儿节点；包含脚本导入/解析与启动检查。日志 `/tmp/menu-final-verify.log`，报告 `reports/report_197/`。首轮发现旧路由用例未确认新开局面板、连连看固定按钮索引、旧记忆计分断言；修正后相关 14 项与完整套件均通过。
- 截图在本目录：`*-entry-small.png`、`*-menu-320.png`、`*-menu-440.png`、`nested-*.png`、`web-*.png`。例如 `gomoku-entry-small.png`、`nested-character-picker.png`、`web-long-menu-scrolled.png`。

以上为 macOS 原生 GPU、注入触摸和 Chromium 手机模拟。未声称完成 iOS Safari 真机验证。

## 实现文件

新增：`scripts/ui/game_entry.gd`、`scripts/ui/home_game_card.gd`、`scripts/ui/menu_scroll.gd`、`tests/test_game_entry.gd`、上述渲染/浏览器检查脚本。

修改：`scripts/core/main.gd`、`scripts/ui/game_menu.gd`、`scripts/ui/arcade_game.gd`、`scripts/ui/monster_picker.gd`、`scripts/ui/ui.gd`（仅给地图增加可选触摸滚动）、`scripts/ui/memory_journey_menu.gd`、`scripts/ui/spot_journal_menu.gd`、`scripts/ui/memory_result.gd`（仅滚动容器），以及 `memory_game.gd`（仅更多菜单接入）、`uno_game.gd`、`watermelon_game.gd`、`merge2048_game.gd`、`tetris_arcade_game.gd`、`sokoban_arcade_game.gd`、`link_arcade_game.gd`（移除固定按钮序号依赖）。路由与重做集成测试调整为先确认开始再测试局内行为；`test_refinements.gd` 的旧记忆超时断言更新为“保留已即时获得的分数、禁止延迟增加”，匹配工作区已有同步计分改动。


触摸滚动实现参考 Godot 4.7 官方 [ScrollContainer 文档](https://github.com/godotengine/godot-docs/blob/4.7/classes/class_scrollcontainer.rst) 与 [引擎实现](https://github.com/godotengine/godot/blob/4.7-stable/scene/gui/scroll_container.cpp)。保留原生滚轮/触控板滚动，只对真实屏幕触摸做阈值、拖动取消和模拟鼠标去重。

本地 HTTP 试玩：<http://127.0.0.1:8784/web/>。最后构建日志 `/tmp/menu-local-final-build.log`；测试 Chromium 已关闭，HTTP 服务保留供试玩。


## 发布范围

本次发布仅包含菜单、开局入口、首页点击区域及其回归检查。工作区其他记忆玩法/动画/计分与泡泡龙改动、itch 发布资料、AGENTS 和旧截图不纳入本次提交。`memory_game.gd` 仅纳入 `menu.organize()` 调用，`memory_result.gd` 仅纳入触摸滚动容器替换。

上文 270 项为完整工作区验收记录（包括其他独立改动）。发布前另从暂存区导出独立快照，导入与 9 项入口/导航/尺寸回归通过，日志 `/tmp/menu-staged-tests-console.log`。已避免开局入口依赖未发布的记忆状态字段；云端全量检查以本次提交为准。
