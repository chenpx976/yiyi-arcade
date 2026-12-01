# 打砖块重做交付

## 接入

- 独立入口 `res://scripts/games/breakout_arcade_game.gd`，类名 `BreakoutArcadeGame`，继承 `ArcadeGame`，`game_id = "breakout"`。保留 `back_requested`、`new_round()`、`pause_game()` 和公共成绩记录。
- 规则 `scripts/rules/classic_breakout_rules.gd` / `ClassicBreakoutRules`；专用绘制 `scripts/ui/breakout_arcade_board.gd` / `BreakoutArcadeBoard`。
- 封面 `scripts/ui/breakout_arcade_cover.gd` / `BreakoutArcadeCover`，无参数 Control；放入封面容器并 full rect，忽略鼠标事件。
- 集成者需在 `scripts/core/main.gd` 的 breakout 分支实例化新入口；在 `scripts/ui/game_cover.gd` 的 breakout 分支添加专用封面。上述公共文件本次未改。可用 preload 脚本 `.new()`，不依赖编辑器提前生成 class cache。
- 沿用主入口的 safe_frame、安全区换算、网页横屏提示与 `set_rotation_blocked()`；不自行改变树暂停所有权。独立入口收到布局尺寸变化只调整绘制映射，不重开规则。主入口集成后仍需统一 Web/方向/DPR 回归。

## 玩法与手感

八个不同几何布局：初光航道、双翼、钻石核心、回廊、爆破花园、城门、星环、终点阵列。可在更多菜单直接选关，过关后进入下一航道。每关独立三球，保持熟悉的单球经典玩法。

球拍拖动以最高 1450 逻辑单位/秒跟随目标，未发球时可立即定位；按住左右或方向键连续移动。击中球拍两端最多约 60° 反射，中心保留约 7° 最小倾角，避免纯垂直死循环。速度从 265–314 起步，随着击碎数量缓慢增加，上限 410；慢球道具降为 76%。没有随时间无限提速。

普通砖一次、装甲两次；爆破砖对 66 单位内邻砖造成一层伤害，钢墙不受伤且不计入过关。每次击碎得 20 + 连击×5 分（连击加成上限 50），触拍后清空连击。每七块依次掉落加宽14秒、慢球12秒、一次护盾；要用球拍接住，道具会自然落出球场。

规则使用最多 1/240 秒的微步，最大球速下单步位移小于半径三分之一；进入砖面后沿进入面推出，再反射，防止装甲同帧重复受伤。单帧计算上限 0.1 秒。物理坐标固定 400×480，窗口尺寸不影响碰撞状态。

## 美术与动画

原创代码绘制的午夜蓝 ORBIT 球场、细点网格、倒角砖、装甲刻线、爆破标记、钢墙铆钉、分段球拍和短尾迹。无需新位图依赖。角色化贴图不是这款经典街机的视觉方向；状态由材质和形状呈现。

击中扩散圈、破碎八向碎片、爆破火花、发球脉冲、失球涟漪、道具提示；最终击碎/失球后保留 0.65 秒动画再显示结算。效果为局部数组，不创建延迟计时器；重开清空全部效果，暂停冻结规则与效果。没有后台延迟回调修改新对局。

## 验证

引擎：Godot 4.7.2 stable，macOS Apple M2 Pro，Compatibility / OpenGL。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --log-file /tmp/breakout-parse.log --check-only --script res://tools/capture_breakout_redesign.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --log-file /tmp/breakout-tests.log --script res://tools/GdUnitCmdTool.gd -a res://tests/test_breakout_redesign.gd -rd /tmp/breakout-gdunit --continue
/Applications/Godot.app/Contents/MacOS/Godot --path . --log-file /tmp/breakout-capture.log --script res://tools/capture_breakout_redesign.gd
```

9/9 专项测试通过，0 errors / failures / skipped / orphans：布局唯一性、钢墙排除、装甲不连撞、中心/边缘反射、爆破邻域、道具计时与失球重置、长时间边界/有限速度、钢墙残局过关/三次失球、掉落拾取、取消触控/模拟鼠标过滤。长运行最多 16000 次模拟步，自动跟随并改变击球偏移。

原生渲染驱动在 440×956、440×780、320×568、834×1194、500×700 分别截图并注入屏幕触摸发球和拖动，检查第二指不接管、操作至少44点、操作区不越界、局中改尺寸不改球位置/轮次、真实树暂停后物理不动、重开效果清空。另有 44 顶部/34底部安全区模拟。初期、飞行中和第8关密集砖阵均已输出截图。最终脚本结果为 `BREAKOUT RENDER INPUT: PASS`。

测试成绩路径 `user://test_breakout_redesign.cfg`，截图成绩路径 `user://capture_breakout_redesign.cfg`，不访问玩家成绩；运行器报告独立位于 `/tmp/breakout-gdunit`。原生运行需要桌面图形会话，不能加 `--headless`。测试环境曾输出 macOS CA 证书读取警告，与规则测试无关；最终专项结果通过。

## 实际截图与动画

- [主手机初期](breakout/440x956-ready.png)
- [浏览器工具栏高度](breakout/440x780-play.png)
- [小屏第8关](breakout/320x568-late.png)
- [iPad第8关](breakout/834x1194-late.png)
- [分屏](breakout/500x700-play.png)
- [安全区模拟](breakout/440x956-safe-area.png)
- [封面](breakout/cover.png)
- [原生帧合成动画](breakout/animation.gif)

动画为真实 Godot 渲染的24帧（30fps），展示爆破碎片和球轨迹；不是浏览器或真机录屏。

## 边界

本次未做 iOS Safari、iPhone/iPad 真机触控、传感器、共享Web构建、发布或提交。安全区用桌面尺寸注入模拟，不能称为真机验证。没有跨进程恢复中途球局，沿用公共最佳分/完成局数持久化。全局横屏遮罩、返回列表滚动位置、分享路由、PWA和高清字体由既有外壳负责，须由集成对话接入后统一回归。代码未修改其他游戏或公共模块。
