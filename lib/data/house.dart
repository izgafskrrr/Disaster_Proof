import 'dart:math';

import 'game_data.dart';

/// ชิ้นส่วนบ้าน 1 ชิ้น = ชนิดชิ้นส่วน + วัสดุ (หลังคามีทรงและทิศเพิ่ม)
class Piece {
  final PartType part;
  final String material;

  /// ใช้กับหลังคาเท่านั้น
  final RoofShape shape;

  /// ทิศของหลังคา 0..3 (จั่ว: แนวสัน 0 = ขนานแกน x, 1 = ขนานแกน y /
  /// เพิง: ทิศที่ลาดลง 0 = +x, 1 = +y, 2 = -x, 3 = -y)
  final int dir;

  const Piece(this.part, this.material,
      [this.shape = RoofShape.flat, this.dir = 0]);

  bool get isRoof => part == PartType.roof;
  MaterialSpec get spec => materialById(material);

  int get cost {
    var c = spec.cost * partSpec(part).costMul;
    if (isRoof) c *= roofSpec(shape).costMul;
    return max(1, c.round());
  }

  int resist(DisasterType d) {
    var r = spec.resist[d]!;
    if (isRoof) r += roofSpec(shape).bonus[d]!;
    return r < 0 ? 0 : (r > 100 ? 100 : r);
  }

  bool same(Piece o) =>
      part == o.part &&
      material == o.material &&
      (!isRoof || (shape == o.shape && dir == o.dir));

  /// หลังคา 2 ชิ้นนี้ต่อเนื่องเป็นผืนเดียวกันได้หรือไม่ (ทรงเดียวกัน ทิศเข้ากัน)
  bool joins(Piece o) {
    if (!isRoof || !o.isRoof || shape != o.shape) return false;
    return switch (shape) {
      RoofShape.gable => dir % 2 == o.dir % 2,
      RoofShape.shed => dir == o.dir,
      _ => true,
    };
  }

  String encode() => isRoof
      ? '${part.name}:$material:${shape.name}:$dir'
      : '${part.name}:$material';

  static Piece? decode(Object? s) {
    if (s is! String) return null;
    final f = s.split(':');
    if (f.length < 2) return null;
    PartType? part;
    for (final p in PartType.values) {
      if (p.name == f[0]) part = p;
    }
    if (part == null) return null;
    if (!materials.any((x) => x.id == f[1])) return null;
    if (part != PartType.roof) return Piece(part, f[1]);
    var shape = RoofShape.flat;
    if (f.length > 2) {
      for (final r in RoofShape.values) {
        if (r.name == f[2]) shape = r;
      }
    }
    final dir = f.length > 3 ? ((int.tryParse(f[3]) ?? 0) % 4) : 0;
    return Piece(part, f[1], shape, dir);
  }
}

/// ตำแหน่งเส้นขอบช่อง
/// axis 0: เส้นที่ x = i ยาวตาม y จาก j ถึง j+1
/// axis 1: เส้นที่ y = j ยาวตาม x จาก i ถึง i+1
class EdgeRef {
  final int axis;
  final int i;
  final int j;
  const EdgeRef(this.axis, this.i, this.j);
}

/// อ้างอิงชิ้นส่วนที่ถูกแตะ (kind 0 = พื้น, 1 = หลังคา, 2 = ผนัง/ประตู/หน้าต่าง)
/// level ใช้กับ kind 2 = ระดับความสูงของชิ้นในกองผนัง (0 = ล่างสุด)
class PieceRef {
  final int kind;
  final int axis;
  final int i;
  final int j;
  final int level;
  const PieceRef(this.kind, this.axis, this.i, this.j, [this.level = 0]);
}

/// ผลการแตะบนตาราง: gx,gy = จุดบนพื้นระดับ 0, hit = ชิ้นส่วนที่โดนแตะ
class GridTap {
  final double gx;
  final double gy;
  final PieceRef? hit;
  const GridTap(this.gx, this.gy, this.hit);
}

/// ข้อมูลบ้านทั้งหลัง
class HouseData {
  /// ผนังซ้อนกันได้สูงสุดกี่ระดับ
  static const maxLevels = 3;

  final int n;
  final List<Piece?> floors; // n*n
  final List<Piece?> roofs; // n*n

  /// เส้นขอบแต่ละเส้นเก็บเป็น "กอง" ชิ้นส่วนจากล่างขึ้นบน
  final List<List<Piece>> lineX; // (n+1)*n  index = i*n + j
  final List<List<Piece>> lineY; // (n+1)*n  index = j*n + i

  HouseData(this.n)
      : floors = List<Piece?>.filled(n * n, null),
        roofs = List<Piece?>.filled(n * n, null),
        lineX = List.generate((n + 1) * n, (_) => <Piece>[]),
        lineY = List.generate((n + 1) * n, (_) => <Piece>[]);

