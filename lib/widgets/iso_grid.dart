import 'dart:math';

import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../data/house.dart';

/// ค่าสัดส่วนของฉาก Isometric (หน่วยความสูงเป็นเท่าของความกว้างช่อง)
class IsoGeom {
  static const thRatio = 0.62; // ความสูงช่อง / ความกว้างช่อง (ให้ตรงกับพื้นในภาพพื้นหลัง)
  static const wallH = 0.62; // ความสูงผนัง 1 ระดับ
  static const roofRise = 0.40; // ความสูงของยอดหลังคา
  static const slab = 0.10;

  /// พื้นที่เหนือตารางสำหรับผนังสูงสุด 3 ระดับ + หลังคา
  static const headroom = 2.55;

  static double heightFor(double w, int n) => w * (headroom / n + thRatio);
  static double groundCenterY(double w, int n) =>
      w / n * headroom + w * thRatio / 2;
}

double _c01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

Color _shade(Color c, double amt) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness(_c01(hsl.lightness + amt)).toColor();
}

Color _dmgColor(Color base, double dmg) =>
    Color.lerp(base, const Color(0xFF3B3430), _c01(dmg * 0.65))!;

Offset _lerp(Offset a, Offset b, double t) => Offset.lerp(a, b, t)!;

/// รูปหลายเหลี่ยม หรือเส้น 1 อัน
class _Poly {
  final List<Offset> pts;
  final Color color;
  final bool isLine;
  final double w;
  _Poly(this.pts, this.color, {this.isLine = false, this.w = 1});

  Path get path {
    final p = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (var i = 1; i < pts.length; i++) {
      p.lineTo(pts[i].dx, pts[i].dy);
    }
    if (!isLine) p.close();
    return p;
  }
}

/// ชิ้นส่วนที่จะวาด 1 ชิ้น (ประกอบด้วยหลายรูป)
class _Item {
  final double key; // ความลึก ใช้เรียงลำดับการวาด
  final int order; // 0 = พื้น, 1 = ผนัง, 2 = หลังคา
  final PieceRef ref;
  final List<_Poly> polys;
  _Item(this.key, this.order, this.ref, this.polys);
}

/// ฉาก Isometric: แปลงพิกัด สร้างรูปของแต่ละชิ้นส่วน หมุนมุมมอง และตรวจจับการแตะ
class IsoScene {
  final HouseData h;
  final int rot; // 0..3
  final double w;
  final double Function(Piece)? dmgOf;

  final int n;
  final double tw;
  final double th;
  final double cx;
  final double oy;

  IsoScene(this.h, this.rot, this.w, {this.dmgOf})
      : n = h.n,
        tw = w / h.n,
        th = w / h.n * IsoGeom.thRatio,
        cx = w / 2,
        oy = w / h.n * IsoGeom.headroom;

  // ---------- พิกัด ----------

  /// พิกัดมุมมอง (vx, vy, ความสูง z เป็นเท่าของ tw) -> พิกัดหน้าจอ
  Offset scr(double vx, double vy, [double z = 0]) =>
      Offset(cx + (vx - vy) * tw / 2, oy + (vx + vy) * th / 2 - z * tw);

  /// พิกัดตารางจริง -> พิกัดหลังหมุนมุมมอง
  (double, double) toView(double px, double py) {
    switch (rot) {
      case 1:
        return (n - py, px);
      case 2:
        return (n - px, n - py);
      case 3:
        return (py, n - px);
      default:
        return (px, py);
    }
  }

  (double, double) toLogic(double vx, double vy) {
    switch (rot) {
      case 1:
        return (vy, n - vx);
      case 2:
        return (n - vx, n - vy);
      case 3:
        return (n - vy, vx);
      default:
        return (vx, vy);
    }
  }

  /// จุดบนหน้าจอ -> พิกัดตารางจริง ที่ระดับความสูง z
  (double, double) unproject(Offset p, double z) {
    final a = (p.dx - cx) / (tw / 2); // vx - vy
    final b = (p.dy + z * tw - oy) / (th / 2); // vx + vy
    return toLogic((a + b) / 2, (b - a) / 2);
  }

  (double, double) _cellView(int x, int y) {
    final a = toView(x.toDouble(), y.toDouble());
    final b = toView(x + 1.0, y + 1.0);
    return (min(a.$1, b.$1), min(a.$2, b.$2));
  }

