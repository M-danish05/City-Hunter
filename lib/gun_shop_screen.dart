import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Gun {
  final String id;
  final String name;
  final int price;
  final int damage;
  final int fireRate;
  final IconData icon;
  const Gun(this.id, this.name, this.price, this.damage, this.fireRate,
      this.icon);
}

const List<Gun> kGuns = [
  Gun('pistol', 'Pistol', 0, 2, 2, Icons.sports_martial_arts),
  Gun('smg', 'SMG', 150, 3, 4, Icons.electric_bolt),
  Gun('rifle', 'Rifle', 300, 5, 3, Icons.gps_fixed),
  Gun('shotgun', 'Shotgun', 450, 7, 1, Icons.scatter_plot),
  Gun('sniper', 'Sniper', 700, 10, 1, Icons.center_focus_strong),
];

class GunShopScreen extends StatefulWidget {
  const GunShopScreen({super.key});

  @override
  State<GunShopScreen> createState() => _GunShopScreenState();
}

class _GunShopScreenState extends State<GunShopScreen> {
  int coins = 0;
  List<String> owned = ['pistol'];
  String equipped = 'pistol';
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      coins = p.getInt('coins') ?? 0; // asli: 0 se shuru
      owned = p.getStringList('ownedGuns') ?? ['pistol'];
      if (!owned.contains('pistol')) owned.add('pistol');
      equipped = p.getString('equippedGun') ?? 'pistol';
      _loaded = true;
    });
  }

  Future<void> _persist() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('coins', coins);
    await p.setStringList('ownedGuns', owned);
    await p.setString('equippedGun', equipped);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      duration: const Duration(milliseconds: 1000),
      backgroundColor: const Color(0xFF2C2C2A),
    ));
  }

  void _onTap(Gun g) {
    final bool isOwned = owned.contains(g.id);
    if (isOwned) {
      setState(() => equipped = g.id);
      _persist();
      _toast('${g.name} equipped');
    } else {
      if (coins >= g.price) {
        setState(() {
          coins -= g.price;
          owned.add(g.id);
          equipped = g.id;
        });
        _persist();
        _toast('${g.name} bought & equipped');
      } else {
        _toast('Not enough coins');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0B10),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141821),
        foregroundColor: Colors.white,
        title: const Text('GUN SHOP',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2)),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              children: [
                const Icon(Icons.monetization_on,
                    color: Color(0xFFEFA827), size: 22),
                const SizedBox(width: 6),
                Text('$coins',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
              ],
            ),
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate:
        const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 0.92,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: kGuns.length,
        itemBuilder: (context, i) {
          final g = kGuns[i];
          final bool isOwned = owned.contains(g.id);
          final bool isEquipped = equipped == g.id;
          return _GunCard(
            gun: g,
            owned: isOwned,
            equipped: isEquipped,
            onTap: () => _onTap(g),
          );
        },
      ),
    );
  }
}

class _GunCard extends StatelessWidget {
  final Gun gun;
  final bool owned;
  final bool equipped;
  final VoidCallback onTap;

  const _GunCard({
    required this.gun,
    required this.owned,
    required this.equipped,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color btnColor;
    String btnText;
    if (equipped) {
      btnColor = const Color(0xFF3C3489);
      btnText = 'EQUIPPED';
    } else if (owned) {
      btnColor = const Color(0xFF1D9E75);
      btnText = 'EQUIP';
    } else {
      btnColor = const Color(0xFFB5842F);
      btnText = 'BUY ${gun.price}';
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF161B23),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: equipped ? const Color(0xFFEFA827) : Colors.white12,
          width: equipped ? 2 : 1,
        ),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(gun.icon, color: const Color(0xFFEFA827), size: 34),
          Text(gun.name,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15)),
          Column(
            children: [
              _stat('DMG', gun.damage, Colors.redAccent),
              const SizedBox(height: 2),
              _stat('RATE', gun.fireRate, Colors.lightBlueAccent),
            ],
          ),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: btnColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 6),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(btnText,
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, int value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('$label ',
            style: const TextStyle(color: Colors.white54, fontSize: 10)),
        Row(
          children: List.generate(
            5,
                (i) => Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 0.5),
              decoration: BoxDecoration(
                color: i < value ~/ 2 + (value % 2) ? color : Colors.white12,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ],
    );
  }
}