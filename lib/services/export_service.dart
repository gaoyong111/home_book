import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/transaction.dart';

/// 数据导出服务
///
/// 支持将交易数据导出为 JSON 或 CSV 格式，
/// 并通过系统分享面板发送文件。
class ExportService {

    /// 导出为 JSON 字符串
    ///
    /// 金额保持原始值（分），每条交易包含完整字段。
    ///
    /// @param transactions 交易列表
    /// @returns 格式化后的 JSON 字符串
    static String exportToJson(List<Transaction> transactions) {
        final list = transactions.map((t) => t.toJson()).toList();
        return _prettyJsonEncode(list);
    }

    /// 导出为 CSV 字符串
    ///
    /// 表头：日期,类型,分类,金额(元),备注。
    /// 金额从分转为元显示，使用 UTF-8 BOM 头确保 Excel 正确识别中文。
    ///
    /// @param transactions 交易列表
    /// @returns 带有 BOM 头的 CSV 字符串
    static String exportToCsv(List<Transaction> transactions) {
        const bom = '\uFEFF';
        const header = '日期,类型,分类,金额(元),备注';

        final rows = transactions.map((t) {
            final date = t.date.toIso8601String().split('T').first;
            final type = t.type == TransactionType.income ? '收入' : '支出';
            final amount = t.amountYuan.toStringAsFixed(2);
            // 转义备注中的逗号和引号
            final note = _escapeCsvField(t.title);
            return '$date,$type,${t.category},$amount,$note';
        }).join('\n');

        return '$bom$header\n$rows';
    }

    /// 通过系统分享面板分享文件
    ///
    /// 将内容写入临时目录后调用系统分享。
    ///
    /// @param content 文件内容
    /// @param fileName 文件名（不含扩展名）
    /// @param extension 文件扩展名（json/csv）
    static Future<void> shareFile(
        String content,
        String fileName,
        String extension,
    ) async {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/$fileName.$extension');
        await file.writeAsString(content, encoding: const Utf8Codec());

        await Share.shareXFiles(
            [XFile(file.path)],
            subject: '$fileName.$extension',
        );
    }

    /// 递归缩进格式化 JSON 编码
    ///
    /// 手动实现缩进格式化，避免依赖外部库。
    ///
    /// @param data 要编码的数据
    /// @returns 格式化的 JSON 字符串
    static String _prettyJsonEncode(Object data) {
        final buffer = StringBuffer();
        _writeJson(buffer, data, 0);
        return buffer.toString();
    }

    /// 递归写入 JSON 数据到 buffer
    ///
    /// @param buffer 字符串缓冲区
    /// @param data 当前数据节点
    /// @param indent 当前缩进层级
    static void _writeJson(
        StringBuffer buffer,
        Object data,
        int indent,
    ) {
        final pad = '    ' * indent;
        final padNext = '    ' * (indent + 1);

        if (data is Map<String, dynamic>) {
            if (data.isEmpty) {
                buffer.write('{}');
                return;
            }
            buffer.writeln('{');
            final entries = data.entries.toList();
            for (var i = 0; i < entries.length; i++) {
                final entry = entries[i];
                buffer.write('$padNext"${_escapeJsonString(entry.key)}": ');
                _writeJson(buffer, entry.value, indent + 1);
                if (i < entries.length - 1) {
                    buffer.writeln(',');
                } else {
                    buffer.writeln();
                }
            }
            buffer.write('$pad}');
        } else if (data is List) {
            if (data.isEmpty) {
                buffer.write('[]');
                return;
            }
            buffer.writeln('[');
            for (var i = 0; i < data.length; i++) {
                buffer.write(padNext);
                _writeJson(buffer, data[i], indent + 1);
                if (i < data.length - 1) {
                    buffer.writeln(',');
                } else {
                    buffer.writeln();
                }
            }
            buffer.write('$pad]');
        } else if (data is String) {
            buffer.write('"${_escapeJsonString(data)}"');
        } else if (data is num || data is bool) {
            buffer.write(data.toString());
        } else if (data == null) {
            buffer.write('null');
        }
    }

    /// 转义 JSON 字符串中的特殊字符
    ///
    /// @param s 原始字符串
    /// @returns 转义后的字符串
    static String _escapeJsonString(String s) {
        return s
            .replaceAll('\\', '\\\\')
            .replaceAll('"', '\\"')
            .replaceAll('\n', '\\n')
            .replaceAll('\r', '\\r')
            .replaceAll('\t', '\\t');
    }

    /// 转义 CSV 字段中的特殊字符
    ///
    /// 如果字段包含逗号、引号或换行，则用双引号包裹并将内部引号双写。
    ///
    /// @param field 原始字段值
    /// @returns 转义后的字段值
    static String _escapeCsvField(String field) {
        if (field.contains(',') || field.contains('"') || field.contains('\n')) {
            return '"${field.replaceAll('"', '""')}"';
        }
        return field;
    }
}