  double _d(Piece p) => dmgOf == null ? 0.0 : _c01(dmgOf!(p));
  double _collapse(double d) => _c01((d - 0.5) / 0.5);

  /// ความสูงของผนัง 1 ระดับ (ลดลงเมื่อพัง)
  double _levelH(Piece p) => IsoGeom.wallH * (1 - 0.85 * _collapse(_d(p)));

  double _stackTop(List<Piece> s) {
    var z = 0.0;
    for (final p in s) {
      z += _levelH(p);
    }
    return z;
  }

  /// ความสูงที่หลังคาของช่องนี้วางอยู่ (ตามผนังที่สูงที่สุดรอบช่อง) หรือ -1 ถ้าไม่มีผนัง
  double _roofBase(int x, int y) {
    final stacks = [
      h.lineX[h.edgeIdx(0, x, y)],
      h.lineX[h.edgeIdx(0, x + 1, y)],
      h.lineY[h.edgeIdx(1, x, y)],
      h.lineY[h.edgeIdx(1, x, y + 1)],
    ];
    var best = -1.0;
    for (final s in stacks) {
      if (s.isEmpty) continue;
      best = max(best, _stackTop(s));
    }
    return best;
  }

  // ---------- รูปทรงพื้นฐาน ----------

  List<_Poly> _box(double x0, double y0, double x1, double y1, double z0,
      double z1, Color base,
      {double alpha = 1}) {
    Color c(double a) => _shade(base, a).withValues(alpha: alpha);
    return [
      // ด้านซ้าย (หันเข้าหา +vy)
      _Poly([
        scr(x0, y1, z0),
        scr(x1, y1, z0),
        scr(x1, y1, z1),
        scr(x0, y1, z1),
      ], c(-0.16)),
      // ด้านขวา (หันเข้าหา +vx)
      _Poly([
        scr(x1, y0, z0),
        scr(x1, y1, z0),
        scr(x1, y1, z1),
        scr(x1, y0, z1),
      ], c(-0.32)),
      // ด้านบน
      _Poly([
        scr(x0, y0, z1),
        scr(x1, y0, z1),
        scr(x1, y1, z1),
        scr(x0, y1, z1),
      ], c(0.10)),
    ];
  }

  /// แท่งที่มีหน้าบนลาดเอียง: hA..hD = ความสูงสัมบูรณ์ที่มุม (x0,y0) (x1,y0) (x1,y1) (x0,y1)
  List<_Poly> _prism(double x0, double y0, double x1, double y1, double zb,
      double hA, double hB, double hC, double hD, Color base) {
    return [
      _Poly([
        scr(x0, y1, zb),
        scr(x1, y1, zb),
        scr(x1, y1, hC),
        scr(x0, y1, hD),
      ], _shade(base, -0.16)),
      _Poly([
        scr(x1, y0, zb),
        scr(x1, y1, zb),
        scr(x1, y1, hC),
        scr(x1, y0, hB),
      ], _shade(base, -0.32)),
      _Poly([
        scr(x0, y0, hA),
        scr(x1, y0, hB),
        scr(x1, y1, hC),
        scr(x0, y1, hD),
      ], _shade(base, 0.10)),
    ];
  }

  Offset _facePt(List<Offset> f, double u, double v) =>
      _lerp(_lerp(f[0], f[1], u), _lerp(f[3], f[2], u), v);

  _Poly _faceLine(List<Offset> f, double u0, double v0, double u1, double v1,
          Color color) =>
      _Poly([_facePt(f, u0, v0), _facePt(f, u1, v1)], color, isLine: true);

  _Poly _crack(Offset c, double d) {
    final s = tw;
    return _Poly([
      c,
      c + Offset(s * 0.06, s * 0.10),
      c + Offset(-s * 0.04, s * 0.20),
      c + Offset(s * 0.05, s * 0.30),
    ], Colors.black.withValues(alpha: min(0.85, d)),
        isLine: true, w: 1.6);
  }

  // ---------- พื้น ----------

