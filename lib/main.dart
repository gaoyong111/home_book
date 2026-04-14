import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'providers/transaction_provider.dart';
import 'providers/theme_provider.dart';
import 'repositories/transaction_repository.dart';
import 'screens/home_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/settings_screen.dart';
import 'services/mock_sync_service.dart';
import 'services/sync_queue.dart';
import 'services/sync_service.dart';
import 'theme/app_theme.dart';

/// 应用入口
///
/// 初始化 Hive、打开所需 box、执行数据迁移后启动应用。
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 初始化 Hive
  await Hive.initFlutter();

  // 打开 settings box（用于主题偏好持久化）
  final settingsBox = await Hive.openBox('settings');

  // 创建 Repository 并初始化（含旧数据迁移）
  final transactionRepository = TransactionRepository();
  await transactionRepository.init();

  // 创建同步队列并初始化（用于离线编辑暂存）
  final syncQueue = SyncQueue();
  await syncQueue.init();

  // 创建 Mock 同步服务（后续替换为真实 API 服务）
  final syncService = MockSyncService();

  runApp(HomeBookApp(
    transactionRepository: transactionRepository,
    syncService: syncService,
    syncQueue: syncQueue,
    settingsBox: settingsBox,
  ));
}

/// HomeBook 应用根组件
///
/// 通过 [MultiProvider] 注入 [TransactionProvider] 和 [ThemeProvider]。
class HomeBookApp extends StatelessWidget {
  final TransactionRepository transactionRepository;
  final SyncService syncService;
  final SyncQueue syncQueue;
  final Box settingsBox;

  const HomeBookApp({
    super.key,
    required this.transactionRepository,
    required this.syncService,
    required this.syncQueue,
    required this.settingsBox,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => TransactionProvider(
            repository: transactionRepository,
            syncService: syncService,
            syncQueue: syncQueue,
          )..loadTransactions(),
        ),
        ChangeNotifierProvider(
          create: (context) => ThemeProvider(settingsBox: settingsBox),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: 'HomeBook',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            home: const MainScreen(),
          );
        },
      ),
    );
  }
}

/// 主界面 - 底部导航栏切换三个页面
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    const StatsScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '首页',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: '统计',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: '我的',
          ),
        ],
      ),
    );
  }
}
