import 'dart:io';

import 'package:flutter/material.dart';

import '../models/glimmer.dart';
import '../services/glimmer_store.dart';

/// 全部微光（只读）
///
/// 这是一个视角，不是管理界面。
/// 只能看，不能改。
class AllGlimmersPage extends StatefulWidget {
  const AllGlimmersPage({super.key});

  @override
  State<AllGlimmersPage> createState() => _AllGlimmersPageState();
}

class _AllGlimmersPageState extends State<AllGlimmersPage> {
  final _store = GlimmerStore();
  List<Glimmer> _glimmers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await _store.getAll();
    setState(() {
      _glimmers = all;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF999999)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          '全部微光',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 16,
            fontWeight: FontWeight.normal,
          ),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _glimmers.isEmpty
          ? const Center(
              child: Text(
                '还没有微光',
                style: TextStyle(color: Color(0xFFCCCCCC), fontSize: 16),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              itemCount: _glimmers.length,
              itemBuilder: (context, index) {
                final glimmer = _glimmers[index];
                return _buildReadOnlyCard(glimmer);
              },
            ),
    );
  }

  Widget _buildReadOnlyCard(Glimmer glimmer) {
    // 已实现的灵感有特殊边框
    final borderColor = glimmer.realized
        ? const Color(0xFFE8F5E9)
        : const Color(0xFFF0F0F0);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (glimmer.realized)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 14,
                    color: Color(0xFF66BB6A),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '已实现',
                    style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                  ),
                ],
              ),
            ),
          _buildContent(glimmer),
          const SizedBox(height: 8),
          Text(
            _formatDate(glimmer.createdAt),
            style: const TextStyle(fontSize: 12, color: Color(0xFFBBBBBB)),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(Glimmer glimmer) {
    switch (glimmer.type) {
      case GlimmerType.image:
        if (glimmer.mediaPath != null) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(glimmer.mediaPath!),
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          );
        }
        return const Text(
          '（图片已丢失）',
          style: TextStyle(color: Color(0xFFBBBBBB)),
        );

      default:
        return Text(
          glimmer.content,
          style: const TextStyle(
            fontSize: 16,
            height: 1.5,
            color: Color(0xFF555555),
          ),
        );
    }
  }

  String _formatDate(DateTime time) {
    return '${time.year}.${time.month}.${time.day}';
  }
}
