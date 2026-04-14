import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/number_pad.dart';
import '../widgets/category_selector.dart';
import '../widgets/type_button.dart';

/// 新增/编辑交易页面 - 用户输入金额、选择分类和日期来记录一笔收支
///
/// 通过可选参数 [editingTransaction] 区分新增和编辑模式：
/// - 新增模式：标题显示「记一笔」，保存时调用 addTransaction
/// - 编辑模式：标题显示「编辑」，预填数据，保存时调用 updateTransaction
class AddTransactionScreen extends StatefulWidget {
  /// 要编辑的交易对象，为 null 时表示新增模式
  final Transaction? editingTransaction;

  const AddTransactionScreen({super.key, this.editingTransaction});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  TransactionType _type = TransactionType.expense;
  String _category = '餐饮';
  String _amount = '';
  final TextEditingController _remarkController = TextEditingController();
  DateTime _date = DateTime.now();

  /// 是否为编辑模式
  bool get _isEditing => widget.editingTransaction != null;

  @override
  void initState() {
    super.initState();
    // 编辑模式下预填数据
    if (widget.editingTransaction != null) {
      final t = widget.editingTransaction!;
      _type = t.type;
      _category = t.category;
      _amount = (t.amount / 100.0).toStringAsFixed(2);
      _date = t.date;
      _remarkController.text = t.title;
    }
  }

  @override
  void dispose() {
    _remarkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(isDark),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildTypeSelector(isDark),
                    _buildAmountDisplay(isDark),
                    _buildCategorySection(isDark),
                    _buildRemarkField(isDark),
                    _buildDateSelector(isDark),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            NumberPad(
              onKeyPressed: _onKeyPressed,
              onBackspace: _onBackspace,
              onClear: () => setState(() => _amount = ''),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建顶部导航栏（关闭、标题、保存按钮）
  Widget _buildHeader(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.close,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Text(
              _isEditing ? '编辑' : '记一笔',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
            ),
          ),
          TextButton(
            onPressed: _amount.isNotEmpty ? _save : null,
            child: Text(
              '保存',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _amount.isNotEmpty
                    ? (isDark ? AppColors.primaryLight : AppColors.primary)
                    : AppColors.textHint,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建收支类型选择器
  Widget _buildTypeSelector(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: TypeButton(
              label: '支出',
              icon: Icons.arrow_downward,
              isSelected: _type == TransactionType.expense,
              color: AppColors.expense,
              isDark: isDark,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _type = TransactionType.expense;
                  _category = '餐饮';
                });
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TypeButton(
              label: '收入',
              icon: Icons.arrow_upward,
              isSelected: _type == TransactionType.income,
              color: AppColors.income,
              isDark: isDark,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _type = TransactionType.income;
                  _category = '工资';
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 构建金额显示区域
  Widget _buildAmountDisplay(bool isDark) {
    final color = _type == TransactionType.expense ? AppColors.expense : AppColors.income;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: Row(
          key: ValueKey(_amount),
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¥',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _amount.isEmpty ? '0' : _amount,
              style: TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.bold,
                color: color,
                letterSpacing: -2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建分类选择区域
  Widget _buildCategorySection(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '选择分类',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          CategorySelector(
            type: _type,
            selectedCategory: _category,
            onCategorySelected: (cat) => setState(() => _category = cat),
          ),
        ],
      ),
    );
  }

  /// 构建备注输入框
  Widget _buildRemarkField(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: TextField(
        controller: _remarkController,
        decoration: InputDecoration(
          hintText: '添加备注...',
          prefixIcon: const Icon(Icons.edit_note),
          hintStyle: TextStyle(
            color: isDark ? AppColors.darkTextSecondary : AppColors.textHint,
          ),
        ),
        maxLines: 1,
        style: TextStyle(
          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
        ),
      ),
    );
  }

  /// 构建日期选择器
  Widget _buildDateSelector(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primary.withAlpha(isDark ? 51 : 26),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.calendar_today,
            color: isDark ? AppColors.primaryLight : AppColors.primary,
            size: 20,
          ),
        ),
        title: Text(
          '日期',
          style: TextStyle(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          '${_date.year}年${_date.month}月${_date.day}日',
          style: TextStyle(
            fontSize: 13,
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
        ),
        onTap: _selectDate,
      ),
    );
  }

  /// 处理数字键盘按键事件
  ///
  /// @param key 按键字符（数字或小数点）
  void _onKeyPressed(String key) {
    HapticFeedback.lightImpact();
    setState(() {
      if (key == '.' && _amount.contains('.')) return;
      if (_amount.contains('.') && _amount.split('.')[1].length >= 2) return;
      if (_amount.length >= 10) return;

      if (_amount == '0' && key != '.') {
        _amount = key;
      } else {
        _amount += key;
      }
    });
  }

  /// 处理退格键
  void _onBackspace() {
    HapticFeedback.lightImpact();
    setState(() {
      if (_amount.isNotEmpty) {
        _amount = _amount.substring(0, _amount.length - 1);
      }
    });
  }

  /// 打开日期选择器
  void _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  /// 保存交易记录
  ///
  /// 新增模式：生成新 ID，调用 addTransaction。
  /// 编辑模式：保留原 ID，调用 updateTransaction。
  void _save() {
    final amountInYuan = double.tryParse(_amount);
    if (amountInYuan == null || amountInYuan <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('请输入金额'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    // 将元转为分，避免浮点精度问题
    final amountInCents = (amountInYuan * 100).round();
    final provider = context.read<TransactionProvider>();

    if (_isEditing) {
      // 编辑模式：保留原 ID，更新其他字段
      final updated = Transaction(
        id: widget.editingTransaction!.id,
        title: _remarkController.text.isEmpty ? _category : _remarkController.text,
        amount: amountInCents,
        date: _date,
        type: _type,
        category: _category,
      );
      provider.updateTransaction(updated);

      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('已更新'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

      Navigator.pop(context, true);
    } else {
      // 新增模式：生成新 ID
      final transaction = Transaction(
        id: const Uuid().v4(),
        title: _remarkController.text.isEmpty ? _category : _remarkController.text,
        amount: amountInCents,
        date: _date,
        type: _type,
        category: _category,
      );
      provider.addTransaction(transaction);

      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已记录 ${_type == TransactionType.expense ? "支出" : "收入"} ¥$amountInYuan'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          backgroundColor: _type == TransactionType.expense
              ? AppColors.expense
              : AppColors.income,
        ),
      );

      Navigator.pop(context);
    }
  }
}
