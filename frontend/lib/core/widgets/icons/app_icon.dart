import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class AppIconData {
  const AppIconData(this.colorName, [this.lineName]);

  const AppIconData.line(this.lineName) : colorName = null;

  final String? colorName;
  final String? lineName;

  static const String _host = 'https://img.icons8.com';

  String url({required bool line, required double size}) {
    final pixels = size <= 48 ? 96 : 192;
    if (line && lineName != null) {
      return '$_host/fluency-systems-regular/$pixels/$lineName.png';
    }
    return '$_host/fluency/$pixels/${colorName ?? lineName}.png';
  }

  @override
  bool operator ==(Object other) =>
      other is AppIconData &&
      other.colorName == colorName &&
      other.lineName == lineName;

  @override
  int get hashCode => Object.hash(colorName, lineName);
}

class AppIcons {
  AppIcons._();

  static const dashboard = AppIconData('dashboard-layout');
  static const shop = AppIconData('shop');
  static const shopLocation = AppIconData('shop-location');
  static const analytics = AppIconData('combo-chart');
  static const statistics = AppIconData('statistics');
  static const customers = AppIconData('conference-call');
  static const team = AppIconData('user-group-man-man');
  static const products = AppIconData('product');
  static const groceries = AppIconData('fruit-bag');
  static const purchases = AppIconData('shopping-bag');
  static const cart = AppIconData('shopping-cart');
  static const basket = AppIconData('shopping-basket');
  static const receipt = AppIconData('bill');
  static const staff = AppIconData('employee-card');
  static const roles = AppIconData('user-shield');
  static const permissions = AppIconData('security-checked');
  static const admin = AppIconData('administrator-male');
  static const user = AppIconData('user-male-circle');
  static const addUser = AppIconData('add-user-male', 'plus-math');
  static const editUser = AppIconData('edit-user-male', 'edit');
  static const settings = AppIconData('settings');
  static const signOut = AppIconData('exit');
  static const openAccount = AppIconData('login-rounded-right', 'right');
  static const timer = AppIconData('timer');
  static const add = AppIconData('add', 'plus-math');
  static const edit = AppIconData('edit', 'edit');
  static const delete = AppIconData('delete-forever', 'trash');
  static const search = AppIconData('search', 'search');
  static const filter = AppIconData('filter', 'filter');
  static const clearFilters = AppIconData('clear-filters');
  static const refresh = AppIconData('refresh', 'refresh');
  static const approve = AppIconData('ok', 'checkmark');
  static const reject = AppIconData('cancel', 'multiply');
  static const blocked = AppIconData('cancel-2');
  static const activate = AppIconData('toggle-on');
  static const deactivate = AppIconData('toggle-off');
  static const visible = AppIconData('visible', 'visible');
  static const hidden = AppIconData('invisible', 'invisible');
  static const location = AppIconData('marker');
  static const myLocation = AppIconData('location');
  static const phone = AppIconData('phone');
  static const mail = AppIconData('mail');
  static const calendar = AppIconData('calendar', 'calendar');
  static const today = AppIconData('today');
  static const money = AppIconData('money-bag');
  static const rupee = AppIconData('rupee');
  static const sales = AppIconData('total-sales');
  static const trendingUp = AppIconData('bullish');
  static const cash = AppIconData('cash');
  static const card = AppIconData('bank-card-back-side');
  static const wallet = AppIconData('wallet');
  static const savings = AppIconData('money-box');
  static const offer = AppIconData('price-tag');
  static const qrCode = AppIconData('qr-code');
  static const star = AppIconData('star');
  static const trophy = AppIconData('trophy');
  static const crown = AppIconData('crown');
  static const online = AppIconData('online');
  static const delivery = AppIconData('delivery');
  static const image = AppIconData('picture');
  static const addImage = AppIconData('add-image');
  static const camera = AppIconData('camera');
  static const upload = AppIconData('upload');
  static const lock = AppIconData('lock');
  static const password = AppIconData('password');
  static const key = AppIconData('key');
  static const resetPassword = AppIconData('key-security');
  static const pending = AppIconData('hourglass');
  static const verified = AppIconData('verified-account');
  static const success = AppIconData('ok', 'checkmark');
  static const warning = AppIconData('error');
  static const error = AppIconData('high-priority');
  static const info = AppIconData('info', 'info');
  static const help = AppIconData('help');
  static const empty = AppIconData('empty-box');
  static const inbox = AppIconData('inbox');
  static const noResults = AppIconData('nothing-found');
  static const offline = AppIconData('wi-fi-disconnected');
  static const slowNetwork = AppIconData('no-connection');
  static const listView = AppIconData('list');
  static const gridView = AppIconData('categorize');
  static const category = AppIconData('tags');
  static const warehouse = AppIconData('warehouse');
  static const copy = AppIconData('copy', 'copy');
  static const history = AppIconData('order-history');
  static const sparkle = AppIconData('sparkling');
  static const rocket = AppIconData('rocket');
  static const business = AppIconData('business');

