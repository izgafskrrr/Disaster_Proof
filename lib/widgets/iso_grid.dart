import 'dart:math';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';

import '../data/game_data.dart';
import '../data/house.dart';

/// ค่าสัดส่วนของฉาก Isometric (หน่วยความสูงเป็นเท่าของความกว้างช่อง)
class IsoGeom {
  static const thRatio =
      0.62; // ความสูงช่อง / ความกว้างช่อง (ให้ตรงกับพื้นในภาพพื้นหลัง)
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

  /// false = ไม่วาดเส้นขอบดำ (ใช้กับสามเหลี่ยมย่อยของหลังคาผืนใหญ่)
  final bool stroke;
  _Poly(this.pts, this.color,
      {this.isLine = false, this.w = 1, this.stroke = true});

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

  /// ความสูงฐานของหลังคาแต่ละช่อง: หลังคาที่ต่อกันเป็นผืนเดียวใช้ความสูงเดียวกัน
  /// (ตามผนังที่สูงที่สุดใต้ผืนนั้น) เพื่อให้ผืนหลังคาเรียบไม่เป็นขั้นบันได
  late final Map<int, double> _roofZ = _calcRoofZ();

  Map<int, double> _calcRoofZ() {
    final out = <int, double>{};
    final seen = <int>{};
    for (var i = 0; i < n * n; i++) {
      if (h.roofs[i] == null || seen.contains(i)) continue;
      final comp = <int>[];
      final q = [i];
      seen.add(i);
      while (q.isNotEmpty) {
        final c = q.removeLast();
        comp.add(c);
        final p = h.roofs[c]!;
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          final nx = c % n + dx;
          final ny = c ~/ n + dy;
          if (!h.inCell(nx, ny)) continue;
          final ni = h.cellIdx(nx, ny);
          final o = h.roofs[ni];
          if (o == null || seen.contains(ni) || !p.joins(o)) continue;
          seen.add(ni);
          q.add(ni);
        }
      }
      var best = -1.0;
      for (final c in comp) {
        best = max(best, _roofBase(c % n, c ~/ n));
      }
      if (best < 0) best = IsoGeom.wallH;
      for (final c in comp) {
        out[c] = best;
      }
    }
    return out;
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
    ], Colors.black.withValues(alpha: min(0.85, d)), isLine: true, w: 1.6);
  }

  // ---------- พื้น ----------

  _Item _floorItem(Piece p, int x, int y, double vx0, double vy0) {
    final d = _d(p);
    final base = _dmgColor(_shade(p.spec.color, 0.04), d);
    final polys = _box(vx0, vy0, vx0 + 1, vy0 + 1, 0, IsoGeom.slab, base);
    final line = Colors.black.withValues(alpha: 0.20);
    const z = IsoGeom.slab;
    switch (p.spec.family) {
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
    final zt = (_roofZ[h.cellIdx(x, y)] ?? IsoGeom.wallH) * (1 - 0.85 * c);
    final base = _dmgColor(_shade(p.spec.color, -0.08), d);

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

    _slopedRoof(polys, p, x, y, vx0, vy0, x0, y0, x1, y1, zt, c, base, line, j);
    if (d > 0.35) polys.add(_crack(scr(xm, ym, zt + 0.2), d));
    return _Item(vx0 + vy0 + 1, 2, PieceRef(1, 0, x, y), polys);
  }

  /// หลังคาทุกทรงวาดเป็นผืนเดียว: ความสูงแต่ละจุดคิดจากตำแหน่งในผืนหลังคาทั้งผืน
  /// แบน = ระนาบเดียว, เพิง = ลาดด้านเดียว, จั่ว = ลาดสองด้าน (สันอยู่กลางผืน), ปั้นหยา = ลาดสี่ด้าน
  /// วาดแต่ละช่องเป็นสามเหลี่ยม 8 ชิ้นรอบจุดกลางช่อง ให้สันและตะเข้ตรงตำแหน่ง
  void _slopedRoof(
      List<_Poly> polys,
      Piece p,
      int x,
      int y,
      double vx0,
      double vy0,
      double x0,
      double y0,
      double x1,
      double y1,
      double zt,
      double c,
      Color base,
      Color line,
      bool Function(int, int) j) {
    final rx0 = (x - _run(x, y, -1, 0, p)).toDouble();
    final rx1 = (x + 1 + _run(x, y, 1, 0, p)).toDouble();
    final ry0 = (y - _run(x, y, 0, -1, p)).toDouble();
    final ry1 = (y + 1 + _run(x, y, 0, 1, p)).toDouble();
    final k = 0.8 * (1 - 0.5 * c); // ความชันต่อ 1 ช่อง
    final cap = 1.1 * (1 - 0.5 * c); // ยอดสูงสุด (ผืนกว้างมากจะเป็นทรงตัด)
    final shape = p.shape;
    final hip = shape == RoofShape.hip;
    // ความสูงเปลี่ยนตามแกน y หรือไม่
    // จั่ว dir 0 = สันขนานแกน x -> ลาดตามแกน y / เพิง dir 1,3 = ลาดลงตามแกน y
    final acrossY = shape == RoofShape.shed ? p.dir % 2 == 1 : p.dir % 2 == 0;

    double hAt(double vx, double vy) {
      final l = toLogic(vx, vy);
      switch (shape) {
        case RoofShape.flat:
          return zt + 0.08;
        case RoofShape.shed:
          // เพิงผืนเดียว: สูงด้านหนึ่งแล้วลาดลงไปทิศ dir (0 = +x, 1 = +y, 2 = -x, 3 = -y)
          final s0 = acrossY ? ry0 : rx0;
          final s1 = acrossY ? ry1 : rx1;
          final f = ((acrossY ? l.$2 : l.$1) - s0) / (s1 - s0);
          final drop = min(cap, 0.35 * (s1 - s0) * (1 - 0.5 * c));
          return zt + 0.08 + drop * (p.dir < 2 ? 1 - f : f);
        case RoofShape.gable:
        case RoofShape.hip:
          final dxe = min(l.$1 - rx0, rx1 - l.$1);
          final dye = min(l.$2 - ry0, ry1 - l.$2);
          final dist = hip ? min(dxe, dye) : (acrossY ? dye : dxe);
          return zt + min(cap, k * dist);
      }
    }

    final xm = vx0 + 0.5;
    final ym = vy0 + 0.5;
    final cz = hAt(xm, ym);
    final ring = [
      (x0, y0),
      (xm, y0),
      (x1, y0),
      (x1, ym),
      (x1, y1),
      (xm, y1),
      (x0, y1),
      (x0, ym),
    ];
    for (var i = 0; i < 8; i++) {
      final a = ring[i];
      final b = ring[(i + 1) % 8];
      final ha = hAt(a.$1, a.$2);
      final hb = hAt(b.$1, b.$2);
      final ux = a.$1 - xm, uy = a.$2 - ym, uz = ha - cz;
      final wx = b.$1 - xm, wy = b.$2 - ym, wz = hb - cz;
      var nx = uy * wz - uz * wy;
      var ny = uz * wx - ux * wz;
      var nz = ux * wy - uy * wx;
      if (nz < 0) {
        nx = -nx;
        ny = -ny;
        nz = -nz;
      }
      final len = sqrt(nx * nx + ny * ny + nz * nz);
      if (len < 1e-9) continue;
      nx /= len;
      ny /= len;
      // แสงมาจากด้านหลังซ้าย: ผืนที่หันไป +vx มืดสุด, +vy มืดรองลงมา
      final amt = 0.10 -
          0.60 * max(0.0, nx) -
          0.30 * max(0.0, ny) +
          0.06 * max(0.0, -nx) +
          0.03 * max(0.0, -ny);
      polys.add(_Poly([
        scr(xm, ym, cz),
        scr(a.$1, a.$2, ha),
        scr(b.$1, b.$2, hb)
      ], _shade(base, amt), stroke: false));
    }

    // ลายกระเบื้อง: เส้นระดับขนานกับชายคา
    if (shape == RoofShape.gable || shape == RoofShape.shed) {
      for (final t in const [0.25, 0.5, 0.75]) {
        final (ax, ay) =
            acrossY ? (x.toDouble(), y + t) : (x + t, y.toDouble());
        final (bx, by) = acrossY ? (x + 1.0, y + t) : (x + t, y + 1.0);
        final va = toView(ax, ay);
        final vb = toView(bx, by);
        polys.add(_Poly([
          scr(va.$1, va.$2, hAt(va.$1, va.$2)),
          scr(vb.$1, vb.$2, hAt(vb.$1, vb.$2)),
        ], line, isLine: true));
      }
    }

    // หน้าจั่ว/ขอบด้านหน้าที่ไม่ได้ต่อกับช่องอื่น (+vx และ +vy หันเข้าหาผู้เล่น)
    void side(List<(double, double)> pts, double amt) {
      final hs = [for (final q in pts) hAt(q.$1, q.$2)];
      final lo = min(zt, hs.reduce(min)); // เริ่มจากระดับชายคาเสมอ
      final hi = hs.reduce(max);
      if (hi - lo > 0.02) {
        polys.add(_Poly([
          scr(pts.first.$1, pts.first.$2, lo),
          scr(pts.last.$1, pts.last.$2, lo),
          for (var i = pts.length - 1; i >= 0; i--)
            scr(pts[i].$1, pts[i].$2, hs[i]),
        ], _shade(base, amt)));
      }
    }

    if (!j(1, 0)) side([(x1, y0), (x1, ym), (x1, y1)], -0.22);
    if (!j(0, 1)) side([(x0, y1), (xm, y1), (x1, y1)], -0.10);

    // เส้นชายคารอบขอบผืน
    final edge = Colors.black.withValues(alpha: 0.38);
    void eave(List<(double, double)> pts) {
      polys.add(_Poly(
          [for (final q in pts) scr(q.$1, q.$2, hAt(q.$1, q.$2))], edge,
          isLine: true, w: 0.9));
    }

    if (!j(0, -1)) eave([(x0, y0), (xm, y0), (x1, y0)]);
    if (!j(1, 0)) eave([(x1, y0), (x1, ym), (x1, y1)]);
    if (!j(0, 1)) eave([(x0, y1), (xm, y1), (x1, y1)]);
    if (!j(-1, 0)) eave([(x0, y0), (x0, ym), (x0, y1)]);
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
        final frame = p.spec.family == 'glass'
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
          polys.add(_Poly(
              [knob, knob + const Offset(0, 1)], const Color(0xFFFFD54F),
              isLine: true, w: 3.5));
        } else {
          final line = Colors.black.withValues(alpha: 0.24);
          switch (p.spec.family) {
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

  List<_Item> _sortedItems() {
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
    final items = _sortedItems();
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

  /// วาดตัวอย่างชิ้นส่วนที่จะวางขณะลาก (เขียว = วางได้, แดง = วางไม่ได้)
  void paintPreview(Canvas canvas, BuildPreview pv) {
    final col = pv.removing
        ? const Color(0xFFFF7043)
        : (pv.ok ? const Color(0xFF66BB6A) : const Color(0xFFEF5350));
    final fill = Paint()..color = col.withValues(alpha: 0.40);
    final stroke = Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final z = pv.raised ? IsoGeom.wallH + 0.05 : IsoGeom.slab + 0.01;
    for (final (cx, cy) in pv.cells) {
      final v = _cellView(cx, cy);
      final path = Path()
        ..addPolygon([
          scr(v.$1, v.$2, z),
          scr(v.$1 + 1, v.$2, z),
          scr(v.$1 + 1, v.$2 + 1, z),
          scr(v.$1, v.$2 + 1, z),
        ], true);
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    }
    for (final e in pv.edges) {
      final pa = toView(e.i.toDouble(), e.j.toDouble());
      final pb = e.axis == 0
          ? toView(e.i.toDouble(), e.j + 1.0)
          : toView(e.i + 1.0, e.j.toDouble());
      final z0 = pv.edgeBase(e) * IsoGeom.wallH;
      final z1 = z0 + IsoGeom.wallH;
      final path = Path()
        ..addPolygon([
          scr(pa.$1, pa.$2, z0),
          scr(pb.$1, pb.$2, z0),
          scr(pb.$1, pb.$2, z1),
          scr(pa.$1, pa.$2, z1),
        ], true);
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    }
  }

  void paintPieces(Canvas canvas) {
    final fill = Paint()..style = PaintingStyle.fill;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.black.withValues(alpha: 0.38);
    final seam = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..strokeJoin = StrokeJoin.round;
    for (final it in _sortedItems()) {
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
          if (poly.stroke) {
            canvas.drawPath(path, outline);
          } else {
            // ปิดรอยต่อระหว่างสามเหลี่ยมสีเดียวกัน
            canvas.drawPath(path, seam..color = poly.color);
          }
        }
      }
    }
  }
}

class _IsoPainter extends CustomPainter {
  final IsoScene scene;
  final BuildPreview? preview;
  _IsoPainter(this.scene, this.preview);

  @override
  void paint(Canvas canvas, Size size) {
    scene.paintGround(canvas);
    scene.paintPieces(canvas);
    if (preview != null) scene.paintPreview(canvas, preview!);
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

  /// ลากบนตาราง (ส่งพิกัดบนพื้นระดับ 0) ใช้ปูพื้น ก่อผนัง มุงหลังคาทีละหลายช่อง
  final void Function(double gx, double gy)? onDragStart;
  final void Function(double gx, double gy)? onDragUpdate;
  final VoidCallback? onDragEnd;
  final BuildPreview? preview;

  const IsoGrid({
    super.key,
    required this.house,
    this.rotation = 0,
    this.damageOf,
    this.onTap,
    this.onDragStart,
    this.onDragUpdate,
    this.onDragEnd,
    this.preview,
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
            dragStartBehavior: DragStartBehavior.down,
            onPanStart: onDragStart == null
                ? null
                : (d) {
                    final g = scene().unproject(d.localPosition, 0);
                    onDragStart!(g.$1, g.$2);
                  },
            onPanUpdate: onDragUpdate == null
                ? null
                : (d) {
                    final g = scene().unproject(d.localPosition, 0);
                    onDragUpdate!(g.$1, g.$2);
                  },
            onPanEnd: onDragEnd == null ? null : (_) => onDragEnd!(),
            onPanCancel: onDragEnd,
            onTapUp: onTap == null
                ? null
                : (d) {
                    final s = scene();
                    final g = s.unproject(d.localPosition, 0);
                    onTap!(GridTap(g.$1, g.$2, s.hitTest(d.localPosition)));
                  },
            child: CustomPaint(
              painter: _IsoPainter(scene(), preview),
              size: Size(w, hgt),
            ),
          ),
        ),
      );
    });
  }
}
