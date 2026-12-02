
import 'package:flutter/material.dart';
import 'package:telcabo/ui/brand.dart';

class LoadingDialog extends StatelessWidget {
  static Route<void>? _route;

  /// Shows the blocking loader (at most one at a time).
  static void show(BuildContext context, {Key? key}) {
    if (_route != null) return;
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => LoadingDialog(key: key),
    );
    _route = route;
    Navigator.of(context).push(route).then((_) {
      if (identical(_route, route)) _route = null;
    });
  }

  /// Hides the loader if it is shown; never pops another route.
  static void hide(BuildContext context) {
    final route = _route;
    _route = null;
    if (route != null && route.isActive) {
      route.navigator?.removeRoute(route);
    }
  }

  const LoadingDialog({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false,
      child: LoadingWidget(),
    );
  }
}

class LoadingWidget extends StatelessWidget {
  const LoadingWidget({
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 76,
        height: 76,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 18, offset: Offset(0, 6)),
          ],
        ),
        child: const CircularProgressIndicator(
            strokeWidth: 3, color: AppColors.primary),
      ),
    );
  }
}