  HouseData._(this.n, this.floors, this.roofs, this.lineX, this.lineY);

  HouseData clone() => HouseData._(
        n,
        List.of(floors),
        List.of(roofs),
        lineX.map((s) => List<Piece>.of(s)).toList(),
        lineY.map((s) => List<Piece>.of(s)).toList(),
      );

  int cellIdx(int x, int y) => y * n + x;
  int edgeIdx(int axis, int i, int j) => axis == 0 ? i * n + j : j * n + i;
  List<List<Piece>> edges(int axis) => axis == 0 ? lineX : lineY;

  bool inCell(int x, int y) => x >= 0 && y >= 0 && x < n && y < n;
  bool hasFloor(int x, int y) => inCell(x, y) && floors[cellIdx(x, y)] != null;

  /// เส้นขอบต้องติดกับช่องที่มีพื้นอย่างน้อย 1 ฝั่ง
  bool edgeSupported(int axis, int i, int j) {
    if (axis == 0) return hasFloor(i - 1, j) || hasFloor(i, j);
    return hasFloor(i, j - 1) || hasFloor(i, j);
  }

  Iterable<Piece> get pieces sync* {
    for (final p in floors) {
      if (p != null) yield p;
    }
    for (final p in roofs) {
      if (p != null) yield p;
    }
    for (final s in lineX) {
      yield* s;
    }
    for (final s in lineY) {
      yield* s;
    }
  }

  int get count => pieces.length;
  int get cost => pieces.fold(0, (s, p) => s + p.cost);

  /// ลบชิ้นส่วนที่ไม่มีพื้นรองรับ (หลังคา ผนัง ประตู หน้าต่าง)
  void cleanup() {
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (roofs[cellIdx(x, y)] != null && floors[cellIdx(x, y)] == null) {
          roofs[cellIdx(x, y)] = null;
        }
      }
    }
    for (var axis = 0; axis < 2; axis++) {
      for (var a = 0; a <= n; a++) {
        for (var b = 0; b < n; b++) {
          final i = axis == 0 ? a : b;
          final j = axis == 0 ? b : a;
          if (!edgeSupported(axis, i, j)) {
            edges(axis)[edgeIdx(axis, i, j)].clear();
          }
        }
      }
    }
  }

  Map<String, dynamic> toJson() => {
        'n': n,
        'floors': floors.map((p) => p?.encode()).toList(),
        'roofs': roofs.map((p) => p?.encode()).toList(),
        'lineX': lineX.map((s) => s.map((p) => p.encode()).toList()).toList(),
        'lineY': lineY.map((s) => s.map((p) => p.encode()).toList()).toList(),
      };

  static HouseData? fromJson(Map<String, dynamic> j, int n) {
    if (j['n'] != n) return null;
    final h = HouseData(n);

    bool fillCells(List<Piece?> target, Object? src) {
      if (src is! List || src.length != target.length) return false;
      for (var i = 0; i < src.length; i++) {
        target[i] = Piece.decode(src[i]);
      }
      return true;
    }

    bool fillEdges(List<List<Piece>> target, Object? src) {
      if (src is! List || src.length != target.length) return false;
      for (var i = 0; i < src.length; i++) {
        final e = src[i];
        if (e is! List) continue;
        target[i]
          ..clear()
          ..addAll(e.map(Piece.decode).whereType<Piece>().take(maxLevels));
      }
      return true;
    }

    final ok = fillCells(h.floors, j['floors']) &&
        fillCells(h.roofs, j['roofs']) &&
        fillEdges(h.lineX, j['lineX']) &&
        fillEdges(h.lineY, j['lineY']);
    if (!ok) return null;
    h.cleanup();
    return h;
  }
}

/// ตัวอย่างสิ่งที่จะวางขณะลากนิ้ว (แสดงเป็นเงาสีเขียว/แดงบนตาราง)
class BuildPreview {
  /// ช่องที่จะปูพื้น/มุงหลังคา (x, y)
  final List<(int, int)> cells;

  /// เส้นขอบที่จะก่อผนัง/วางหน้าต่าง และระดับที่ชิ้นใหม่จะไปวาง
  final List<EdgeRef> edges;
  final List<int> levels;

  /// true = วางได้, false = วางไม่ได้ (เช่น เหรียญไม่พอ)
  final bool ok;

  /// true = โหมดรื้อถอน (เงาสีส้ม)
  final bool removing;

  /// true = วาดเงาที่ระดับหลังคา
  final bool raised;

  const BuildPreview({
    this.cells = const [],
    this.edges = const [],
    this.levels = const [],
    this.ok = true,
    this.raised = false,
    this.removing = false,
  });

  int edgeBase(EdgeRef e) {
    final k = edges.indexOf(e);
    return k < 0 || k >= levels.length ? 0 : levels[k];
  }
}
