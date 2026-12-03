import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/scoring.dart';
import 'game_data.dart';
import 'house.dart';

/// บ้านที่บันทึกไว้ใน My House
class SavedHouse {
  final String id;
  final String name;
  final HouseData house;
  const SavedHouse(this.id, this.name, this.house);

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'house': house.toJson()};

  static SavedHouse? fromJson(Object? j, int n) {
    if (j is! Map) return null;
    final id = j['id'];
    final name = j['name'];
    final hj = j['house'];
    if (id is! String || name is! String || hj is! Map) return null;
    final h = HouseData.fromJson(Map<String, dynamic>.from(hj), n);
    if (h == null) return null;
    return SavedHouse(id, name, h);
  }
}

class GameState extends ChangeNotifier {
  static const gridSize = 6;
  static const budgetTotal = 600;
  static const _savesKey = 'saved_houses_v3';

  HouseData house = HouseData(gridSize);
  int budget = budgetTotal;
  int gems = 60;

  PartType part = PartType.floor;
  String material = 'wood';
  RoofShape roofShape = RoofShape.gable;
  int roofDir = 0;
  bool demolish = false;

  /// มุมมอง 0..3 (หมุนทีละ 90 องศา)
  int rotation = 0;

  /// บ้านที่กำลังแก้ไขมาจาก My House (null = บ้านใหม่ที่ยังไม่เคยบันทึก)
  String? currentSaveId;

  DisasterType? disaster;
  ScoreResult? lastResult;

  int get spent => house.cost;
  int get coins => budget - spent;
  int get placedCount => house.count;
  bool get canTest => placedCount >= 1 && coins >= 0;

  /// เริ่มสร้างบ้านหลังใหม่
  void startNew() {
    house = HouseData(gridSize);
    budget = budgetTotal;
    currentSaveId = null;
    disaster = null;
    rotation = 0;
    part = PartType.floor;
    material = 'wood';
    demolish = false;
    lastResult = null;
    preview = null;
    _dragFrom = null;
    _history.clear();
    notifyListeners();
  }

  void clear() {
    if (house.count > 0) _snapshot();
    house = HouseData(gridSize);
    notifyListeners();
  }

  // ---------- ย้อนกลับ ----------
  final List<HouseData> _history = [];
  bool get canUndo => _history.isNotEmpty;

  void _snapshot() {
    _history.add(house.clone());
    if (_history.length > 40) _history.removeAt(0);
  }

  void undo() {
    if (_history.isEmpty) return;
    house = _history.removeLast();
    preview = null;
    notifyListeners();
  }

  // ---------- เครื่องมือ ----------

  /// ชนิดย่อยที่เลือกล่าสุดของแต่ละกลุ่มวัสดุ
  final Map<String, String> _lastVariant = {};

  String get family => materialById(material).family;

  void selectPart(PartType p) {
    part = p;
    demolish = false;
    final allowed = partSpec(p).materials;
    if (!allowed.contains(family)) {
      material = _lastVariant[allowed.first] ?? allowed.first;
    }
    notifyListeners();
  }

  void selectFamily(String fam) {
    material = _lastVariant[fam] ?? fam;
    demolish = false;
    notifyListeners();
  }

  void selectMaterial(String id) {
    material = id;
    _lastVariant[materialById(id).family] = id;
    demolish = false;
    notifyListeners();
  }

  void selectRoofShape(RoofShape s) {
    roofShape = s;
    demolish = false;
    notifyListeners();
  }

  void rotateRoofDir() {
    roofDir = (roofDir + 1) % 4;
    notifyListeners();
  }

  void toggleDemolish() {
    demolish = !demolish;
    notifyListeners();
  }

  void rotate(int dir) {
    rotation = (rotation + dir + 4) % 4;
    notifyListeners();
  }

  Piece get _current => Piece(part, material, roofShape, roofDir);

  // ---------- วาง / รื้อ ----------