  _Item _floorItem(Piece p, int x, int y, double vx0, double vy0) {
    final d = _d(p);
    final base = _dmgColor(_shade(p.spec.color, 0.04), d);
    final polys = _box(vx0, vy0, vx0 + 1, vy0 + 1, 0, IsoGeom.slab, base);
    final line = Colors.black.withValues(alpha: 0.20);
    const z = IsoGeom.slab;
    switch (p.material) {
      case 'wood':
        for (final f in const [0.25, 0.5, 0.75]) {
          polys.add(_Poly(
              [scr(vx0, vy0 + f, z), scr(vx0 + 1, vy0 + f, z)], line,
              isLine: true));
        }
      case 'brick':
        for (final f in const [0.33, 0.66]) {
          polys.add(_Poly(
              [scr(vx0, vy0 + f, z), scr(vx0 + 1, vy0 + f, z)], line,
              isLine: true));
          polys.add(_Poly(
              [scr(vx0 + f, vy0, z), scr(vx0 + f, vy0 + 1, z)], line,
              isLine: true));
        }
      case 'steel':
        polys.add(_Poly([scr(vx0, vy0, z), scr(vx0 + 1, vy0 + 1, z)], line,
            isLine: true));
        polys.add(_Poly([scr(vx0 + 1, vy0, z), scr(vx0, vy0 + 1, z)], line,
            isLine: true));
      default:
        break;
    }
    if (d > 0.35) {
      polys.add(_crack(scr(vx0 + 0.5, vy0 + 0.4, z), d));
    }
    return _Item(vx0 + vy0 + 1, 0, PieceRef(0, 0, x, y), polys);
  }

  // ---------- หลังคา ----------

  /// จำนวนช่องที่ต่อเนื่องกัน (ทรงเดียวกัน) ไปทางทิศ (dx,dy) ในพิกัดตารางจริง
  int _run(int x, int y, int dx, int dy, Piece p) {
    var k = 0;
    var cx = x + dx;
    var cy = y + dy;
    while (h.inCell(cx, cy)) {
      final o = h.roofs[h.cellIdx(cx, cy)];
      if (o == null || !p.joins(o)) break;
      k++;
      cx += dx;
      cy += dy;
    }
    return k;
  }

  /// ช่องข้างเคียงในทิศมุมมอง (dvx,dvy) เป็นหลังคาที่ต่อเนื่องกับชิ้นนี้หรือไม่
  bool _joinView(int dvx, int dvy, double vx0, double vy0, Piece p) {
    final l = toLogic(vx0 + 0.5 + dvx, vy0 + 0.5 + dvy);
    final x = l.$1.floor();
    final y = l.$2.floor();
    if (!h.inCell(x, y)) return false;
    final o = h.roofs[h.cellIdx(x, y)];
    return o != null && p.joins(o);
  }

