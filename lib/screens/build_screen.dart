import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/game_data.dart';
import '../data/game_state.dart';
import '../data/house.dart';
import '../widgets/iso_grid.dart';
import '../widgets/stage.dart';
import '../widgets/ui.dart';
import 'disaster_select_screen.dart';

class BuildScreen extends StatelessWidget {
  const BuildScreen({super.key});

  void _onTap(BuildContext context, GridTap t) {
    final msg = game.handleTap(t);
    if (msg != null) showMsg(context, msg);
  }

  void _confirm(BuildContext context) {
    if (game.placedCount < 1) {
      showMsg(context, 'วางชิ้นส่วนบ้านอย่างน้อย 1 ชิ้นก่อนทดสอบ');
      return;
    }
    if (!game.canTest) {
      showMsg(context, 'งบประมาณเกินกำหนด');
      return;
    }
    // สร้างบ้านเสร็จแล้ว ค่อยเลือกภัยพิบัติ (เลือกรอบเดียวตอนทดสอบ)
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const DisasterSelectScreen()));
  }

  // ---------- บันทึก (My House หลายหลัง) ----------

  Future<String?> _askName(BuildContext context, String initial) {
    final ctrl = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('ตั้งชื่อบ้าน'),
        content: TextField(controller: ctrl, autofocus: true, maxLength: 24),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('ยกเลิก')),
          FilledButton(
            onPressed: () {
              final t = ctrl.text.trim();
              Navigator.pop(c, t.isEmpty ? initial : t);
            },
            child: const Text('บันทึก'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveNew(BuildContext context) async {
    final initial = await game.defaultName();
    if (!context.mounted) return;
    final name = await _askName(context, initial);
    if (name == null) return;
    await game.saveAsNew(name);
    if (context.mounted) showMsg(context, 'บันทึก "$name" ลง My House แล้ว');
  }

  Future<void> _save(BuildContext context) async {
    if (game.placedCount < 1) {
      showMsg(context, 'ยังไม่มีแบบบ้านให้บันทึก');
      return;
    }
    if (game.currentSaveId == null) {
      await _saveNew(context);
      return;
    }
    // กำลังแก้บ้านที่เคยบันทึก: ให้เลือกทับหรือบันทึกเป็นหลังใหม่
    final choice = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('บันทึกแบบบ้าน'),
        content:
            const Text('ต้องการบันทึกทับหลังเดิม หรือบันทึกเป็นบ้านหลังใหม่?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('ยกเลิก')),
          TextButton(
              onPressed: () => Navigator.pop(c, 'new'),
              child: const Text('หลังใหม่')),
          FilledButton(
              onPressed: () => Navigator.pop(c, 'over'),
              child: const Text('บันทึกทับ')),
        ],
      ),
    );
    if (!context.mounted) return;
    if (choice == 'over') {
      final ok = await game.overwriteSave();
      if (!context.mounted) return;
      if (ok) {
        showMsg(context, 'อัปเดตบ้านเดิมแล้ว');
      } else {
        await _saveNew(context);
      }
    } else if (choice == 'new') {
      await _saveNew(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: game,
        builder: (context, _) => Stack(
          fit: StackFit.expand,
          children: [
            StageScene(
              house: game.house,
              rotation: game.rotation,
              onTap: (t) => _onTap(context, t),
              onDragStart: game.dragStart,
              onDragUpdate: game.dragUpdate,
              onDragEnd: () {
                final msg = game.dragEnd();
                if (msg != null) showMsg(context, msg);
              },
              preview: game.preview,
            ),
            // เงาด้านบน/ล่างให้ UI อ่านง่าย
            const Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 150,
                child: _Fade(top: true)),
            const Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 340,
                child: _Fade(top: false)),
            SafeArea(
              child: Column(
                children: [
                  _hud(context),
                  const Expanded(child: SizedBox.shrink()),
                  _toolbar(context),
                  _palette(),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hud(BuildContext context) {
    final String hint;
    String? sub;
    if (game.demolish) {
      hint =
          'โหมดรื้อถอน: แตะชิ้นที่ต้องการลบ หรือลากเพื่อรื้อทุกอย่างในพื้นที่';
    } else {
      hint = partSpec(game.part).hint;
      if (game.part == PartType.roof) sub = roofSpec(game.roofShape).desc;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        children: [
          Row(
            children: [
              RoundIconButton(
                onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
                child: Image.asset(Img.iconHouse, width: 28),
              ),
              const Spacer(),
              CoinChip(
                icon: Img.iconSilver,
                text: '${game.coins}',
                textColor: game.coins < 0 ? Colors.redAccent : null,
              ),
              const SizedBox(width: 8),
              CoinChip(icon: Img.iconDiamond, text: '${game.gems}'),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(hint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: kOrange, fontSize: 12)),
                if (sub != null)
                  Text(sub,
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolbar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [
            RoundIconButton(
              onTap: () => game.rotate(-1),
              child: rotateIcon(flip: true),
            ),
            const SizedBox(width: 4),
            RoundIconButton(
              onTap: () => game.rotate(1),
              child: rotateIcon(),
            ),
            const SizedBox(width: 4),
            Opacity(
              opacity: game.canUndo ? 1 : 0.4,
              child: RoundIconButton(
                onTap: game.undo,
                child: const Icon(Icons.undo, color: Colors.white),
              ),
            ),
          ]),
          Row(children: [
            RoundIconButton(
              onTap: game.toggleDemolish,
              active: game.demolish,
              child: const Icon(Icons.delete_outline, color: Colors.white),
            ),
            const SizedBox(width: 4),
            RoundIconButton(
              onTap: game.clear,
              child: const Icon(Icons.restart_alt, color: Colors.white),
            ),
            const SizedBox(width: 4),
            RoundIconButton(
              onTap: () => _save(context),
              child: const Icon(Icons.save_outlined, color: Colors.white),
            ),
          ]),
          RoundIconButton(
            onTap: () => _confirm(context),
            highlight: true,
            child: const Icon(Icons.check, color: Colors.black87, size: 28),
          ),
        ],
      ),
    );
  }

  Widget _palette() {
    final spec = partSpec(game.part);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: FramePanel(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // แถว 1: ชนิดชิ้นส่วน
            Row(children: [
              for (final p in parts) Expanded(child: _partTab(p)),
            ]),
            // แถว 2 (เฉพาะหลังคา): ทรงหลังคา + ปุ่มหมุนทิศ
            if (game.part == PartType.roof && !game.demolish) ...[
              const SizedBox(height: 6),
              Row(children: [
                for (final r in roofShapes) Expanded(child: _roofChip(r)),
                Expanded(child: _roofDirChip()),
              ]),
            ],
            const SizedBox(height: 6),
            // กลุ่มวัสดุที่ใช้กับชิ้นส่วนนี้ได้
            Row(children: [
              for (final id in spec.materials)
                Expanded(child: _familyChip(familyById(id))),
            ]),
            const SizedBox(height: 4),
            // ชนิดย่อยของกลุ่มที่เลือก
            Row(children: [
              for (final m in variantsOf(game.family))
                Expanded(child: _materialChip(spec, m.id)),
            ]),
            _statsLine(materialById(game.material)),
          ],
        ),
      ),
    );
  }

  Widget _partTab(PartSpec p) {
    final selected = !game.demolish && game.part == p.type;
    return GestureDetector(
      onTap: () => game.selectPart(p.type),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: FramePanel(
          asset: Img.materialsFrame,
          padding: const EdgeInsets.symmetric(vertical: 6),
          borderColor: selected ? kOrange : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(p.icon, color: selected ? kOrange : kPanelText, size: 22),
              const SizedBox(height: 2),
              Text(p.name,
                  style: TextStyle(
                      color: selected ? kOrange : kPanelText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roofChip(RoofSpec r) {
    final selected = game.roofShape == r.shape;
    return GestureDetector(
      onTap: () => game.selectRoofShape(r.shape),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: FramePanel(
          asset: Img.materialsFrame,
          padding: const EdgeInsets.symmetric(vertical: 5),
          borderColor: selected ? kOrange : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(r.icon, color: selected ? kOrange : kPanelText, size: 20),
              Text(r.name,
                  style: TextStyle(
                      color: selected ? kOrange : kPanelText,
                      fontSize: 10,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  /// ลูกศรบอกทิศของหลังคา (จั่ว = แนวสัน, เพิง = ทิศที่ลาดลง) ตามมุมมองปัจจุบัน
  Widget _roofDirChip() {
    final usesDir = roofSpec(game.roofShape).usesDir;
    final gable = game.roofShape == RoofShape.gable;
    final dir = gable ? game.roofDir % 2 : game.roofDir;
    return Opacity(
      opacity: usesDir ? 1 : 0.35,
      child: GestureDetector(
        onTap: usesDir ? game.rotateRoofDir : null,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: FramePanel(
            asset: Img.materialsFrame,
            padding: const EdgeInsets.symmetric(vertical: 5),
            borderColor: usesDir ? kOrange : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.rotate(
                  angle: _dirAngle(dir, game.rotation),
                  child: Icon(gable ? Icons.swap_horiz : Icons.arrow_forward,
                      color: kPanelText, size: 20),
                ),
                const Text('ทิศ',
                    style: TextStyle(
                        color: kPanelText,
                        fontSize: 10,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// มุมของลูกศรบนหน้าจอ สำหรับทิศ dir (พิกัดตารางจริง) ที่มุมมอง rot
  double _dirAngle(int dir, int rot) {
    final dx = const [1, 0, -1, 0][dir % 4];
    final dy = const [0, 1, 0, -1][dir % 4];
    final (vx, vy) = switch (rot % 4) {
      1 => (-dy, dx),
      2 => (-dx, -dy),
      3 => (dy, -dx),
      _ => (dx, dy),
    };
    final sx = (vx - vy).toDouble();
    final sy = (vx + vy) * IsoGeom.thRatio;
    return atan2(sy, sx);
  }

  Widget _familyChip(MaterialFamily f) {
    final selected = !game.demolish && game.family == f.id;
    return GestureDetector(
      onTap: () => game.selectFamily(f.id),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: FramePanel(
          asset: Img.materialsFrame,
          padding: const EdgeInsets.symmetric(vertical: 4),
          borderColor: selected ? kOrange : null,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(f.icon, color: f.color, size: 18),
              const SizedBox(width: 4),
              Flexible(
                child: Text(f.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: selected ? kOrange : kPanelText,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// ค่าต้านทานภัยพิบัติของวัสดุที่เลือก
  Widget _statsLine(MaterialSpec m) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final d in disasters)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(d.icon, color: d.color, size: 14),
              const SizedBox(width: 2),
              Text('${m.resist[d.type]}',
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ]),
        ],
      ),
    );
  }

  Widget _materialChip(PartSpec spec, String id) {
    final m = materialById(id);
    final selected = !game.demolish && game.material == id;
    final cost = Piece(spec.type, id, game.roofShape, game.roofDir).cost;
    return GestureDetector(
      onTap: () => game.selectMaterial(id),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: FramePanel(
          asset: Img.materialsFrame,
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
          borderColor: selected ? kOrange : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 14,
                decoration: BoxDecoration(
                  color: m.color,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: Colors.black38),
                ),
              ),
              const SizedBox(height: 2),
              Text(m.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: kPanelText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(Img.iconSilver, width: 12),
                  const SizedBox(width: 2),
                  Text('$cost',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Fade extends StatelessWidget {
  final bool top;
  const _Fade({required this.top});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: top ? Alignment.topCenter : Alignment.bottomCenter,
            end: top ? Alignment.bottomCenter : Alignment.topCenter,
            colors: [
              Colors.black.withValues(alpha: 0.6),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }
}
