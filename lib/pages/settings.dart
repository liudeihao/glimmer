import 'package:flutter/material.dart';

import '../services/settings.dart';

/// 设置页面
///
/// 极度克制：只包含不影响捕获的选项
/// 不允许出现任何"提高效率"的设置
class SettingsPage extends StatefulWidget {
  final Function(GlimmerSettings)? onSettingsChanged;

  const SettingsPage({super.key, this.onSettingsChanged});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  GlimmerSettings _settings = const GlimmerSettings();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = await GlimmerSettings.load();
    setState(() {
      _settings = settings;
      _loading = false;
    });
  }

  Future<void> _save(GlimmerSettings newSettings) async {
    setState(() => _settings = newSettings);
    await newSettings.save();
    // 实时通知主页更新
    widget.onSettingsChanged?.call(newSettings);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _settings.theme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _settings.theme.textColor),
          onPressed: () => Navigator.pop(context, _settings),
        ),
        title: Text(
          '设置',
          style: TextStyle(
            color: _settings.theme.textColor,
            fontSize: 16,
            fontWeight: FontWeight.normal,
          ),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                _buildSection(title: '外观', children: [_buildThemePresets()]),
                const SizedBox(height: 24),
                _buildSection(
                  title: '浮现',
                  children: [
                    _buildSliderItem(
                      label: '每次浮现数量',
                      value: _settings.emergeCount.toDouble(),
                      min: 1,
                      max: 10,
                      divisions: 9,
                      displayValue: '${_settings.emergeCount} 条',
                      onChanged: (v) =>
                          _save(_settings.copyWith(emergeCount: v.round())),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _buildSection(
                  title: '时间显示',
                  children: [
                    _buildSliderItem(
                      label: '相对时间范围',
                      value: _settings.relativeTimeHours.toDouble(),
                      min: 1,
                      max: 168,
                      divisions: 167,
                      displayValue: _formatHours(_settings.relativeTimeHours),
                      description: '超过此时间显示具体日期',
                      onChanged: (v) => _save(
                        _settings.copyWith(relativeTimeHours: v.round()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 48),
                // 关于
                Center(
                  child: Text(
                    '微光\n捕捉那些还没来得及成为想法的东西',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildThemePresets() {
    // 定义好看的预设组合
    final presets = [
      // 浅色的所有5种
      ('温暖', ThemeBrightness.light, GlimmerColorScheme.warm),
      ('清凉', ThemeBrightness.light, GlimmerColorScheme.cool),
      ('森林', ThemeBrightness.light, GlimmerColorScheme.forest),
      ('薰衣草', ThemeBrightness.light, GlimmerColorScheme.lavender),
      ('午夜', ThemeBrightness.light, GlimmerColorScheme.midnight),
      // 深色的只保留蓝色和紫色
      ('深蓝', ThemeBrightness.dark, GlimmerColorScheme.cool),
      ('深紫', ThemeBrightness.dark, GlimmerColorScheme.lavender),
    ];

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: presets.map((preset) {
        final (label, brightness, colorScheme) = preset;
        final isSelected =
            _settings.brightness == brightness &&
            _settings.colorScheme == colorScheme;
        final themeColor = ThemeColor(brightness, colorScheme);

        return GestureDetector(
          onTap: () => _save(
            _settings.copyWith(
              brightness: brightness,
              colorScheme: colorScheme,
            ),
          ),
          child: Container(
            width: 70,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: themeColor.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected
                    ? themeColor.primary
                    : _settings.theme.secondaryTextColor.withValues(alpha: 0.3),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: themeColor.primary,
                    shape: BoxShape.circle,
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : null,
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: isSelected
                        ? themeColor.primary
                        : _settings.theme.secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: _settings.theme.secondaryTextColor,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _settings.theme.cardBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSliderItem({
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String displayValue,
    required ValueChanged<double> onChanged,
    String? description,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 15, color: _settings.theme.textColor),
            ),
            Text(
              displayValue,
              style: TextStyle(
                fontSize: 14,
                color: _settings.theme.secondaryTextColor,
              ),
            ),
          ],
        ),
        if (description != null) ...[
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              color: _settings.theme.secondaryTextColor.withValues(alpha: 0.8),
            ),
          ),
        ],
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          activeColor: _settings.theme.primary,
          inactiveColor: _settings.theme.secondaryTextColor.withValues(
            alpha: 0.2,
          ),
          onChanged: onChanged,
        ),
      ],
    );
  }

  String _formatHours(int hours) {
    if (hours < 24) return '$hours 小时';
    final days = hours ~/ 24;
    if (days < 7) return '$days 天';
    return '${days ~/ 7} 周';
  }
}
