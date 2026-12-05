import 'package:material_ui/material_ui.dart';

import '../widgets/ui.dart';

/// ร้านค้า (ยังไม่อยู่ใน scope ของ MVP ตาม GDD)
class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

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
                  const Text('Shop',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800)),
                ]),
                const Spacer(),
                Image.asset(Img.iconDiamond, width: 140),
                const SizedBox(height: 12),
                const Text('เร็ว ๆ นี้ — ร้านค้าวัสดุและธีมบ้านใหม่',
                    style: TextStyle(color: Colors.white70)),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
