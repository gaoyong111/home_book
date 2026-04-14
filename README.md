# HomeBook 记账APP

一个简单的 Flutter 记账应用，支持 Android APK 和 iOS 打包。

## 功能

- ✅ 记录收入和支出
- ✅ 分类管理（餐饮、交通、购物等）
- ✅ 收支统计图表
- ✅ 数据本地持久化
- ✅ 左滑删除记录

## 项目结构

```
lib/
├── main.dart                 # 入口
├── models/
│   └── transaction.dart      # 数据模型
├── providers/
│   └── transaction_provider.dart  # 状态管理
├── screens/
│   ├── home_screen.dart      # 首页
│   ├── add_transaction_screen.dart  # 添加记录
│   └── stats_screen.dart     # 统计页
└── widgets/
    ├── balance_card.dart     # 余额卡片
    └── transaction_list.dart # 交易列表
```

## 安装 Flutter

```bash
# macOS (Apple Silicon)
cd ~/Desktop
curl -LO https://storage.flutter-io.cn/flutter_infra_release/releases/stable/macos/flutter_macos_arm64_3.24.3-stable.zip
unzip flutter_macos_arm64_3.24.3-stable.zip
export PATH="$PATH:$HOME/Desktop/flutter/bin"
flutter doctor
```

## 运行项目

```bash
cd /Users/gaoyong/Desktop/h5_release/clawbot
flutter pub get
flutter run
```

## 打包 APK

```bash
flutter build apk --release
# 输出: build/app/outputs/flutter-apk/app-release.apk
```

## 打包 iOS

```bash
flutter build ios --release
# 然后在 Xcode 中 Archive 导出
```

## 截图

- 首页：显示余额、收入、支出和交易列表
- 记一笔：选择收支类型、填写金额和分类
- 统计：饼图展示各类别占比
