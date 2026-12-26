import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';

/// Uygulamanın anlam taşıyan renkleri. İşlemin nerede olduğu her yerde aynı renkle gösterilir:
/// cihazda bekleyen (amber), sunucuda kabul (yeşil), reddedilen (kırmızı), deneme paneli (mor).
@immutable
class Renkler extends ThemeExtension<Renkler> {
  const Renkler({
    required this.yerel,
    required this.yerelZemin,
    required this.kabul,
    required this.kabulZemin,
    required this.red,
    required this.redZemin,
    required this.demo,
    required this.demoZemin,
  });

  static const acik = Renkler(
    yerel: Color(0xFFB4570B),
    yerelZemin: Color(0xFFFFF4E6),
    kabul: Color(0xFF00843D),
    kabulZemin: Color(0xFFE7F6EC),
    red: Color(0xFFC13515),
    redZemin: Color(0xFFFDEDEA),
    demo: Color(0xFF6B3FA0),
    demoZemin: Color(0xFFF2EBFA),
  );

  static const koyu = Renkler(
    yerel: Color(0xFFFFB86B),
    yerelZemin: Color(0xFF3A2A16),
    kabul: Color(0xFF6FD69A),
    kabulZemin: Color(0xFF15301F),
    red: Color(0xFFFF9C8A),
    redZemin: Color(0xFF451D16),
    demo: Color(0xFFD4BBFF),
    demoZemin: Color(0xFF2F2541),
  );

  final Color yerel, yerelZemin, kabul, kabulZemin, red, redZemin, demo, demoZemin;

  static Renkler of(BuildContext context) => Theme.of(context).extension<Renkler>()!;

  @override
  Renkler copyWith() => this;

  @override
  Renkler lerp(Renkler? other, double t) => t < 0.5 ? this : (other ?? this);
}

/// Uygulamanın tek vurgu rengi (mercan). Yalnızca ana eylemlerde kullanılır: QR okut,
/// ödünç ver, iade al, seçili gezinme öğesi.
const vurgu = Color(0xFFE8495A);

/// Kartların altındaki yumuşak gölge.
List<BoxShadow> golge(BuildContext context) => Theme.of(context).brightness == Brightness.light
    ? const [
        BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6)),
        BoxShadow(color: Color(0x0A000000), blurRadius: 3, offset: Offset(0, 1)),
      ]
    : const [];

