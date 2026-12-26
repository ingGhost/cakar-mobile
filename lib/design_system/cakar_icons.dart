import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

enum CakarIconFallback { category, wallet, unknown }

abstract final class CakarIcons {
  // Keys are the stable outline names from docs/design/icon-registry.json.
  static const byKey = <String, IconData>{
    'activity': LucideIcons.activity,
    'alert-circle': LucideIcons.alertCircle,
    'alert-triangle': LucideIcons.alertTriangle,
    'archive': LucideIcons.archive,
    'archive-restore': LucideIcons.archiveRestore,
    'arrow-down-left': LucideIcons.arrowDownLeft,
    'arrow-left': LucideIcons.arrowLeft,
    'arrow-left-right': LucideIcons.arrowLeftRight,
    'arrow-up-right': LucideIcons.arrowUpRight,
    'baby': LucideIcons.baby,
    'banknote': LucideIcons.banknote,
    'bell': LucideIcons.bell,
    'bike': LucideIcons.bike,
    'book-open': LucideIcons.bookOpen,
    'briefcase': LucideIcons.briefcase,
    'briefcase-business': LucideIcons.briefcaseBusiness,
    'bus': LucideIcons.bus,
    'calendar-check': LucideIcons.calendarCheck,
    'calendar-days': LucideIcons.calendarDays,
    'calendar-range': LucideIcons.calendarRange,
    'camera': LucideIcons.camera,
    'car': LucideIcons.car,
    'chart-pie': LucideIcons.chartPie,
    'check': LucideIcons.check,
    'cigarette': LucideIcons.cigarette,
    'circle': LucideIcons.circle,
    'circle-check': LucideIcons.circleCheck,
    'circle-dollar-sign': LucideIcons.circleDollarSign,
    'circle-help': LucideIcons.circleHelp,
    'circle-x': LucideIcons.circleX,
    'clipboard-list': LucideIcons.clipboardList,
    'clock': LucideIcons.clock,
    'coffee': LucideIcons.coffee,
    'coins': LucideIcons.coins,
    'credit-card': LucideIcons.creditCard,
    'dog': LucideIcons.dog,
    'download': LucideIcons.download,
    'droplets': LucideIcons.droplets,
    'ellipsis': LucideIcons.ellipsis,
    'eye': LucideIcons.eye,
    'eye-off': LucideIcons.eyeOff,
    'flag': LucideIcons.flag,
    'folder': LucideIcons.folder,
    'fuel': LucideIcons.fuel,
    'gamepad-2': LucideIcons.gamepad2,
    'gift': LucideIcons.gift,
    'graduation-cap': LucideIcons.graduationCap,
    'hand-coins': LucideIcons.handCoins,
    'heart': LucideIcons.heart,
    'heart-pulse': LucideIcons.heartPulse,
    'home': LucideIcons.home,
    'house': LucideIcons.house,
    'image': LucideIcons.image,
    'inbox': LucideIcons.inbox,
    'landmark': LucideIcons.landmark,
    'languages': LucideIcons.languages,
    'laptop': LucideIcons.laptop,
    'layers': LucideIcons.layers,
    'link': LucideIcons.link,
    'list': LucideIcons.list,
    'list-filter': LucideIcons.listFilter,
    'loader-circle': LucideIcons.loaderCircle,
    'lock': LucideIcons.lock,
    'log-out': LucideIcons.logOut,
    'megaphone': LucideIcons.megaphone,
    'moon': LucideIcons.moon,
    'music': LucideIcons.music,
    'paperclip': LucideIcons.paperclip,
    'pause-circle': LucideIcons.pauseCircle,
    'pencil': LucideIcons.pencil,
    'percent': LucideIcons.percent,
    'phone': LucideIcons.phone,
    'pill': LucideIcons.pill,
    'plane': LucideIcons.plane,
    'plus': LucideIcons.plus,
    'receipt': LucideIcons.receipt,
    'refresh-cw': LucideIcons.refreshCw,
    'repeat': LucideIcons.repeat,
    'search': LucideIcons.search,
    'settings': LucideIcons.settings,
    'shield': LucideIcons.shield,
    'shirt': LucideIcons.shirt,
    'shopping-bag': LucideIcons.shoppingBag,
    'shopping-cart': LucideIcons.shoppingCart,
    'sliders-horizontal': LucideIcons.slidersHorizontal,
    'smartphone': LucideIcons.smartphone,
    'store': LucideIcons.store,
    'tag': LucideIcons.tag,
    'tags': LucideIcons.tags,
    'trash-2': LucideIcons.trash2,
    'undo-2': LucideIcons.undo2,
    'unlink': LucideIcons.unlink,
    'upload': LucideIcons.upload,
    'user': LucideIcons.user,
    'users': LucideIcons.users,
    'utensils': LucideIcons.utensils,
    'wallet': LucideIcons.wallet,
    'wifi': LucideIcons.wifi,
    'wifi-off': LucideIcons.wifiOff,
    'wrench': LucideIcons.wrench,
    'x': LucideIcons.x,
    'zap': LucideIcons.zap,
  };

  static IconData resolve(
    String key, {
    CakarIconFallback fallback = CakarIconFallback.unknown,
  }) =>
      byKey[key] ??
      switch (fallback) {
        CakarIconFallback.category => LucideIcons.tag,
        CakarIconFallback.wallet => LucideIcons.wallet,
        CakarIconFallback.unknown => byKey['circle-help']!,
      };
}

class CakarIcon extends StatelessWidget {
  const CakarIcon(this.iconKey, {required this.label, super.key});

  final String iconKey;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    container: true,
    excludeSemantics: true,
    child: Icon(CakarIcons.resolve(iconKey), size: 24),
  );
}
