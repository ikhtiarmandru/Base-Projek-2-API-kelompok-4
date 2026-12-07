import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Navbar bawah: Beranda, Kegiatan, [+ Tambah], Cuaca, Profil.
/// current = -1 artinya tidak ada tab aktif (dipakai di form tambah kegiatan).
class AppBottomNav extends StatelessWidget {
  final int current;
  final ValueChanged<int> onTap;
  final VoidCallback onAdd;
  final bool addActive;
  const AppBottomNav({
    super.key,
    required this.current,
    required this.onTap,
    required this.onAdd,
    this.addActive = false,
  });

  Widget _item(int i, IconData icon, String label) {
    final active = current == i;
    final color = active ? AppColors.skyDeep : AppColors.inkSoft;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => onTap(i),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 48,
              height: 30,
              decoration: BoxDecoration(
                color: active ? AppColors.skyTint : Colors.transparent,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fab() {
    return Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.sunsetTop, AppColors.sunsetDeep],
        ),
        border: Border.all(color: AppColors.skyLight, width: 5),
        boxShadow: [
          if (addActive) const BoxShadow(color: AppColors.sunsetSoft, spreadRadius: 4),
          BoxShadow(
            color: AppColors.sunsetDeep.withAlpha(90),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onAdd,
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.skyLight.withAlpha(0), AppColors.skyLight],
          stops: const [0.0, 0.7],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: SizedBox(
            height: 101,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 72,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.skyDeep.withAlpha(60),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        _item(0, Icons.home_rounded, 'Beranda'),
                        _item(1, Icons.calendar_month_rounded, 'Kegiatan'),
                        const SizedBox(width: 70),
                        _item(2, Icons.wb_cloudy_rounded, 'Cuaca'),
                        _item(3, Icons.person_rounded, 'Profil'),
                      ],
                    ),
                  ),
                ),
                Positioned(top: 0, left: 0, right: 0, child: Center(child: _fab())),
              ],
            ),
          ),
        ),
      ),
    );
  }
}