  static const close = AppIconData.line('multiply');
  static const check = AppIconData.line('checkmark');
  static const chevronRight = AppIconData.line('chevron-right');
  static const chevronLeft = AppIconData.line('chevron-left');
  static const chevronDown = AppIconData.line('expand-arrow');
  static const chevronUp = AppIconData.line('collapse-arrow');
  static const back = AppIconData.line('left');
  static const forward = AppIconData.line('right');
  static const sortUp = AppIconData.line('up');
  static const sortDown = AppIconData.line('down');
  static const more = AppIconData.line('more');
  static const menu = AppIconData.line('menu');
  static const minus = AppIconData.line('minus');
  static const expandSidebar = AppIconData.line('double-right');
  static const collapseSidebar = AppIconData.line('double-left');
}

class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size = 20,
    this.color,
    this.monochrome = false,
    this.semanticLabel,
  });

  final AppIconData icon;
  final double size;
  final Color? color;
  final bool monochrome;
  final String? semanticLabel;

  static bool networkEnabled = true;

  static String urlFor(
    AppIconData icon, {
    double size = 20,
    bool monochrome = false,
  }) => icon.url(line: monochrome || icon.colorName == null, size: size);

  static Future<void> precache(
    BuildContext context,
    Iterable<AppIconData> icons,
  ) async {
    if (!networkEnabled) return;
    await Future.wait([
      for (final icon in icons)
        precacheImage(NetworkImage(urlFor(icon)), context, onError: (_, _) {}),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final useLine = monochrome || icon.colorName == null;
    final tint = useLine
        ? (color ?? IconTheme.of(context).color ?? AppColors.icon)
        : null;
    final placeholder = SizedBox.square(dimension: size);

    Widget child = placeholder;
    if (networkEnabled) {
      child = Image.network(
        icon.url(line: useLine, size: size),
        width: size,
        height: size,
        color: tint,
        colorBlendMode: tint == null ? null : BlendMode.srcIn,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        frameBuilder: (context, image, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded) return image;
          return AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: const Duration(milliseconds: 160),
            child: image,
          );
        },
        errorBuilder: (_, _, _) => placeholder,
      );
    }

    return Semantics(
      label: semanticLabel,
      image: semanticLabel != null,
      child: SizedBox.square(dimension: size, child: child),
    );
  }
}

class AppIconBubble extends StatelessWidget {
  const AppIconBubble({
    super.key,
    required this.icon,
    this.tone = AppTone.mint,
    this.size = 44,
    this.iconSize,
    this.circle = false,
  });

  final AppIconData icon;
  final AppTone tone;
  final double size;
  final double? iconSize;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tone.surface,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(size * 0.32),
      ),
      child: AppIcon(
        icon,
        size: iconSize ?? size * 0.55,
        color: tone.foreground,
      ),
    );
  }
}
