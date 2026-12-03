import 'package:flutter_test/flutter_test.dart';

import 'package:disasterproof/data/game_data.dart';
import 'package:disasterproof/data/game_state.dart';
import 'package:disasterproof/data/house.dart';

void main() {
  test('every material family has variants and base id matches family', () {
    for (final f in materialFamilies) {
      final v = variantsOf(f.id);
      expect(v.length, greaterThanOrEqualTo(3));
      expect(v.first.id, f.id);
    }
    for (final p in parts) {
      for (final fam in p.materials) {
        expect(materialFamilies.any((f) => f.id == fam), isTrue);
      }
    }
  });

  test('variant pieces survive save/load encoding', () {
    final h = HouseData(GameState.gridSize);
    h.floors[0] = const Piece(PartType.floor, 'concrete_rc');
    h.roofs[0] = const Piece(PartType.roof, 'steel_galv', RoofShape.hip);
    final back = HouseData.fromJson(h.toJson(), GameState.gridSize)!;
    expect(back.floors[0]!.material, 'concrete_rc');
    expect(back.roofs[0]!.shape, RoofShape.hip);
  });

  test('drag fills a rectangle of floors, undo restores it', () {
    final g = GameState()..startNew();
    g.dragStart(0.5, 0.5);
    g.dragUpdate(2.5, 1.5);
    expect(g.preview!.cells.length, 6);
    expect(g.dragEnd(), isNull);
    expect(g.house.floors.whereType<Piece>().length, 6);
    g.undo();
    expect(g.house.count, 0);
  });

  test('diagonal wall drag encloses the room, roof tap covers the room', () {
    final g = GameState()..startNew();
    g.dragStart(0.5, 0.5);
    g.dragUpdate(2.5, 1.5);
    g.dragEnd();
    g.selectPart(PartType.wall);
    g.dragStart(0, 0);
    g.dragUpdate(3, 2);
    expect(g.dragEnd(), isNull);
    final walls =
        [...g.house.lineX, ...g.house.lineY].where((s) => s.isNotEmpty).length;
    expect(walls, 10); // เส้นรอบห้อง 3x2
    g.selectPart(PartType.roof);
    g.selectRoofShape(RoofShape.gable);
    expect(g.handleTap(const GridTap(1.5, 0.5, null)), isNull);
    expect(g.house.roofs.whereType<Piece>().length, 6);
    // จั่วหันสันตามด้านยาว (แกน x)
    expect(g.house.roofs.whereType<Piece>().first.dir % 2, 0);
  });

  test('slightly crooked wall drag snaps to a straight line', () {
    final g = GameState()..startNew();
    g.dragStart(0.5, 0.5);
    g.dragUpdate(4.5, 1.5);
    g.dragEnd();
    g.selectPart(PartType.wall);
    g.dragStart(0, 1);
    g.dragUpdate(4, 2); // เบี้ยวลงไป 1 แถว
    expect(g.dragEnd(), isNull);
    expect(g.house.lineY.where((s) => s.isNotEmpty).length, 4);
    expect(g.house.lineX.where((s) => s.isNotEmpty).length, 0);
  });

  test('drag in demolish mode clears the area and can be undone', () {
    final g = GameState()..startNew();
    g.dragStart(0.5, 0.5);
    g.dragUpdate(3.5, 3.5);
    g.dragEnd();
    g.toggleDemolish();
    g.dragStart(0.5, 0.5);
    g.dragUpdate(1.5, 1.5);
    expect(g.preview!.removing, isTrue);
    g.dragEnd();
    expect(g.house.floors.whereType<Piece>().length, 16 - 4);
    g.undo();
    expect(g.house.floors.whereType<Piece>().length, 16);
  });
}
