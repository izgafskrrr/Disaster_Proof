import 'package:material_ui/material_ui.dart';

import '../data/game_state.dart';
import '../widgets/iso_grid.dart';
import '../widgets/ui.dart';
import 'build_screen.dart';

/// รายการบ้านที่บันทึกไว้ (เพิ่มได้หลายหลัง)
class MyHouseScreen extends StatefulWidget {
  const MyHouseScreen({super.key});

  @override
  State<MyHouseScreen> createState() => _MyHouseScreenState();
}

class _MyHouseScreenState extends State<MyHouseScreen> {
  List<SavedHouse>? saves;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await game.loadSaves();
    if (!mounted) return;
    setState(() => saves = l);
  }

  void _pushBuild() {
    Navigator.of(context)
        .push(MaterialPageRoute(
          settings: const RouteSettings(name: 'build'),
          builder: (_) => const BuildScreen(),
        ))
        .then((_) =>
            _load()); // กลับมาแล้วโหลดรายการใหม่ (อาจมีบ้านที่เพิ่งบันทึก)
  }

  void _open(SavedHouse s) {
    game.openSaved(s);
    _pushBuild();
  }

  void _newHouse() {
    game.startNew();
    _pushBuild();
  }

  Future<void> _rename(SavedHouse s) async {
    final ctrl = TextEditingController(text: s.name);
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('เปลี่ยนชื่อบ้าน'),
        content: TextField(controller: ctrl, autofocus: true, maxLength: 24),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('ยกเลิก')),
          FilledButton(
            onPressed: () {
              final t = ctrl.text.trim();
              Navigator.pop(c, t.isEmpty ? s.name : t);
            },
            child: const Text('ตกลง'),
          ),
        ],
      ),
    );
    if (name == null) return;
    await game.renameSave(s.id, name);
    await _load();
  }

  Future<void> _delete(SavedHouse s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('ลบบ้านหลังนี้?'),
        content: Text('"${s.name}" จะถูกลบถาวร'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('ยกเลิก')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true), child: const Text('ลบ')),
        ],
      ),
    );
    if (ok != true) return;
    await game.deleteSave(s.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ScreenBackground(
        asset: Img.bgBuild,
        dim: 0.55,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(children: [
                  RoundIconButton(
                    onTap: () => Navigator.of(context).pop(),
                    child: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  const Text('My House',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 10),
                ImgButton(
                  asset: Img.buttonPlay,
                  label: '+  สร้างบ้านหลังใหม่',
                  width: 260,
                  height: 60,
                  fontSize: 17,
                  onTap: _newHouse,
                ),
                const SizedBox(height: 10),
                Expanded(child: _list()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _list() {
    final l = saves;
    if (l == null) return const Center(child: CircularProgressIndicator());
    if (l.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(Img.coverHouse, width: 200),
            const SizedBox(height: 12),
            const Text(
                'ยังไม่มีบ้านที่บันทึกไว้\nสร้างบ้านแล้วกดปุ่มบันทึกในหน้าสร้างบ้านได้เลย',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70)),
          ],
        ),
      );
    }
    return ListView.builder(
      itemCount: l.length,
      itemBuilder: (_, i) => _card(l[i]),
    );
  }

  Widget _card(SavedHouse s) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => _open(s),
        child: FramePanel(
          asset: Img.frameSilver,
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              SizedBox(
                width: 130,
                height: 130,
                child: IgnorePointer(child: IsoGrid(house: s.house)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: kPanelText,
                            fontSize: 16,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Row(children: [
                      Image.asset(Img.iconSilver, width: 18),
                      const SizedBox(width: 4),
                      Text('${s.house.cost}',
                          style: const TextStyle(
                              color: kPanelText, fontWeight: FontWeight.w700)),
                    ]),
                    const SizedBox(height: 2),
                    Text('${s.house.count} ชิ้นส่วน · แตะเพื่อแก้ไข',
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 12)),
                  ],
                ),
              ),
              Column(
                children: [
                  IconButton(
                    onPressed: () => _rename(s),
                    icon:
                        const Icon(Icons.edit_outlined, color: Colors.white70),
                  ),
                  IconButton(
                    onPressed: () => _delete(s),
                    icon: const Icon(Icons.delete_outline,
                        color: Colors.redAccent),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
