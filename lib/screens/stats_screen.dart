import 'package:flutter/material.dart';
import 'stats/category_stats_tab.dart';
import 'stats/trend_stats_tab.dart';

/// 统计页面 - 分类饼图和月度趋势折线图
///
/// 通过 TabBar 切换「分类」和「趋势」两个子页面
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

/// 统计页面状态
///
/// 管理分类统计和趋势统计两个 Tab 的切换。
class _StatsScreenState extends State<StatsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('统计'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '分类'),
            Tab(text: '趋势'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          CategoryStatsTab(),
          TrendStatsTab(),
        ],
      ),
    );
  }
}