  /// จัดการการแตะบนตาราง คืนข้อความเตือนถ้าวางไม่ได้
  String? handleTap(GridTap t) {
    if (demolish) {
      _demolishAt(t);
      return null;
    }
    final hit = t.hit;

    if (part == PartType.floor || part == PartType.roof) {
      var cx = t.gx.floor();
      var cy = t.gy.floor();
      // แตะที่หลังคาเดิมโดยตรง = เลือกช่องของหลังคานั้น
      if (part == PartType.roof && hit != null && hit.kind == 1) {
        cx = hit.i;
        cy = hit.j;
      }
      if (!house.inCell(cx, cy)) return null;
      if (part == PartType.roof) return _roofRoom(cx, cy);
      return _placeCell(cx, cy);
    }

    // ผนัง ประตู หน้าต่าง: ใช้เส้นขอบที่ใกล้จุดแตะบนพื้นที่สุด
    // แต่ถ้าแตะโดนตัวผนังเดิม (อยู่ห่างจากเส้นบนพื้น) ให้ต่อขึ้นไปบนผนังนั้น
    final near = _nearestEdge(t.gx, t.gy);
    EdgeRef? target;
    if (near != null && (near.$2 <= 0.25 || hit == null || hit.kind != 2)) {
      target = near.$1;
    } else if (hit != null && hit.kind == 2) {
      target = EdgeRef(hit.axis, hit.i, hit.j);
    }
    if (target == null) return null;
    return _placeEdge(target);
  }

  /// เส้นขอบที่ใกล้ที่สุดพร้อมระยะห่าง (หน่วยเป็นช่อง)
  (EdgeRef, double)? _nearestEdge(double gx, double gy) {
    const n = gridSize;
    if (gx < -0.4 || gy < -0.4 || gx > n + 0.4 || gy > n + 0.4) return null;
    final dx = (gx - gx.roundToDouble()).abs();
    final dy = (gy - gy.roundToDouble()).abs();
    if (min(dx, dy) > 0.4) return null;
    if (dx <= dy) {
      final i = gx.round().clamp(0, n).toInt();
      final j = gy.floor().clamp(0, n - 1).toInt();
      return (EdgeRef(0, i, j), dx);
    } else {
      final j = gy.round().clamp(0, n).toInt();
      final i = gx.floor().clamp(0, n - 1).toInt();
      return (EdgeRef(1, i, j), dy);
    }
  }

  String? _placeCell(int x, int y) {
    final idx = house.cellIdx(x, y);
    if (part == PartType.roof && house.floors[idx] == null) {
      return 'ต้องมีพื้นก่อนจึงจะวางหลังคาได้';
    }
    return _put(
        part == PartType.floor ? house.floors : house.roofs, idx, _current);
  }

  String? _placeEdge(EdgeRef e) {
    if (!house.edgeSupported(e.axis, e.i, e.j)) {
      return 'วางติดกับพื้นบ้านเท่านั้น (ต้องมีพื้นก่อน)';
    }
    final stack = house.edges(e.axis)[house.edgeIdx(e.axis, e.i, e.j)];
    final p = _current;
    if (part == PartType.door && stack.isNotEmpty) {
      return 'ประตูวางได้เฉพาะระดับล่างสุดของผนัง';
    }
    if (stack.length >= HouseData.maxLevels) {
      return 'ผนังสูงสุด ${HouseData.maxLevels} ระดับแล้ว';
    }
    if (coins < p.cost) return 'เหรียญไม่พอสำหรับชิ้นส่วนนี้';
    _snapshot();
    stack.add(p);
    notifyListeners();
    return null;
  }

  /// พื้น/หลังคา: หักเหรียญทันที ถ้ามีของเดิมอยู่จะเป็นการเปลี่ยน (คืนราคาเดิมแล้วหักราคาใหม่)
  String? _put(List<Piece?> list, int idx, Piece p) {
    final old = list[idx];
    if (old != null && old.same(p)) return null;
    if (coins + (old?.cost ?? 0) < p.cost) {
      return 'เหรียญไม่พอสำหรับชิ้นส่วนนี้';
    }
    _snapshot();
    list[idx] = p;
    notifyListeners();
    return null;
  }

  void _demolishAt(GridTap t) {
    final r = t.hit;
    if (r == null) return;
    _snapshot();
    switch (r.kind) {
      case 0:
        house.floors[house.cellIdx(r.i, r.j)] = null;
      case 1:
        house.roofs[house.cellIdx(r.i, r.j)] = null;
      default:
        // รื้อชิ้นที่แตะ และชิ้นที่ซ้อนอยู่ด้านบนทั้งหมด
        final stack = house.edges(r.axis)[house.edgeIdx(r.axis, r.i, r.j)];
        if (r.level < stack.length) stack.removeRange(r.level, stack.length);
    }
    house.cleanup();
    notifyListeners();
  }

