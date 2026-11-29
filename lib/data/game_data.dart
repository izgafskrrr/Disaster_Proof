import 'package:flutter/material.dart';

enum DisasterType { storm, flood, earthquake, wildfire }

class DisasterInfo {
  final DisasterType type;
  final String name;
  final String nameEn;
  final String desc;
  final IconData icon;
  final Color color;
  const DisasterInfo(
      this.type, this.name, this.nameEn, this.desc, this.icon, this.color);
}

const disasters = <DisasterInfo>[
  DisasterInfo(DisasterType.storm, 'พายุ', 'Storm',
      'ลมแรงและเศษวัสดุปลิวว่อน', Icons.cyclone, Color(0xFF90A4AE)),
  DisasterInfo(DisasterType.flood, 'น้ำท่วม', 'Flood',
      'น้ำสูงขึ้นเรื่อย ๆ ท่วมฐานบ้าน', Icons.water, Color(0xFF4FC3F7)),
  DisasterInfo(DisasterType.earthquake, 'แผ่นดินไหว', 'Earthquake',
      'พื้นสั่นสะเทือนรุนแรง', Icons.vibration, Color(0xFFBCAAA4)),
  DisasterInfo(DisasterType.wildfire, 'ไฟไหม้', 'Wildfire',
      'เปลวไฟลามเข้าหาตัวบ้าน', Icons.local_fire_department, Color(0xFFFF8A65)),
];

DisasterInfo disasterInfo(DisasterType t) =>
    disasters.firstWhere((d) => d.type == t);

class MaterialSpec {
  final String id;
  final String name;
  final String description;

  /// ราคาพื้นฐานต่อชิ้น (ราคาจริงคูณด้วย costMul ของชิ้นส่วน)
  final int cost;

  /// ค่าต้านทานภัยพิบัติ 0-100
  final Map<DisasterType, int> resist;
  final Color color;
  final IconData icon;
  const MaterialSpec({
    required this.id,
    required this.name,
    required this.description,
    required this.cost,
    required this.resist,
    required this.color,
    required this.icon,
  });
}

// ค่าตัวเลขทั้งหมดอยู่ที่นี่ที่เดียว ปรับสมดุลเกมได้ง่าย (สัปดาห์ที่ 4 ของ GDD)
const materials = <MaterialSpec>[
  MaterialSpec(
    id: 'wood',
    name: 'ไม้',
    description: 'ราคาถูก เบา ยืดหยุ่นดีเมื่อแผ่นดินไหว แต่ติดไฟง่ายและเสียหายเมื่อโดนน้ำ',
    cost: 5,
    resist: {
      DisasterType.storm: 40,
      DisasterType.flood: 20,
      DisasterType.earthquake: 70,
      DisasterType.wildfire: 10,
    },
    color: Color(0xFFB07A45),
    icon: Icons.forest,
  ),
  MaterialSpec(
    id: 'brick',
    name: 'อิฐ',
    description: 'ทนไฟและลมได้ดีพอสมควร แต่แตกร้าวง่ายเมื่อเกิดแผ่นดินไหว',
    cost: 10,
    resist: {
      DisasterType.storm: 60,
      DisasterType.flood: 55,
      DisasterType.earthquake: 30,
      DisasterType.wildfire: 80,
    },
    color: Color(0xFFC0583B),
    icon: Icons.view_module,
  ),
  MaterialSpec(
    id: 'concrete',
    name: 'คอนกรีต',
    description: 'แข็งแรงและทนน้ำ ทนไฟสูง เหมาะกับพื้นที่เสี่ยงน้ำท่วมและพายุ',
    cost: 15,
    resist: {
      DisasterType.storm: 85,
      DisasterType.flood: 90,
      DisasterType.earthquake: 50,
      DisasterType.wildfire: 95,
    },
    color: Color(0xFF9AA3AB),
    icon: Icons.domain,
  ),
  MaterialSpec(
    id: 'steel',
    name: 'เหล็ก',
    description:
        'รับแรงสั่นสะเทือนและลมได้ดีเยี่ยม แต่เป็นสนิมเมื่อโดนน้ำและอ่อนตัวเมื่อโดนความร้อนสูง',
    cost: 20,
    resist: {
      DisasterType.storm: 90,
      DisasterType.flood: 40,
      DisasterType.earthquake: 90,
      DisasterType.wildfire: 60,
    },
    color: Color(0xFF5C7C99),
    icon: Icons.construction,
  ),
  MaterialSpec(
    id: 'glass',
    name: 'กระจก',
    description: 'รับแสงสวย แต่เปราะบางมากเมื่อเจอลมแรงและแรงสั่นสะเทือน',
    cost: 12,
    resist: {
      DisasterType.storm: 15,
      DisasterType.flood: 50,
      DisasterType.earthquake: 10,
      DisasterType.wildfire: 40,
    },
    color: Color(0xFF7FD6E8),
    icon: Icons.window,
  ),
];

