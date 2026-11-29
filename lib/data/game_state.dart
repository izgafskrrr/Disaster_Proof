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
    notifyListeners();
  }

  void clear() {
    house = HouseData(gridSize);
    notifyListeners();
  }

  // ---------- เครื่องมือ ----------
  void selectPart(PartType p) {
    part = p;
    demolish = false;
    final allowed = partSpec(p).materials;
    if (!allowed.contains(material)) material = allowed.first;
    notifyListeners();
  }

  void selectMaterial(String id) {
    material = id;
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
    final n = gridSize;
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
    return _put(part == PartType.floor ? house.floors : house.roofs, idx,
        _current);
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
    list[idx] = p;
    notifyListeners();
    return null;
  }

  void _demolishAt(GridTap t) {
    final r = t.hit;
    if (r == null) return;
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
    await p.setString(
        _savesKey, jsonEncode(l.map((e) => e.toJson()).toList()));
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
