import 'package:material_ui/material_ui.dart';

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
  DisasterInfo(DisasterType.storm, 'พายุ', 'Storm', 'ลมแรงและเศษวัสดุปลิวว่อน',
      Icons.cyclone, Color(0xFF90A4AE)),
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

  /// กลุ่มวัสดุ (wood, brick, concrete, steel, glass) ใช้กำหนดว่าชิ้นส่วนไหนใช้ได้และลวดลายตอนวาด
  final String family;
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
    required this.family,
    required this.name,
    required this.description,
    required this.cost,
    required this.resist,
    required this.color,
    required this.icon,
  });
}

/// กลุ่มวัสดุ (แต่ละกลุ่มมีหลายชนิดย่อย)
class MaterialFamily {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  const MaterialFamily(this.id, this.name, this.icon, this.color);
}

const materialFamilies = <MaterialFamily>[
  MaterialFamily('wood', 'ไม้', Icons.forest, Color(0xFFB07A45)),
  MaterialFamily('brick', 'อิฐ', Icons.view_module, Color(0xFFC0583B)),
  MaterialFamily('concrete', 'คอนกรีต', Icons.domain, Color(0xFF9AA3AB)),
  MaterialFamily('steel', 'เหล็ก', Icons.construction, Color(0xFF5C7C99)),
  MaterialFamily('glass', 'กระจก', Icons.window, Color(0xFF7FD6E8)),
];

MaterialFamily familyById(String id) =>
    materialFamilies.firstWhere((f) => f.id == id);

/// วัสดุทุกชนิดย่อยในกลุ่มเดียวกัน (ชนิดแรก = ชนิดพื้นฐาน id เดียวกับกลุ่ม)
List<MaterialSpec> variantsOf(String family) =>
    materials.where((m) => m.family == family).toList();

