import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

/// 主题状态管理
///
/// 通过 Hive 'settings' box 持久化主题偏好。
/// 如果 Hive 中没有保存值，默认为 [ThemeMode.system]。
class ThemeProvider extends ChangeNotifier {
  static const String _settingsBoxName = 'settings';
  static const String _themeModeKey = 'theme_mode';

  Box? _settingsBox;
  ThemeMode _themeMode = ThemeMode.system;

  /// 创建主题状态管理器
  ///
  /// @param settingsBox Hive settings box 实例
  ThemeProvider({required Box settingsBox}) : _settingsBox = settingsBox {
    _loadThemeMode();
  }

  /// 从 Hive 加载保存的主题模式
  void _loadThemeMode() {
    final savedMode = _settingsBox?.get(_themeModeKey) as String?;
    if (savedMode != null) {
      _themeMode = ThemeMode.values.firstWhere(
        (mode) => mode.name == savedMode,
        orElse: () => ThemeMode.system,
      );
    }
  }

  /// 获取当前主题模式
  ThemeMode get themeMode => _themeMode;

  /// 判断当前是否为深色模式
  bool get isDarkMode {
    if (_themeMode == ThemeMode.system) {
      return WidgetsBinding.instance.platformDispatcher.platformBrightness
          == Brightness.dark;
    }
    return _themeMode == ThemeMode.dark;
  }

  /// 设置主题模式并持久化到 Hive
  ///
  /// @param mode 要设置的主题模式
  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    _settingsBox?.put(_themeModeKey, mode.name);
    notifyListeners();
  }

  /// 切换明暗主题并持久化到 Hive
  void toggleTheme() {
    if (_themeMode == ThemeMode.light) {
      setThemeMode(ThemeMode.dark);
    } else {
      setThemeMode(ThemeMode.light);
    }
  }
}
