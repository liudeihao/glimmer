import 'dart:io';

import 'package:flutter/material.dart';

import '../models/glimmer.dart';
import '../services/glimmer_store.dart';

/// 已实现的灵感
///
/// 这是一个出口，不是管理界面。
/// 这些灵感已经「毕业」，不再浮现。
class RealizedGlimmersPage extends StatefulWidget {
  const RealizedGlimmersPage({super.key});

  @override
  State<RealizedGlimmersPage> createState() => _RealizedGlimmersPageState();
}

class _RealizedGlimmersPageState extends State<RealizedGlimmersPage> {
  final _store = GlimmerStore();
  List<Glimmer> _realized = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final realized = await _store.getRealizedGlimmers();
    setState(() {
      _realized = realized;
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
          '已实现',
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
          : _realized.isEmpty
          ? const Center(
              child: Text(
                '还没有实现的灵感\n\n右滑一条微光，让它毕业',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFFCCCCCC),
                  fontSize: 16,
                  height: 1.6,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              itemCount: _realized.length,
              itemBuilder: (context, index) {
                final glimmer = _realized[index];
                return _buildRealizedCard(glimmer);
              },
            ),
    );
  }

  Widget _buildRealizedCard(Glimmer glimmer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8F5E9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle,
                size: 14,
                color: Color(0xFF66BB6A),
              ),
              const SizedBox(width: 8),
              Text(
                '已实现',
                style: TextStyle(fontSize: 12, color: Colors.grey[400]),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