  _Item _roofItem(Piece p, int x, int y, double vx0, double vy0) {
    final d = _d(p);
    final c = _collapse(d);
    final rb = _roofBase(x, y);
    final zt = (rb < 0 ? IsoGeom.wallH : rb) * (1 - 0.85 * c);
    final base = _dmgColor(_shade(p.spec.color, -0.08), d);
    final rise = IsoGeom.roofRise * (1 - 0.5 * c);

    // ชายคายื่นออก เว้นด้านที่ต่อกับหลังคาชิ้นข้างเคียง เพื่อให้ต่อกันเป็นผืนเดียว
    const ov = 0.08;
    bool j(int dx, int dy) => _joinView(dx, dy, vx0, vy0, p);
    final x0 = vx0 - (j(-1, 0) ? 0.0 : ov);
    final x1 = vx0 + 1 + (j(1, 0) ? 0.0 : ov);
    final y0 = vy0 - (j(0, -1) ? 0.0 : ov);
    final y1 = vy0 + 1 + (j(0, 1) ? 0.0 : ov);
    final xm = vx0 + 0.5;
    final ym = vy0 + 0.5;

    final polys = <_Poly>[];
    final line = Colors.black.withValues(alpha: 0.22);

    // ลายกระเบื้องบนผืนลาด q = [ฐาน0, ฐาน1, ยอด1, ยอด0]
    void tiles(List<Offset> q) {
      for (final t in const [0.34, 0.68]) {
        polys.add(_Poly([_lerp(q[0], q[3], t), _lerp(q[1], q[2], t)], line,
            isLine: true));
      }
    }

    switch (p.shape) {
      case RoofShape.flat:
        {
          final top = zt + 0.08;
          polys.addAll(_prism(x0, y0, x1, y1, zt, top, top, top, top, base));
        }
      case RoofShape.gable:
        {
          final top = zt + rise;
          // แนวสันตามแกนตารางจริง แล้วแปลงเป็นแกนมุมมอง
          final ridgeAlongVx = (p.dir % 2 == 0) == (rot % 2 == 0);
          if (ridgeAlongVx) {
            final back = [
              scr(x0, y0, zt),
              scr(x1, y0, zt),
              scr(x1, ym, top),
              scr(x0, ym, top)
            ];
            final front = [
              scr(x0, y1, zt),
              scr(x1, y1, zt),
              scr(x1, ym, top),
              scr(x0, ym, top)
            ];
            polys.add(_Poly(back, _shade(base, 0.08)));
            polys.add(_Poly(front, _shade(base, -0.12)));
            tiles(back);
            tiles(front);
            if (!j(1, 0)) {
              polys.add(_Poly(
                  [scr(x1, y0, zt), scr(x1, y1, zt), scr(x1, ym, top)],
                  _shade(base, -0.30)));
            }
          } else {
            final back = [
              scr(x0, y0, zt),
              scr(x0, y1, zt),
              scr(xm, y1, top),
              scr(xm, y0, top)
            ];
            final front = [
              scr(x1, y0, zt),
              scr(x1, y1, zt),
              scr(xm, y1, top),
              scr(xm, y0, top)
            ];
            polys.add(_Poly(back, _shade(base, 0.08)));
            polys.add(_Poly(front, _shade(base, -0.28)));
            tiles(back);
            tiles(front);
            if (!j(0, 1)) {
              polys.add(_Poly(
                  [scr(x0, y1, zt), scr(x1, y1, zt), scr(xm, y1, top)],
                  _shade(base, -0.14)));
            }
          }
        }
      case RoofShape.shed:
        {
          // ลาดลงไปทิศ dir: 0 = +x, 1 = +y, 2 = -x, 3 = -y (พิกัดตารางจริง)
          final dx = p.dir == 0 ? 1 : (p.dir == 2 ? -1 : 0);
          final dy = p.dir == 1 ? 1 : (p.dir == 3 ? -1 : 0);
          final a = _run(x, y, -dx, -dy, p); // ช่องต่อเนื่องด้านสูง
          final b = _run(x, y, dx, dy, p); // ช่องต่อเนื่องด้านต่ำ
          final len = (a + 1 + b).toDouble();
          final s0 = dx != 0 ? (dx > 0 ? x : -(x + 1)) : (dy > 0 ? y : -(y + 1));
          final sStart = (s0 - a).toDouble();
          double hAt(double vx, double vy) {
            final l = toLogic(vx, vy);
            final s = dx != 0 ? l.$1 * dx : l.$2 * dy;
            final f = _c01((s - sStart) / len);
            return zt + 0.08 + 0.45 * (1 - 0.5 * c) * (1 - f);
          }

          polys.addAll(_prism(x0, y0, x1, y1, zt, hAt(x0, y0), hAt(x1, y0),
              hAt(x1, y1), hAt(x0, y1), base));
        }
      case RoofShape.hip:
        {
          final apex = scr(xm, ym, zt + rise);
          final b00 = scr(x0, y0, zt);
          final b10 = scr(x1, y0, zt);
          final b11 = scr(x1, y1, zt);
          final b01 = scr(x0, y1, zt);
          polys.add(_Poly([b00, b10, apex], _shade(base, 0.10)));
          polys.add(_Poly([b00, b01, apex], _shade(base, 0.02)));
          final fl = _Poly([b01, b11, apex], _shade(base, -0.08));
          final fr = _Poly([b10, b11, apex], _shade(base, -0.26));
          polys.add(fl);
          polys.add(fr);
          for (final t in const [0.34, 0.68]) {
            polys.add(_Poly([_lerp(b01, apex, t), _lerp(b11, apex, t)], line,
                isLine: true));
            polys.add(_Poly([_lerp(b10, apex, t), _lerp(b11, apex, t)], line,
                isLine: true));
          }
        }
    }
    if (d > 0.35) polys.add(_crack(scr(xm, ym, zt + 0.2), d));
    return _Item(vx0 + vy0 + 1, 2, PieceRef(1, 0, x, y), polys);
  }

  // ---------- ผนัง ประตู หน้าต่าง (ซ้อนกันได้หลายระดับ) ----------