  // ---------- ลากเพื่อวางหลายชิ้น (เหมือนเกมสร้างบ้าน) ----------

  /// เงาตัวอย่างของสิ่งที่จะวางขณะลาก
  BuildPreview? preview;
  (double, double)? _dragFrom;
  (double, double) _dragTo = (0, 0);

  void dragStart(double gx, double gy) {
    _dragFrom = (gx, gy);
    _dragTo = (gx, gy);
    preview = _plan()?.preview;
    notifyListeners();
  }

  void dragUpdate(double gx, double gy) {
    if (_dragFrom == null) return;
    _dragTo = (gx, gy);
    preview = _plan()?.preview;
    notifyListeners();
  }

  /// ปล่อยนิ้ว: วางทั้งหมดที่อยู่ในเงา คืนข้อความเตือนถ้าวางไม่ได้
  String? dragEnd() {
    if (_dragFrom == null) return null;
    final plan = _plan();
    _dragFrom = null;
    preview = null;
    if (plan == null) {
      // ลากสั้นมาก/ชิ้นที่ลากไม่ได้ (ประตู) = ถือว่าแตะที่จุดปล่อยนิ้ว
      notifyListeners();
      return handleTap(GridTap(_dragTo.$1, _dragTo.$2, null));
    }
    return _apply(plan);
  }

  /// ทิศสันหลังคาจั่วตามแนวยาวของพื้นที่ (สันขนานด้านยาว)
  int _autoRoofDir(Iterable<(int, int)> cells) {
    if (roofShape != RoofShape.gable || cells.isEmpty) return roofDir;
    final xs = cells.map((c) => c.$1);
    final ys = cells.map((c) => c.$2);
    final w = xs.reduce(max) - xs.reduce(min) + 1;
    final h = ys.reduce(max) - ys.reduce(min) + 1;
    if (w == h) return roofDir;
    return w > h ? 0 : 1;
  }

  _Plan _cellPlan(List<(int, int)> cells, {List<(int, int)>? shown}) {
    final isRoof = part == PartType.roof;
    final list = isRoof ? house.roofs : house.floors;
    final dir = isRoof ? _autoRoofDir(cells) : roofDir;
    final p = Piece(part, material, roofShape, dir);
    final todo = <(int, int)>[];
    var cost = 0;
    for (final c in cells) {
      final old = list[house.cellIdx(c.$1, c.$2)];
      if (old != null && old.same(p)) continue;
      todo.add(c);
      cost += p.cost - (old?.cost ?? 0);
    }
    String? err;
    if (isRoof && cells.isEmpty) err = 'ต้องมีพื้นก่อนจึงจะวางหลังคาได้';
    if (err == null && cost > coins) {
      err = 'เหรียญไม่พอ (ต้องใช้ $cost มี $coins)';
    }
    return _Plan(
      piece: p,
      cells: todo,
      cost: cost,
      error: err,
      preview:
          BuildPreview(cells: shown ?? cells, ok: err == null, raised: isRoof),
    );
  }

  _Plan? _plan() {
    final from = _dragFrom;
    if (from == null) return null;
    const n = gridSize;
    int cl(double v) => v.floor().clamp(0, n - 1).toInt();
    final x0 = min(cl(from.$1), cl(_dragTo.$1));
    final x1 = max(cl(from.$1), cl(_dragTo.$1));
    final y0 = min(cl(from.$2), cl(_dragTo.$2));
    final y1 = max(cl(from.$2), cl(_dragTo.$2));
    final rect = [
      for (var y = y0; y <= y1; y++)
        for (var x = x0; x <= x1; x++) (x, y)
    ];
    if (demolish) {
      // รื้อทุกอย่างในพื้นที่สี่เหลี่ยม (พื้น หลังคา และผนังบนเส้นในพื้นที่รวมขอบ)
      return _Plan(
        piece: _current,
        cells: rect,
        edges: [
          for (var i = x0; i <= x1 + 1; i++)
            for (var j = y0; j <= y1; j++) EdgeRef(0, i, j),
          for (var j = y0; j <= y1 + 1; j++)
            for (var i = x0; i <= x1; i++) EdgeRef(1, i, j),
        ],
        cost: 0,
        remove: true,
        preview: BuildPreview(cells: rect, removing: true),
      );
    }
    if (part == PartType.floor || part == PartType.roof) {
      if (part == PartType.floor) return _cellPlan(rect);
      final floored = rect.where((c) => house.hasFloor(c.$1, c.$2)).toList();
      return _cellPlan(floored, shown: floored.isEmpty ? rect : null);
    }
    if (part == PartType.door) return null;

    // ผนัง/หน้าต่าง: จับจุดมุมตารางที่ใกล้ที่สุด แล้ววางตามเส้นตรงหรือรอบสี่เหลี่ยม
    int cr(double v) => v.round().clamp(0, n).toInt();
    final ax = cr(from.$1), ay = cr(from.$2);
    var bx = cr(_dragTo.$1), by = cr(_dragTo.$2);
    if (ax == bx && ay == by) return null;
    // ลากเกือบตรง (เบี้ยวไป 1 ช่อง) ให้ถือเป็นเส้นตรง ไม่ใช่การล้อมห้องแคบ ๆ
    final ddx = (bx - ax).abs(), ddy = (by - ay).abs();
    if (ddx == 1 && ddy >= 2) {
      bx = ax;
    } else if (ddy == 1 && ddx >= 2) {
      by = ay;
    }
    return _edgePlan(ax, ay, bx, by);
  }