MaterialSpec materialById(String id) =>
    materials.firstWhere((m) => m.id == id);

// ---------------------------------------------------------------------------
// ชิ้นส่วนบ้าน (Parts)
// ---------------------------------------------------------------------------

enum PartType { floor, wall, window, door, roof }

class PartSpec {
  final PartType type;
  final String name;
  final String hint;
  final IconData icon;

  /// ตัวคูณราคา (ราคาชิ้น = ราคาวัสดุ x costMul)
  final double costMul;

  /// true = วางบนเส้นขอบช่อง, false = วางบนช่อง
  final bool onEdge;
  final List<String> materials;

  /// น้ำหนักของชิ้นส่วนนี้ต่อภัยพิบัติแต่ละแบบ (ใช้ถ่วงคะแนนความแข็งแรง)
  final Map<DisasterType, double> weight;

  const PartSpec({
    required this.type,
    required this.name,
    required this.hint,
    required this.icon,
    required this.costMul,
    required this.onEdge,
    required this.materials,
    required this.weight,
  });
}

const parts = <PartSpec>[
  PartSpec(
    type: PartType.floor,
    name: 'พื้น',
    hint: 'แตะช่องบนตารางเพื่อวางพื้น',
    icon: Icons.layers,
    costMul: 1.0,
    onEdge: false,
    materials: ['wood', 'brick', 'concrete', 'steel'],
    weight: {
      DisasterType.storm: 1.0,
      DisasterType.flood: 3.0,
      DisasterType.earthquake: 3.0,
      DisasterType.wildfire: 1.0,
    },
  ),
  PartSpec(
    type: PartType.wall,
    name: 'ผนัง',
    hint: 'แตะเส้นขอบช่อง หรือแตะผนังเดิมเพื่อต่อให้สูงขึ้น (สูงสุด 3 ระดับ)',
    icon: Icons.border_vertical,
    costMul: 1.0,
    onEdge: true,
    materials: ['wood', 'brick', 'concrete', 'steel'],
    weight: {
      DisasterType.storm: 3.0,
      DisasterType.flood: 2.5,
      DisasterType.earthquake: 3.0,
      DisasterType.wildfire: 2.5,
    },
  ),
  PartSpec(
    type: PartType.window,
    name: 'หน้าต่าง',
    hint: 'แตะเส้นขอบช่อง หรือแตะผนังเดิมเพื่อวางหน้าต่างต่อขึ้นไป',
    icon: Icons.window,
    costMul: 0.8,
    onEdge: true,
    materials: ['wood', 'steel', 'glass'],
    weight: {
      DisasterType.storm: 1.0,
      DisasterType.flood: 1.0,
      DisasterType.earthquake: 1.0,
      DisasterType.wildfire: 1.0,
    },
  ),
  PartSpec(
    type: PartType.door,
    name: 'ประตู',
    hint: 'แตะเส้นขอบช่อง วางได้เฉพาะระดับล่างสุดของผนัง',
    icon: Icons.door_front_door,
    costMul: 1.2,
    onEdge: true,
    materials: ['wood', 'steel'],
    weight: {
      DisasterType.storm: 1.0,
      DisasterType.flood: 1.0,
      DisasterType.earthquake: 1.0,
      DisasterType.wildfire: 1.0,
    },
  ),
  PartSpec(
    type: PartType.roof,
    name: 'หลังคา',
    hint: 'เลือกทรงหลังคา แล้วแตะช่องที่มีพื้น',
    icon: Icons.roofing,
    costMul: 1.5,
    onEdge: false,
    materials: ['wood', 'brick', 'concrete', 'steel'],
    weight: {
      DisasterType.storm: 3.0,
      DisasterType.flood: 0.5,
      DisasterType.earthquake: 1.5,
      DisasterType.wildfire: 3.0,
    },
  ),
];