  List<_Item> _edgeItems(int axis, int i, int j, List<Piece> stack) {
    final pa = toView(i.toDouble(), j.toDouble());
    final pb = axis == 0
        ? toView(i.toDouble(), j + 1.0)
        : toView(i + 1.0, j.toDouble());
    const t = 0.14;
    final bool alongX = (pa.$2 - pb.$2).abs() < 1e-6; // วิ่งตามแกน vx
    final double x0, x1, y0, y1;
    if (alongX) {
      x0 = min(pa.$1, pb.$1) - t / 2;
      x1 = max(pa.$1, pb.$1) + t / 2;
      y0 = pa.$2 - t / 2;
      y1 = pa.$2 + t / 2;
    } else {
      y0 = min(pa.$2, pb.$2) - t / 2;
      y1 = max(pa.$2, pb.$2) + t / 2;
      x0 = pa.$1 - t / 2;
      x1 = pa.$1 + t / 2;
    }
    final key = (x0 + x1) / 2 + (y0 + y1) / 2;
    final longFace = alongX ? 0 : 1; // ด้านยาวที่เห็นชัด

    final out = <_Item>[];
    var z = 0.0;
    for (var k = 0; k < stack.length; k++) {
      final p = stack[k];
      final d = _d(p);
      final z0 = z;
      final hgt = _levelH(p);
      final z1 = z0 + hgt;
      z = z1;
      final base = _dmgColor(p.spec.color, d);
      final polys = <_Poly>[];

      if (p.part == PartType.window) {
        final frame = p.material == 'glass'
            ? _dmgColor(const Color(0xFF55606B), d)
            : base;
        const pane = Color(0xFFA5E6F5);
        polys.addAll(_box(x0, y0, x1, y1, z0, z0 + hgt * 0.28, frame));
        polys.addAll(_box(x0, y0, x1, y1, z0 + hgt * 0.28, z0 + hgt * 0.82,
            _dmgColor(pane, d * 0.5),
            alpha: 0.55));
        polys.addAll(_box(x0, y0, x1, y1, z0 + hgt * 0.82, z1, frame));
      } else {
        final box = _box(x0, y0, x1, y1, z0, z1, base);
        polys.addAll(box);
        final f = box[longFace].pts;

        if (p.part == PartType.door) {
          polys.add(_Poly([
            _facePt(f, 0.18, 0),
            _facePt(f, 0.82, 0),
            _facePt(f, 0.82, 0.86),
            _facePt(f, 0.18, 0.86),
          ], _shade(base, -0.24)));
          final knob = _facePt(f, 0.70, 0.42);
          polys.add(_Poly([knob, knob + const Offset(0, 1)],
              const Color(0xFFFFD54F),
              isLine: true, w: 3.5));
        } else {
          final line = Colors.black.withValues(alpha: 0.24);
          switch (p.material) {
            case 'wood':
              for (final v in const [0.25, 0.5, 0.75]) {
                polys.add(_faceLine(f, 0, v, 1, v, line));
              }
            case 'brick':
              for (final v in const [0.2, 0.4, 0.6, 0.8]) {
                polys.add(_faceLine(f, 0, v, 1, v, line));
              }
            case 'concrete':
              polys.add(
                  _faceLine(f, 0, 0.5, 1, 0.5, line.withValues(alpha: 0.12)));
            case 'steel':
              polys.add(_faceLine(f, 0, 0, 1, 1, line));
              polys.add(_faceLine(f, 1, 0, 0, 1, line));
            default:
              break;
          }
        }
      }
      if (d > 0.35) {
        polys.add(_crack(
            scr((x0 + x1) / 2 + 0.05, (y0 + y1) / 2 + 0.05, z0 + hgt * 0.85),
            d));
      }
      // ระดับที่สูงกว่าวาดทีหลัง (ทับระดับล่าง)
      out.add(_Item(key + k * 0.001, 1, PieceRef(2, axis, i, j, k), polys));
    }
    return out;
  }

  // ---------- รวมทั้งหมด ----------