// ค่าตัวเลขทั้งหมดอยู่ที่นี่ที่เดียว ปรับสมดุลเกมได้ง่าย (สัปดาห์ที่ 4 ของ GDD)
const materials = <MaterialSpec>[
  MaterialSpec(
    id: 'wood',
    family: 'wood',
    name: 'ไม้เนื้ออ่อน',
    description:
        'ราคาถูก เบา ยืดหยุ่นดีเมื่อแผ่นดินไหว แต่ติดไฟง่ายและเสียหายเมื่อโดนน้ำ',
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
    id: 'wood_teak',
    family: 'wood',
    name: 'ไม้สัก',
    description:
        'ไม้เนื้อแข็ง ทนความชื้นและลมได้ดีกว่าไม้ทั่วไป แต่ยังติดไฟง่าย',
    cost: 8,
    resist: {
      DisasterType.storm: 50,
      DisasterType.flood: 35,
      DisasterType.earthquake: 75,
      DisasterType.wildfire: 15,
    },
    color: Color(0xFF8A5A2B),
    icon: Icons.forest,
  ),
  MaterialSpec(
    id: 'wood_treated',
    family: 'wood',
    name: 'ไม้กันไฟ',
    description: 'ไม้อัดน้ำยาทนไฟ ลามไฟช้าลงมาก แต่ยังไม่ทนน้ำ',
    cost: 9,
    resist: {
      DisasterType.storm: 42,
      DisasterType.flood: 28,
      DisasterType.earthquake: 70,
      DisasterType.wildfire: 45,
    },
    color: Color(0xFF9C7B4F),
    icon: Icons.forest,
  ),
  MaterialSpec(
    id: 'brick',
    family: 'brick',
    name: 'อิฐมอญ',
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
    id: 'brick_block',
    family: 'brick',
    name: 'อิฐบล็อก',
    description:
        'ก้อนใหญ่ ก่อเร็ว ราคาถูกกว่าอิฐมอญ แต่แข็งแรงน้อยกว่าเล็กน้อย',
    cost: 8,
    resist: {
      DisasterType.storm: 55,
      DisasterType.flood: 50,
      DisasterType.earthquake: 25,
      DisasterType.wildfire: 75,
    },
    color: Color(0xFFA8A096),
    icon: Icons.view_module,
  ),
  MaterialSpec(
    id: 'brick_light',
    family: 'brick',
    name: 'อิฐมวลเบา',
    description:
        'น้ำหนักเบา กันความร้อนและไฟได้ดีมาก รับแรงสั่นได้ดีกว่าอิฐทั่วไป',
    cost: 12,
    resist: {
      DisasterType.storm: 55,
      DisasterType.flood: 50,
      DisasterType.earthquake: 45,
      DisasterType.wildfire: 90,
    },
    color: Color(0xFFE3DDD2),
    icon: Icons.view_module,
  ),
  MaterialSpec(
    id: 'concrete',
    family: 'concrete',
    name: 'คอนกรีตธรรมดา',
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
    id: 'concrete_rc',
    family: 'concrete',
    name: 'คอนกรีตเสริมเหล็ก',
    description:
        'มีเหล็กเส้นอยู่ด้านใน รับแรงแผ่นดินไหวได้ดีขึ้นมาก แต่ราคาสูง',
    cost: 22,
    resist: {
      DisasterType.storm: 92,
      DisasterType.flood: 92,
      DisasterType.earthquake: 80,
      DisasterType.wildfire: 95,
    },
    color: Color(0xFF7E8A94),
    icon: Icons.domain,
  ),
  MaterialSpec(
    id: 'concrete_precast',
    family: 'concrete',
    name: 'คอนกรีตสำเร็จรูป',
    description: 'หล่อจากโรงงาน คุณภาพสม่ำเสมอ ราคากลาง ๆ',
    cost: 18,
    resist: {
      DisasterType.storm: 85,
      DisasterType.flood: 88,
      DisasterType.earthquake: 60,
      DisasterType.wildfire: 92,
    },
    color: Color(0xFFB5BCC2),
    icon: Icons.domain,
  ),
  MaterialSpec(
    id: 'steel',
    family: 'steel',
    name: 'เหล็กกล้า',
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
    id: 'steel_galv',
    family: 'steel',
    name: 'เหล็กกัลวาไนซ์',
    description: 'เคลือบสังกะสีกันสนิม ทนน้ำท่วมได้ดีกว่าเหล็กทั่วไป',
    cost: 24,
    resist: {
      DisasterType.storm: 90,
      DisasterType.flood: 70,
      DisasterType.earthquake: 90,
      DisasterType.wildfire: 60,
    },
    color: Color(0xFF8FA6B8),
    icon: Icons.construction,
  ),
  MaterialSpec(
    id: 'steel_fire',
    family: 'steel',
    name: 'เหล็กกันไฟ',
    description: 'ทาสีกันไฟ ช่วยให้เหล็กไม่อ่อนตัวเร็วเมื่อเกิดไฟไหม้',
    cost: 26,
    resist: {
      DisasterType.storm: 90,
      DisasterType.flood: 45,
      DisasterType.earthquake: 88,
      DisasterType.wildfire: 85,
    },
    color: Color(0xFFB0574A),
    icon: Icons.construction,
  ),
  MaterialSpec(
    id: 'glass',
    family: 'glass',
    name: 'กระจกธรรมดา',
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
  MaterialSpec(
    id: 'glass_tempered',
    family: 'glass',
    name: 'กระจกนิรภัย',
    description: 'อบความร้อนให้แข็งขึ้นหลายเท่า แตกเป็นเม็ดเล็กไม่บาดคน',
    cost: 18,
    resist: {
      DisasterType.storm: 40,
      DisasterType.flood: 55,
      DisasterType.earthquake: 35,
      DisasterType.wildfire: 55,
    },
    color: Color(0xFF6CC3D9),
    icon: Icons.window,
  ),
  MaterialSpec(
    id: 'glass_laminated',
    family: 'glass',
    name: 'กระจกลามิเนต',
    description:
        'สองชั้นมีฟิล์มกลาง ร้าวแล้วไม่หลุดออกจากกรอบ ทนลมพายุดีที่สุด',
    cost: 22,
    resist: {
      DisasterType.storm: 55,
      DisasterType.flood: 60,
      DisasterType.earthquake: 45,
      DisasterType.wildfire: 50,
    },
    color: Color(0xFF5FAFC4),
    icon: Icons.window,
  ),
];

MaterialSpec materialById(String id) => materials.firstWhere((m) => m.id == id);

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

  /// กลุ่มวัสดุที่ใช้กับชิ้นส่วนนี้ได้ (ทุกชนิดย่อยในกลุ่ม)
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
    hint: 'แตะช่องเพื่อวางพื้น หรือลากเพื่อปูพื้นเป็นสี่เหลี่ยม',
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
    hint:
        'ลากตามเส้นตารางเพื่อก่อผนัง (ลากทแยง = ล้อมทั้งห้อง) แตะผนังเดิมเพื่อต่อให้สูงขึ้น',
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
    hint: 'แตะเส้นขอบหรือผนังเดิม หรือลากเพื่อวางหน้าต่างหลายบาน',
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
    hint: 'แตะในห้องเพื่อมุงหลังคาทั้งห้อง หรือลากเพื่อมุงเฉพาะส่วน',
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
