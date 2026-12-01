# 扫雷 · 海岸勘探

入口 `MinesArcadeGame` 继承 ArcadeGame，棋盘 `MinesArcadeBoard`，封面 `MinesArcadeCover`。沿用公共导航、返回信号、暂停菜单、结算和成绩保存。集成者已补齐原始交付中缺少的结算、可滚动菜单、成绩与新封面，并将专项规则测试纳入 gdUnit4。

初级 9×9 / 10 雷、中级 16×16 / 40 雷。首击及八邻域安全，零区展开，旗数匹配数字连开（错旗会触雷）。点按翻开，长按 0.45 秒或右键插旗，底部可切换插旗模式。默认48点棋格，可缩放44–76点；拖动平移，局中尺寸变化不重开。更多菜单选难度或辅助揭示安全格。辅助明确标记且不计最佳分。胜负结算可重玩或返回，重开取消旧手势和延迟结算。

原创代码矢量海岸美术：深海背景、浮雕蓝色覆盖格、多色数字、琥珀旗帜、珊瑚雷，青绿展开渐变。封面与棋盘保持一致，未使用外部图像；字体沿用项目许可证。主入口负责安全区与横屏暂停。

## 验证

Godot 4.7.2 / macOS Compatibility 原生运行。`tests/test_mines_redesign.gd` 为 gdUnit4 suite，3项通过：100次首击与完整获胜、正确及错误插旗连开、系统触摸输入路径的取消/长按/拖动、重开防止旧结算。

`tools/capture_mines_redesign.gd` 六尺寸实际渲染：440×956、440×780、320×568、320×472、834×1194、507×1024；注入 InputEventScreenTouch/Drag，检查操作44点、布局边界、平移、暂停计时、局中尺寸变化、完成结算，结果 `MINES RENDER INPUT: PASS`。初次发现缩小尺寸不收缩，修复后重跑通过。存档为独立 `capture_mines_redesign.cfg`，测试为 `test_mines_redesign.cfg`。

[小屏](mines/320x568.png) · [短屏菜单](mines/menu-472.png) · [中级](mines/medium.png) · [完成](mines/win.png) · [原生展开动画](mines/animation.gif)

未做 iOS Safari 或真机触控验证；桌面注入不等同真机。未提供无猜保证或退出后的中途存档。
