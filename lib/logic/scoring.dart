import '../data/game_data.dart';
import '../data/house.dart';

class ScoreResult {
  final DisasterType disaster;
  final int total;
  final int strength;
  final int value;
  final int design;
  final String advice;
  const ScoreResult({
    required this.disaster,
    required this.total,
    required this.strength,
    required this.value,
    required this.design,
    required this.advice,
  });
}

/// ค่าความแข็งแรงเฉลี่ยของบ้านต่อภัยพิบัติที่เลือก (0-100)
/// ถ่วงน้ำหนักตามชนิดชิ้นส่วน เช่น หลังคาสำคัญกับพายุ พื้นสำคัญกับน้ำท่วม
double houseStrength(HouseData h, DisasterType d) {
  var sumW = 0.0;
  var sum = 0.0;
  for (final p in h.pieces) {
    final w = partSpec(p.part).weight[d]!;
    sumW += w;
    sum += w * p.resist(d);
  }
  return sumW == 0 ? 0.0 : sum / sumW;
}

class _Stats {
  int floorCount = 0;
  int roofed = 0;
  int perimeter = 0;
  int filled = 0;
  int doors = 0;
  int windows = 0;
}

_Stats _stats(HouseData h) {
  final s = _Stats();
  for (var i = 0; i < h.n * h.n; i++) {
    if (h.floors[i] != null) {
      s.floorCount++;
      if (h.roofs[i] != null) s.roofed++;
    }
  }
  for (var axis = 0; axis < 2; axis++) {
    for (var a = 0; a <= h.n; a++) {
      for (var b = 0; b < h.n; b++) {
        final i = axis == 0 ? a : b;
        final j = axis == 0 ? b : a;
        final bool f1;
        final bool f2;
        if (axis == 0) {
          f1 = h.hasFloor(i - 1, j);
          f2 = h.hasFloor(i, j);
        } else {
          f1 = h.hasFloor(i, j - 1);
          f2 = h.hasFloor(i, j);
        }
        final stack = h.edges(axis)[h.edgeIdx(axis, i, j)];
        if (f1 != f2) {
          s.perimeter++;
          if (stack.isNotEmpty) s.filled++;
        }
        for (final piece in stack) {
          if (piece.part == PartType.door) s.doors++;
          if (piece.part == PartType.window) s.windows++;
        }
      }
    }
  }
  return s;
}

double _design(_Stats s) {
  if (s.floorCount == 0) return 0;
  final enclosed = s.perimeter == 0 ? 0.0 : s.filled / s.perimeter;
  final roofCover = s.roofed / s.floorCount;
  return 40 * enclosed +
      30 * roofCover +
      (s.doors > 0 ? 15 : 0) +
      (s.windows > 0 ? 15 : 0);
}

ScoreResult evaluate(HouseData h, int budget, DisasterType d) {
  final strength = houseStrength(h, d);
  final stats = _stats(h);

  final spent = h.cost;
  final budgetLeft =
      budget <= 0 ? 0.0 : (1 - spent / budget).clamp(0.0, 1.0).toDouble();
  final value = 100 * (0.5 * budgetLeft + 0.5 * strength / 100);
  final design = _design(stats);

  final total = (0.5 * strength + 0.25 * value + 0.25 * design).round();

  return ScoreResult(
    disaster: d,
    total: total.clamp(0, 100).toInt(),
    strength: strength.round(),
    value: value.round(),
    design: design.round(),
    advice: _advice(h, stats, strength, d),
  );
}

String _advice(HouseData h, _Stats s, double strength, DisasterType d) {
  if (h.count == 0) return 'ยังไม่ได้สร้างบ้าน ลองวางพื้น ผนัง และหลังคาก่อน';
  final info = disasterInfo(d);
  final tips = <String>[];

  // ความสมบูรณ์ของบ้าน (ส่งผลต่อคะแนนการออกแบบ)
  if (s.floorCount == 0) {
    tips.add('ยังไม่มีพื้นบ้าน วางพื้นก่อนแล้วค่อยสร้างผนังและหลังคา');
  } else if (s.perimeter > 0 && s.filled < s.perimeter) {
    tips.add('ผนังยังไม่ล้อมรอบพื้นบ้าน (${s.filled}/${s.perimeter} ด้าน)');
  } else if (s.roofed < s.floorCount) {
    tips.add('ยังปิดหลังคาไม่ครบทุกช่อง');
  } else if (s.doors == 0) {
    tips.add('บ้านยังไม่มีประตู');
  }

  // วัสดุที่เป็นจุดอ่อนของภัยพิบัตินี้
  final deficit = <String, double>{};
  for (final p in h.pieces) {
    final w = partSpec(p.part).weight[d]!;
    deficit[p.material] = (deficit[p.material] ?? 0) + w * (100 - p.resist(d));
  }
  String? worstId;
  var worstVal = -1.0;
  deficit.forEach((id, v) {
    if (v > worstVal) {
      worstVal = v;
      worstId = id;
    }
  });
  MaterialSpec best = materialById('concrete');
  for (final m in materials.where((m) => m.family != 'glass')) {
    // (เทียบทุกชนิดย่อยที่ใช้ทำโครงสร้างได้)
    if (m.resist[d]! > best.resist[d]!) best = m;
  }
  if (worstId != null && strength < 75) {
    final w = materialById(worstId!);
    if (w.resist[d]! < best.resist[d]!) {
      tips.add('${w.name}อ่อนต่อ${info.name} (${w.resist[d]}/100) '
          'ลองเปลี่ยนบางส่วนเป็น${best.name} (${best.resist[d]}/100)');
    }
  }

  if (tips.isEmpty) {
    return strength >= 75
        ? 'บ้านรับมือ${info.name}ได้ดีมาก! ลองลดงบเพื่อเพิ่มคะแนนความคุ้มค่า'
        : 'วัสดุเหมาะกับ${info.name}แล้ว ลองใช้งบให้คุ้มขึ้น';
  }
  return tips.join('\n');
}