  _Plan _edgePlan(int ax, int ay, int bx, int by) {
    final x0 = min(ax, bx), x1 = max(ax, bx);
    final y0 = min(ay, by), y1 = max(ay, by);
    final path = <EdgeRef>[];
    if (x0 != x1 || y0 != y1) {
      if (x0 == x1 || y0 != y1) {
        for (var j = y0; j < y1; j++) {
          path.add(EdgeRef(0, x0, j));
          if (x1 != x0) path.add(EdgeRef(0, x1, j));
        }
      }
      if (y0 == y1 || x0 != x1) {
        for (var i = x0; i < x1; i++) {
          path.add(EdgeRef(1, i, y0));
          if (y1 != y0) path.add(EdgeRef(1, i, y1));
        }
      }
    }
    final p = _current;
    final edges = <EdgeRef>[];
    final levels = <int>[];
    for (final e in path) {
      if (!house.edgeSupported(e.axis, e.i, e.j)) continue;
      final stack = house.edges(e.axis)[house.edgeIdx(e.axis, e.i, e.j)];
      if (stack.length >= HouseData.maxLevels) continue;
      edges.add(e);
      levels.add(stack.length);
    }
    final cost = edges.length * p.cost;
    String? err;
    if (edges.isEmpty) {
      err = 'วางติดกับพื้นบ้านเท่านั้น (ต้องมีพื้นก่อน)';
    } else if (cost > coins) {
      err = 'เหรียญไม่พอ (ต้องใช้ $cost มี $coins)';
    }
    final shownEdges = edges.isEmpty ? path : edges;
    return _Plan(
      piece: p,
      edges: edges,
      cost: cost,
      error: err,
      preview: BuildPreview(
        edges: shownEdges,
        levels: edges.isEmpty ? const [] : levels,
        ok: err == null,
      ),
    );
  }

  String? _apply(_Plan plan) {
    if (plan.error != null) return plan.error;
    if (plan.remove) {
      final hasAny = plan.cells.any((c) {
            final i = house.cellIdx(c.$1, c.$2);
            return house.floors[i] != null || house.roofs[i] != null;
          }) ||
          plan.edges.any((e) =>
              house.edges(e.axis)[house.edgeIdx(e.axis, e.i, e.j)].isNotEmpty);
      if (!hasAny) {
        notifyListeners();
        return null;
      }
      _snapshot();
      for (final c in plan.cells) {
        final i = house.cellIdx(c.$1, c.$2);
        house.floors[i] = null;
        house.roofs[i] = null;
      }
      for (final e in plan.edges) {
        house.edges(e.axis)[house.edgeIdx(e.axis, e.i, e.j)].clear();
      }
      house.cleanup();
      notifyListeners();
      return null;
    }
    if (plan.cells.isEmpty && plan.edges.isEmpty) {
      notifyListeners();
      return null;
    }
    _snapshot();
    final list = plan.piece.isRoof ? house.roofs : house.floors;
    for (final c in plan.cells) {
      list[house.cellIdx(c.$1, c.$2)] = plan.piece;
    }
    for (final e in plan.edges) {
      house.edges(e.axis)[house.edgeIdx(e.axis, e.i, e.j)].add(plan.piece);
    }
    if (plan.piece.isRoof) roofDir = plan.piece.dir;
    notifyListeners();
    return null;
  }

