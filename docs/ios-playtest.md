# iPhone / iPad 原生试玩

工程：`builds/ios/YiyiArcade.xcodeproj`。应用标识：`com.color.yiyi.arcade.preview`。
版本：0.1.0（构建 1.0.0），最低 iOS 15，支持 iPhone 和 iPad。

这份 Xcode 工程尚未配置签名团队，不是可直接安装的 IPA。无需把 Apple 账号密码发给助手。

## 安装到自己的设备

1. 在 Xcode → Settings → Accounts 登录自己的 Apple 账号。
2. 用数据线连接 iPhone 或 iPad，在设备上选择信任这台 Mac；如提示，开启设备的开发者模式。
3. 打开上述 Xcode 工程，在 YiyiArcade target 的 Signing & Capabilities 中选择自己的 Team，保留自动签名。
4. 在顶部运行目标选择已连接设备，点击 Run。第二台设备用同一工程重复运行即可。
5. 如提示 iOS Platform Not Installed，在 Xcode → Settings → Components 完成 iOS 平台安装。

当前导出包含完整游戏集合；从首页进入“摇骰子”。传感器已启用，菜单可开关“摇晃触发”。

## 试玩重点

- 先静止约一秒，再来回晃动：只触发一次投掷；持续晃动不能连续刷投掷。
- 骰子运动中点击/摇晃，不会重复投掷；自然停稳后读取朝上点数。
- 分别测试 1、2、3 颗骰子，检查落地、弹跳、互撞和边框碰撞的手感、声音。
- 竖屏与两个横屏方向切换，检查按钮、刘海、底部手势区和实际点按位置。
- 投掷中转屏不重置骰子，暂停时冻结，恢复后继续；斜卡不计分而提示重掷。

## 更新工程

安装匹配 Godot 4.7.2 的官方 iOS 模板后：

```sh
python3 tools/export_ios.py
```

如已知道真实 Team ID，可以通过环境变量 `IOS_TEAM_ID` 传入。脚本不保存账号密码，不上传应用。无 Team ID 时仅导出未签名工程：Godot 导出所需临时团队占位符会在导出结束后清除。
重新导出会更新生成文件，Xcode 中手动设置的 Team 可能需要重新选择。

无签名编译检查（不能用于直接安装）：

```sh
xcodebuild -project builds/ios/YiyiArcade.xcodeproj -scheme YiyiArcade \
  -configuration Debug -destination 'generic/platform=iOS' \
  -derivedDataPath builds/ios-derived CODE_SIGNING_ALLOWED=NO build
```

官方参考：https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html
