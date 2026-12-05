import 'package:material_ui/material_ui.dart';

import '../data/game_data.dart';
import '../widgets/ui.dart';

/// คลังข้อมูลอธิบายคุณสมบัติวัสดุทางสถาปัตยกรรม
class MaterialsScreen extends StatelessWidget {
  const MaterialsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ScreenBackground(
        asset: Img.bgBuild,
        dim: 0.55,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  RoundIconButton(
                    onTap: () => Navigator.of(context).pop(),
                    child: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  const Text('Materials',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800)),
                ]),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  children: [
                    for (final f in materialFamilies) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
                        child: Text(f.name,
                            style: const TextStyle(
                                color: kOrange,
                                fontSize: 18,
                                fontWeight: FontWeight.w800)),
                      ),
                      for (final m in variantsOf(f.id)) _card(m),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(MaterialSpec m) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: FramePanel(
        asset: Img.materialsFrame,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(m.icon, color: m.color, size: 34),
              const SizedBox(width: 10),
              Text(m.name,
                  style: const TextStyle(
                      color: kPanelText,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
              const Spacer(),
              Image.asset(Img.iconSilver, width: 20),
              const SizedBox(width: 4),
              Text('${m.cost}',
                  style: const TextStyle(
                      color: kPanelText, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 6),
            Text(m.description,
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 10),
            for (final d in disasters)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(children: [
                  Icon(d.icon, color: d.color, size: 18),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 78,
                    child: Text(d.name,
                        style:
                            const TextStyle(color: kPanelText, fontSize: 12)),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: m.resist[d.type]! / 100,
                        minHeight: 7,
                        backgroundColor: Colors.black38,
                        color: kOrange,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 26,
                    child: Text('${m.resist[d.type]}',
                        textAlign: TextAlign.right,
                        style:
                            const TextStyle(color: kPanelText, fontSize: 12)),
                  ),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}