PartSpec partSpec(PartType t) => parts.firstWhere((p) => p.type == t);

// ---------------------------------------------------------------------------
// ทรงหลังคา
// ---------------------------------------------------------------------------

enum RoofShape { flat, gable, shed, hip }

class RoofSpec {
  final RoofShape shape;
  final String name;
  final String desc;
  final IconData icon;

  /// true = เลือกทิศได้ (จั่ว: แนวสันหลังคา, เพิง: ทิศที่ลาดลง)
  final bool usesDir;
  final double costMul;

  /// โบนัส/โทษค่าต้านทานของทรงนี้ต่อภัยพิบัติแต่ละแบบ
  final Map<DisasterType, int> bonus;

  const RoofSpec({
    required this.shape,
    required this.name,
    required this.desc,
    required this.icon,
    required this.usesDir,
    required this.costMul,
    required this.bonus,
  });
}

const roofShapes = <RoofSpec>[
  RoofSpec(
    shape: RoofShape.flat,
    name: 'แบน',
    desc: 'ถูกที่สุด วางต่อกันได้เรียบ แต่ลมยกหลังคาได้ง่าย',
    icon: Icons.crop_landscape,
    usesDir: false,
    costMul: 0.8,
    bonus: {
      DisasterType.storm: -10,
      DisasterType.flood: 0,
      DisasterType.earthquake: 5,
      DisasterType.wildfire: 0,
    },
  ),
  RoofSpec(
    shape: RoofShape.gable,
    name: 'จั่ว',
    desc: 'ทรงมาตรฐาน วางต่อกันตามแนวสันได้ต่อเนื่อง',
    icon: Icons.change_history,
    usesDir: true,
    costMul: 1.0,
    bonus: {
      DisasterType.storm: 0,
      DisasterType.flood: 0,
      DisasterType.earthquake: 0,
      DisasterType.wildfire: 0,
    },
  ),
  RoofSpec(
    shape: RoofShape.shed,
    name: 'เพิง',
    desc: 'หลังคาลาดด้านเดียว วางต่อกันเป็นแผ่นเดียวได้',
    icon: Icons.signal_cellular_4_bar,
    usesDir: true,
    costMul: 0.9,
    bonus: {
      DisasterType.storm: -5,
      DisasterType.flood: 0,
      DisasterType.earthquake: 0,
      DisasterType.wildfire: 0,
    },
  ),
  RoofSpec(
    shape: RoofShape.hip,
    name: 'ปั้นหยา',
    desc: 'ลาดสี่ด้าน ต้านลมดีที่สุด เหมาะกับห้องเดี่ยว',
    icon: Icons.filter_hdr,
    usesDir: false,
    costMul: 1.2,
    bonus: {
      DisasterType.storm: 10,
      DisasterType.flood: 0,
      DisasterType.earthquake: 0,
      DisasterType.wildfire: 0,
    },
  ),
];

RoofSpec roofSpec(RoofShape s) => roofShapes.firstWhere((r) => r.shape == s);

/// คะแนนขั้นต่ำที่ถือว่าบ้านรอด
const passScore = 60;
