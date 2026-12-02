# 罗小黑桌宠

罗小黑是一个原生 AppKit 菜单栏应用，支持 macOS 13 或更新版本。

## 下载

[下载罗小黑 1.4.1（ZIP）](https://github.com/j-ching/xiaohei-desk/releases/download/v1.4.1/LuoXiaoHei-1.4.1-macOS-arm64.zip)

适用于搭载 Apple 芯片、运行 macOS 13 或更新版本的 Mac。解压后打开 `罗小黑.app`。此版本使用本地签名，在其他 Mac 上打开时可能会被系统拦截。

## 构建和运行

在 Xcode 中打开 `LuoXiaoHei.xcodeproj`，选择共享的 `LuoXiaoHei` Scheme 和 `My Mac`，按 `⌘R` 运行。工程默认使用本地签名。

在终端运行 `./build.sh` 也能生成 `build/罗小黑.app`。脚本会优先使用 Xcode。如果机器只安装了 Xcode Command Line Tools，脚本会为当前 Mac 的架构构建并签名。运行前请先退出旧进程。

开启 macOS「输入监控」后可使用打字和飞字。设置通过原有的 `com.xiaohei.desktoppet` 偏好域读取和保存。

## 代码和资源

| 目录 | 职责 |
| --- | --- |
| `LuoXiaoHei/App` | AppKit 入口和应用生命周期，负责连接菜单、窗口和输入服务 |
| `LuoXiaoHei/Core` | 桌宠状态、动作、运动与落地逻辑，可独立运行 |
| `LuoXiaoHei/Rendering` | 位图动画、嘿咻、粒子和落地坑绘制 |
| `LuoXiaoHei/UI` | 桌宠窗口、菜单栏、设置和授权引导 |
| `LuoXiaoHei/System` | macOS 输入监听、偏好存储和日志 |
| `LuoXiaoHei/Diagnostics` | 无窗口的行为自测和渲染预览 |
| `LuoXiaoHei/Resources` | 随应用打包的角色素材和应用图标 |
| `reference`、`previews` | 设计参考和演示素材 |

应用版本、Bundle ID 与 macOS 最低版本定义在 `LuoXiaoHei/Build.xcconfig`。应用元数据放在 `LuoXiaoHei/Info.plist`。

## 验证

```sh
APP_BINARY=build/罗小黑.app/Contents/MacOS/LuoXiaoHei
"$APP_BINARY" --version
"$APP_BINARY" --selftest
"$APP_BINARY" --render-previews /tmp/xiaohei-previews
```

自测使用内存中的配置，覆盖落地坑、按键字符、桌宠状态切换和嘿咻召唤。

## 版权说明

粉丝向个人项目，非官方、非商业。罗小黑角色形象及相关官方参考图（`reference/`）版权归原作（寒木春华 / MTJJ）所有，此处仅作设计参考与学习用途；如原作方提出异议将立即移除相关素材。