ThemeData tema(Brightness parlaklik) {
  final acik = parlaklik == Brightness.light;
  final metin = acik ? const Color(0xFF222222) : const Color(0xFFF2F2F2);
  final ikincil = acik ? const Color(0xFF6A6A6A) : const Color(0xFFA8A8A8);
  final zemin = acik ? Colors.white : const Color(0xFF121212);
  final cizgi = acik ? const Color(0xFFEBEBEB) : const Color(0xFF2E2E2E);
  final sema = ColorScheme.fromSeed(seedColor: vurgu, brightness: parlaklik).copyWith(
    primary: vurgu,
    onPrimary: Colors.white,
    primaryContainer: acik ? const Color(0xFFFFE8EA) : const Color(0xFF4A1A20),
    onPrimaryContainer: acik ? const Color(0xFF8A1C2A) : const Color(0xFFFFD9DD),
    surface: zemin,
    onSurface: metin,
    onSurfaceVariant: ikincil,
    outline: acik ? const Color(0xFFB0B0B0) : const Color(0xFF5E5E5E),
    outlineVariant: cizgi,
    surfaceContainerLowest: zemin,
    surfaceContainerLow: acik ? const Color(0xFFFAFAFA) : const Color(0xFF181818),
    surfaceContainer: acik ? const Color(0xFFF7F7F7) : const Color(0xFF1E1E1E),
    surfaceContainerHigh: acik ? const Color(0xFFF2F2F2) : const Color(0xFF242424),
    surfaceContainerHighest: acik ? const Color(0xFFEBEBEB) : const Color(0xFF2C2C2C),
    inverseSurface: metin,
    onInverseSurface: zemin,
  );
  final temel = ThemeData(colorScheme: sema, useMaterial3: true, brightness: parlaklik);
  final yazi = temel.textTheme.apply(bodyColor: metin, displayColor: metin);
  final yuvarlak = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  final dugmeYazisi = yazi.labelLarge!.copyWith(fontSize: 16, fontWeight: FontWeight.w600);
  final kalin = yazi.labelLarge!.copyWith(fontWeight: FontWeight.w600);
  return temel.copyWith(
    extensions: [acik ? Renkler.acik : Renkler.koyu],
    scaffoldBackgroundColor: zemin,
    textTheme: yazi.copyWith(
      headlineMedium: yazi.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.5),
      headlineSmall: yazi.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.4),
      titleLarge: yazi.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
      titleMedium: yazi.titleMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.1),
      titleSmall: yazi.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: zemin,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: yazi.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: metin),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: zemin,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: cizgi)),
    ),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 14)),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 50),
        shape: yuvarlak,
        textStyle: dugmeYazisi,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 50),
        shape: yuvarlak,
        foregroundColor: metin,
        side: BorderSide(color: metin),
        textStyle: dugmeYazisi,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: metin,
        textStyle: kalin.copyWith(decoration: TextDecoration.underline),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? metin : zemin),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? zemin : metin),
        side: WidgetStatePropertyAll(BorderSide(color: cizgi)),
        textStyle: WidgetStatePropertyAll(kalin),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: cizgi),
      backgroundColor: zemin,
      selectedColor: metin,
      checkmarkColor: zemin,
      labelStyle: kalin.copyWith(color: metin),
      secondaryLabelStyle: kalin.copyWith(color: zemin),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: metin,
      unselectedLabelColor: ikincil,
      indicatorColor: metin,
      dividerColor: cizgi,
      labelStyle: kalin,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: zemin,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      height: 64,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? vurgu : ikincil, size: 24),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => yazi.labelMedium!.copyWith(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? metin : ikincil,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: zemin,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    dividerTheme: DividerThemeData(color: cizgi, space: 1),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: metin, borderRadius: BorderRadius.circular(8)),
      textStyle: yazi.bodySmall!.copyWith(color: zemin),
    ),
  );
}

/// İşlemin durumunu gösteren küçük rozet: Cihazda / Sunucuda / Reddedildi.
class DurumRozeti extends StatelessWidget {
  const DurumRozeti(this.durum, {super.key, this.kucuk = false});

  final String durum;
  final bool kucuk;

  @override
  Widget build(BuildContext context) {
    final r = Renkler.of(context);
    final (ikon, ad, on, zemin) = switch (durum) {
      IslemDurumu.yerel => (Icons.done, 'Cihazda', r.yerel, r.yerelZemin),
      IslemDurumu.kabul => (Icons.done_all, 'Sunucuda', r.kabul, r.kabulZemin),
      _ => (Icons.close, 'Reddedildi', r.red, r.redZemin),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: kucuk ? 6 : 8, vertical: kucuk ? 2 : 3),
      decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(ikon, size: kucuk ? 13 : 15, color: on),
        const SizedBox(width: 4),
        Text(ad, style: TextStyle(color: on, fontSize: kucuk ? 11 : 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

/// Bölüm başlığı: büyük, kalın, cümle düzeninde.
class Baslik extends StatelessWidget {
  const Baslik(this.metin, {super.key, this.sag});

  final String metin;
  final Widget? sag;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 8, 2, 8),
      child: Row(children: [
        Text(metin, style: t.textTheme.titleLarge),
        const Spacer(),
        ?sag,
      ]),
    );
  }
}

/// Bir sayıyı tablo rakamlarıyla (hizalı) gösteren stil.
const rakamlar = [FontFeature.tabularFigures()];