  List<_Item> sortedItems() {
    final items = <_Item>[];
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final v = _cellView(x, y);
        final f = h.floors[h.cellIdx(x, y)];
        if (f != null) items.add(_floorItem(f, x, y, v.$1, v.$2));
        final r = h.roofs[h.cellIdx(x, y)];
        if (r != null) items.add(_roofItem(r, x, y, v.$1, v.$2));
      }
    }
    for (var axis = 0; axis < 2; axis++) {
      final list = h.edges(axis);
      for (var a = 0; a <= n; a++) {
        for (var b = 0; b < n; b++) {
          final i = axis == 0 ? a : b;
          final j = axis == 0 ? b : a;
          final stack = list[h.edgeIdx(axis, i, j)];
          if (stack.isNotEmpty) items.addAll(_edgeItems(axis, i, j, stack));
        }
      }
    }
    items.sort((a, b) {
      if (a.order == 0 && b.order != 0) return -1;
      if (b.order == 0 && a.order != 0) return 1;
      final c = a.key.compareTo(b.key);
      if (c != 0) return c;
      return a.order.compareTo(b.order);
    });
    return items;
  }

  /// หาชิ้นส่วนบนสุดที่อยู่ใต้จุดที่แตะ
  PieceRef? hitTest(Offset p) {
    final items = sortedItems();
    for (var k = items.length - 1; k >= 0; k--) {
      for (final poly in items[k].polys) {
        if (!poly.isLine && poly.path.contains(p)) return items[k].ref;
      }
    }
    return null;
  }

  // ---------- วาด ----------

  void paintGround(Canvas canvas) {
    final nn = n.toDouble();
    final top = scr(0, 0), right = scr(nn, 0);
    final bottom = scr(nn, nn), left = scr(0, nn);
    final diamond = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(left.dx, left.dy)
      ..close();

    canvas.drawPath(
        diamond, Paint()..color = Colors.black.withValues(alpha: 0.10));

    final inner = Paint()
      ..color = const Color(0xFFFFE0A3).withValues(alpha: 0.45)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (var k = 1; k < n; k++) {
      final kk = k.toDouble();
      canvas.drawLine(scr(kk, 0), scr(kk, nn), inner);
      canvas.drawLine(scr(0, kk), scr(nn, kk), inner);
    }

    canvas.drawPath(
        diamond,
        Paint()
          ..color = const Color(0xFFFFA726).withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.drawPath(
        diamond,
        Paint()
          ..color = const Color(0xFFFFC966)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeJoin = StrokeJoin.round);
  }

  void paintPieces(Canvas canvas) {
    final fill = Paint()..style = PaintingStyle.fill;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.black.withValues(alpha: 0.38);
    for (final it in sortedItems()) {
      for (final poly in it.polys) {
        if (poly.isLine) {
          canvas.drawPath(
              poly.path,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = poly.w
                ..color = poly.color);
        } else {
          final path = poly.path;
          canvas.drawPath(path, fill..color = poly.color);
          canvas.drawPath(path, outline);
        }
      }
    }
  }
}

class _IsoPainter extends CustomPainter {
  final IsoScene scene;
  _IsoPainter(this.scene);

  @override
  void paint(Canvas canvas, Size size) {
    scene.paintGround(canvas);
    scene.paintPieces(canvas);
  }

  @override
  bool shouldRepaint(covariant _IsoPainter old) => true;
}

/// ตารางและบ้าน Isometric
/// - [rotation] 0..3 หมุนมุมมองทีละ 90 องศา
/// - [damageOf] ความเสียหาย 0..1 ของแต่ละชิ้นส่วน (ใช้ตอนจำลองภัยพิบัติ)
/// - [onTap] ส่งข้อมูลการแตะกลับไป (null = แตะไม่ได้)
class IsoGrid extends StatelessWidget {
  final HouseData house;
  final int rotation;
  final double Function(Piece)? damageOf;
  final void Function(GridTap tap)? onTap;

  const IsoGrid({
    super.key,
    required this.house,
    this.rotation = 0,
    this.damageOf,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final k = IsoGeom.heightFor(1, house.n);
      var w = c.maxWidth.isFinite ? c.maxWidth : 360.0;
      if (c.maxHeight.isFinite && w * k > c.maxHeight) w = c.maxHeight / k;
      final hgt = w * k;
      IsoScene scene() => IsoScene(house, rotation, w, dmgOf: damageOf);
      return Center(
        child: SizedBox(
          width: w,
          height: hgt,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: onTap == null
                ? null
                : (d) {
                    final s = scene();
                    final g = s.unproject(d.localPosition, 0);
                    onTap!(GridTap(g.$1, g.$2, s.hitTest(d.localPosition)));
                  },
            child: CustomPaint(
              painter: _IsoPainter(scene()),
              size: Size(w, hgt),
            ),
          ),
        ),
      );
    });
  }
}