  /// แตะด้วยเครื่องมือหลังคา: มุงทั้งห้อง (ช่องที่มีพื้นต่อกันโดยไม่มีผนังกั้น)
  String? _roofRoom(int x, int y) {
    if (!house.hasFloor(x, y)) return 'ต้องมีพื้นก่อนจึงจะวางหลังคาได้';
    final seen = <int>{house.cellIdx(x, y)};
    final q = [(x, y)];
    final room = <(int, int)>[];
    while (q.isNotEmpty) {
      final c = q.removeLast();
      room.add(c);
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final nx = c.$1 + dx, ny = c.$2 + dy;
        if (!house.hasFloor(nx, ny)) continue;
        final idx = house.cellIdx(nx, ny);
        if (seen.contains(idx)) continue;
        // เส้นขอบระหว่างสองช่อง: มีผนังกั้น = คนละห้อง
        final e = dx != 0
            ? EdgeRef(0, max(c.$1, nx), c.$2)
            : EdgeRef(1, c.$1, max(c.$2, ny));
        if (house.edges(e.axis)[house.edgeIdx(e.axis, e.i, e.j)].isNotEmpty) {
          continue;
        }
        seen.add(idx);
        q.add((nx, ny));
      }
    }
    return _apply(_cellPlan(room));
  }

  void finishSimulation(DisasterType d) {
    disaster = d;
    lastResult = evaluate(house, budget, d);
    notifyListeners();
  }

  // ---------- My House (บันทึกได้หลายหลัง) ----------

  Future<List<SavedHouse>> loadSaves() async {
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString(_savesKey);
      if (s == null) return [];
      final l = jsonDecode(s);
      if (l is! List) return [];
      return l
          .map((e) => SavedHouse.fromJson(e, gridSize))
          .whereType<SavedHouse>()
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeSaves(List<SavedHouse> l) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_savesKey, jsonEncode(l.map((e) => e.toJson()).toList()));
  }

  Future<String> defaultName() async {
    final l = await loadSaves();
    return 'บ้านหลังที่ ${l.length + 1}';
  }

  /// บันทึกเป็นบ้านหลังใหม่
  Future<void> saveAsNew(String name) async {
    final l = await loadSaves();
    final s = SavedHouse(
        DateTime.now().microsecondsSinceEpoch.toString(), name, house.clone());
    l.add(s);
    await _writeSaves(l);
    currentSaveId = s.id;
    notifyListeners();
  }

  /// บันทึกทับบ้านหลังเดิมที่กำลังแก้ไข คืน false ถ้าไม่พบหลังเดิม
  Future<bool> overwriteSave() async {
    final id = currentSaveId;
    if (id == null) return false;
    final l = await loadSaves();
    final k = l.indexWhere((e) => e.id == id);
    if (k < 0) return false;
    l[k] = SavedHouse(id, l[k].name, house.clone());
    await _writeSaves(l);
    return true;
  }

  Future<void> renameSave(String id, String name) async {
    final l = await loadSaves();
    final k = l.indexWhere((e) => e.id == id);
    if (k < 0) return;
    l[k] = SavedHouse(id, name, l[k].house);
    await _writeSaves(l);
  }

  Future<void> deleteSave(String id) async {
    final l = await loadSaves();
    l.removeWhere((e) => e.id == id);
    await _writeSaves(l);
    if (currentSaveId == id) currentSaveId = null;
  }

  /// เปิดบ้านที่บันทึกไว้เพื่อแก้ไขต่อ
  void openSaved(SavedHouse s) {
    startNew();
    house = s.house.clone();
    currentSaveId = s.id;
    notifyListeners();
  }
}

final game = GameState();

/// ชุดชิ้นส่วนที่จะวางพร้อมกันจากการลาก/แตะมุงทั้งห้อง
class _Plan {
  final Piece piece;
  final List<(int, int)> cells;
  final List<EdgeRef> edges;
  final int cost;
  final String? error;
  final BuildPreview preview;

  /// true = รื้อทุกอย่างใน cells/edges แทนการวาง
  final bool remove;
  const _Plan({
    required this.piece,
    this.cells = const [],
    this.edges = const [],
    required this.cost,
    this.error,
    this.remove = false,
    required this.preview,
  });
}
