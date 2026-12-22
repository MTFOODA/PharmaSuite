import 'package:flutter/material.dart';

import 'pharma_motion_tokens.dart';

/// بوابة الأيقونات الوحيدة: أصول 3dicons CC0 محلية، ورموز تحكم مبثوقة تحافظ على معنى الإجراء.
class PharmaIcon extends StatelessWidget {
  const PharmaIcon(
    this.icon, {
    this.size,
    this.color,
    this.semanticLabel,
    this.textDirection,
    super.key,
  }) : _google = false;
  const PharmaIcon.google({this.size, this.semanticLabel, super.key})
    : icon = null,
      color = null,
      textDirection = null,
      _google = true;
  final bool _google;
  final IconData? icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  final TextDirection? textDirection;

  static final Map<IconData, String> assets = Map.unmodifiable(
    <IconData, String>{
      Icons.dashboard_outlined: 'chart',
      Icons.bar_chart: 'chart',
      Icons.bar_chart_rounded: 'chart',
      Icons.payments_outlined: 'wallet',
      Icons.point_of_sale_outlined: 'computer',
      Icons.science_outlined: 'lab',
      Icons.medication_outlined: 'lab',
      Icons.medical_services_outlined: 'lab',
      Icons.local_pharmacy_outlined: 'lab',
      Icons.inventory_2_outlined: 'cube',
      Icons.inventory_outlined: 'cube',
      Icons.shelves: 'locker',
      Icons.warehouse_outlined: 'locker',
      Icons.door_sliding_outlined: 'locker',
      Icons.shopping_bag_outlined: 'bag',
      Icons.shopping_cart_outlined: 'bag',
      Icons.add_shopping_cart: 'bag',
      Icons.add: 'plus',
      Icons.add_circle_outline: 'plus',
      Icons.storefront_outlined: 'bag',
      Icons.receipt_long_outlined: 'file-text',
      Icons.pending_actions_outlined: 'clock',
      Icons.menu_book_outlined: 'notebook',
      Icons.category_outlined: 'cube',
      Icons.grid_view: 'cube',
      Icons.settings_outlined: 'setting',
      Icons.admin_panel_settings_outlined: 'sheild',
      Icons.security: 'sheild',
      Icons.shield_outlined: 'sheild',
      Icons.person_outline: 'boy',
      Icons.people_outline: 'boy',
      Icons.groups_outlined: 'boy',
      Icons.account_circle_outlined: 'boy',
      Icons.badge_outlined: 'boy',
      Icons.manage_accounts_outlined: 'setting',
      Icons.person_add_alt: 'boy',
      Icons.person_add_outlined: 'boy',
      Icons.lock_outline: 'lock',
      Icons.favorite: 'heart',
      Icons.favorite_border: 'heart',
      Icons.search: 'zoom',
      Icons.my_location: 'map-pin',
      Icons.location_on_outlined: 'map-pin',
      Icons.add_location_alt_outlined: 'map-pin',
      Icons.history: 'clock',
      Icons.dark_mode_outlined: 'moon',
      Icons.brightness_6_outlined: 'sun',
      Icons.light_mode_outlined: 'sun',
      Icons.switch_account_outlined: 'boy',
      Icons.language: 'explorer',
      Icons.edit_outlined: 'pencil',
      Icons.delete_outline: 'trash-can',
      Icons.help_outline: 'notebook',
      Icons.notifications_none: 'notify-heart',
      Icons.notifications_active_outlined: 'notify-heart',
      Icons.local_shipping_outlined: 'travel',
      Icons.sell_outlined: 'money',
      Icons.spa_outlined: 'lab',
      Icons.healing_outlined: 'sheild',
    },
  );
  static String? assetFor(IconData? value) => assets[value];
  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context), extent = size ?? theme.size ?? 24;
    final ink = color ?? theme.color ?? Theme.of(context).colorScheme.onSurface;
    final opacity = theme.opacity ?? 1;
    final highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;
    final asset = assetFor(icon);
    Widget content;
    if (_google) {
      content = ColoredBox(
        color: Colors.white,
        child: Padding(
          padding: EdgeInsets.all(extent * .1),
          child: Image.asset(
            'assets/brand/google-g.png',
            width: extent,
            height: extent,
            filterQuality: FilterQuality.high,
            excludeFromSemantics: true,
          ),
        ),
      );
    } else if (asset != null && !highContrast) {
      content = Image.asset(
        'assets/icons3d/$asset.png',
        width: extent,
        height: extent,
        cacheWidth: (extent * MediaQuery.devicePixelRatioOf(context) * 2)
            .ceil()
            .clamp(24, 256),
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
        color: Colors.white.withValues(alpha: opacity),
        colorBlendMode: BlendMode.modulate,
      );
    } else if (highContrast) {
      content = Icon(
        icon,
        size: extent,
        color: ink,
        textDirection: textDirection,
      );
    } else {
      // شفة خلفية ولمعة علوية للرموز الدقيقة: لا استبدال للسهم/البصمة بمعنى مختلف.
      content = Stack(
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: Offset(extent * .035, extent * .06),
            child: Icon(
              icon,
              size: extent,
              color: Color.lerp(ink, Colors.black, .48),
              textDirection: textDirection,
            ),
          ),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(ink, Colors.white, .55)!,
                ink,
                Color.lerp(ink, Colors.black, .15)!,
              ],
            ).createShader(bounds),
            child: Icon(
              icon,
              size: extent,
              color: ink,
              textDirection: textDirection,
            ),
          ),
        ],
      );
    }
    return Semantics(
      label: semanticLabel,
      image: semanticLabel != null,
      child: ExcludeSemantics(
        child: SizedBox(width: extent, height: extent, child: content),
      ),
    );
  }
}

/// الأيقونة تعرض الإجراء القادم: الشمس في الوضع الداكن والقمر في الوضع الفاتح.
class PharmaThemeIcon extends StatelessWidget {
  const PharmaThemeIcon({super.key});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedSwitcher(
      duration: GreenCareMotion.duration(context, GreenCareMotion.quick),
      switchInCurve: GreenCareMotion.curve,
      switchOutCurve: GreenCareMotion.curve,
      child: PharmaIcon(
        dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        key: ValueKey(dark),
      ),
    );
  }
}
