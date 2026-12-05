import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/house.dart';
import 'iso_grid.dart';
import 'ui.dart';

/// ฉากพื้นหลัง (bg_build.jpg) พร้อมตารางที่วาดทับบนพื้นดินกลางภาพ
/// ใช้ร่วมกันทั้งหน้าสร้างบ้านและหน้าจำลองภัยพิบัติ เพื่อให้ตำแหน่งตารางตรงกัน
class StageScene extends StatelessWidget {
  final HouseData house;
  final int rotation;
  final double Function(Piece)? damageOf;
  final void Function(GridTap tap)? onTap;
  final Offset shake;
  final void Function(double gx, double gy)? onDragStart;
  final void Function(double gx, double gy)? onDragUpdate;
  final VoidCallback? onDragEnd;
  final BuildPreview? preview;

  const StageScene({
    super.key,
    required this.house,
    required this.rotation,
    this.damageOf,
    this.onTap,
    this.shake = Offset.zero,
    this.onDragStart,
    this.onDragUpdate,
    this.onDragEnd,
    this.preview,
  });

  // ขนาดภาพพื้นหลังจริง และตำแหน่งกึ่งกลางพื้นดินที่ราบ (เป็นสัดส่วนของภาพ)
  static const _bgW = 440.0;
  static const _bgH = 956.0;
  static const _centerX = 0.495;
  static const _centerY = 0.50;
  static const _gridW = 0.99;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final h = c.maxHeight;
      // BoxFit.cover: คำนวณว่าภาพถูกขยายและเลื่อนอย่างไร
      final s = max(w / _bgW, h / _bgH);
      final ox = (w - _bgW * s) / 2;
      final oy = (h - _bgH * s) / 2;
      final gw = min(w * 0.96, _gridW * _bgW * s);
      final cx = ox + _centerX * _bgW * s;
      final cy = oy + _centerY * _bgH * s;
      final n = house.n;

      return Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(Img.bgBuild, fit: BoxFit.cover),
          Positioned(
            left: cx - gw / 2 + shake.dx,
            top: cy - IsoGeom.groundCenterY(gw, n) + shake.dy,
            width: gw,
            height: IsoGeom.heightFor(gw, n),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: KeyedSubtree(
                key: ValueKey(rotation),
                child: IsoGrid(
                  house: house,
                  rotation: rotation,
                  damageOf: damageOf,
                  onTap: onTap,
                  onDragStart: onDragStart,
                  onDragUpdate: onDragUpdate,
                  onDragEnd: onDragEnd,
                  preview: preview,
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}
