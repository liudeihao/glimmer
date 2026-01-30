import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

/// 亮度模式
enum ThemeBrightness { light, dark }

/// 颜色预设
enum GlimmerColorScheme {
  warm('温暖'),
  cool('清凉'),
  forest('森林'),
  lavender('薰衣草'),
  midnight('午夜');

  final String label;
  const GlimmerColorScheme(this.label);
}

/// 主题类 - 根据亮度和颜色生成具体的颜色值
class ThemeColor {
  final ThemeBrightness brightness;
  final GlimmerColorScheme color;

  const ThemeColor(this.brightness, this.color);

  /// 主色
  Color get primary {
    if (brightness == ThemeBrightness.light) {
      return switch (color) {
        GlimmerColorScheme.warm => const Color(0xFFFF9800),
        GlimmerColorScheme.cool => const Color(0xFF1976D2),
        GlimmerColorScheme.forest => const Color(0xFF388E3C),
        GlimmerColorScheme.lavender => const Color(0xFFAB47BC),
        GlimmerColorScheme.midnight => const Color(0xFF455A64),
      };
    } else {
      return switch (color) {
        GlimmerColorScheme.warm => const Color(0xFFD97706),
        GlimmerColorScheme.cool => const Color(0xFF0EA5E9),
        GlimmerColorScheme.forest => const Color(0xFF10B981),
        GlimmerColorScheme.lavender => const Color(0xFFA855F7),
        GlimmerColorScheme.midnight => const Color(0xFF171932),
      };
    }
  }

  /// 背景色
  Color get background {
    if (brightness == ThemeBrightness.light) {
      return switch (color) {
        GlimmerColorScheme.warm => const Color(0xFFFFF8F0),
        GlimmerColorScheme.cool => const Color(0xFFF0F7FF),
        GlimmerColorScheme.forest => const Color(0xFFF1F8F5),
        GlimmerColorScheme.lavender => const Color(0xFFFAF3FC),
        GlimmerColorScheme.midnight => const Color(0xFFF3F5F7),
      };
    } else {
      return switch (color) {
        GlimmerColorScheme.warm => const Color(0xFF1F1710),
        GlimmerColorScheme.cool => const Color(0xFF0F1821),
        GlimmerColorScheme.forest => const Color(0xFF0F2A1C),
        GlimmerColorScheme.lavender => const Color(0xFF231D3F),
        GlimmerColorScheme.midnight => const Color(0xFF0F1118),
      };
    }
  }

  /// 卡片背景色
  Color get cardBackground {
    if (brightness == ThemeBrightness.light) {
      return Colors.white;
    } else {
      return const Color(0xFF222536);
    }
  }

  /// 文字颜色
  Color get textColor {
    if (brightness == ThemeBrightness.light) {
      return const Color(0xFF333333);
    } else {
      return const Color(0xFFDDDDDD);
    }
  }

  /// 次要文字颜色
  Color get secondaryTextColor {
    if (brightness == ThemeBrightness.light) {
      return const Color(0xFF999999);
    } else {
      return const Color(0xFF888888);
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThemeColor &&
          runtimeType == other.runtimeType &&
          brightness == other.brightness &&
          color == other.color;

  @override
  int get hashCode => brightness.hashCode ^ color.hashCode;
}

/// 微光设置
///
/// 极度克制：只包含不影响捕获的选项
class GlimmerSettings {
  static const _fileName = 'settings.json';

  /// 每次浮现的灵感数量
  final int emergeCount;

  /// 多久之前的时间显示为相对时间（小时）
  /// 超过这个时间后显示具体日期
  final int relativeTimeHours;

  /// 亮度模式
  final ThemeBrightness brightness;

  /// 颜色方案
  final GlimmerColorScheme colorScheme;

  const GlimmerSettings({
    this.emergeCount = 3,
    this.relativeTimeHours = 24,
    this.brightness = ThemeBrightness.dark,
    this.colorScheme = GlimmerColorScheme.midnight,
  });

  /// 获取主题颜色
  ThemeColor get theme => ThemeColor(brightness, colorScheme);

  static Future<File> get _file async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  /// 加载设置
  static Future<GlimmerSettings> load() async {
    try {
      final file = await _file;
      if (await file.exists()) {
        final content = await file.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        return GlimmerSettings(
          emergeCount: json['emergeCount'] as int? ?? 3,
          relativeTimeHours: json['relativeTimeHours'] as int? ?? 24,
          brightness: json['brightness'] == 'light'
              ? ThemeBrightness.light
              : ThemeBrightness.dark,
          colorScheme: GlimmerColorScheme.values.firstWhere(
            (c) => c.name == json['colorScheme'],
            orElse: () => GlimmerColorScheme.midnight,
          ),
        );
      }
    } catch (e) {
      // 静默失败
    }
    return const GlimmerSettings();
  }

  /// 保存设置
  Future<void> save() async {
    final file = await _file;
    final content = jsonEncode({
      'emergeCount': emergeCount,
      'relativeTimeHours': relativeTimeHours,
      'brightness': brightness == ThemeBrightness.light ? 'light' : 'dark',
      'colorScheme': colorScheme.name,
    });
    await file.writeAsString(content);
  }

  /// 复制并修改
  GlimmerSettings copyWith({
    int? emergeCount,
    int? relativeTimeHours,
    ThemeBrightness? brightness,
    GlimmerColorScheme? colorScheme,
  }) {
    return GlimmerSettings(
      emergeCount: emergeCount ?? this.emergeCount,
      relativeTimeHours: relativeTimeHours ?? this.relativeTimeHours,
      brightness: brightness ?? this.brightness,
      colorScheme: colorScheme ?? this.colorScheme,
    );
  }
}
