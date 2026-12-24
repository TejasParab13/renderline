import 'package:flutter/material.dart';

class SideDrawer extends StatefulWidget {
  final double drawerWidth;
  final double pageScale;
  final Widget child;
  final Widget drawer;

  const SideDrawer({
    super.key,
    this.drawerWidth = 290,
    this.pageScale = 0.86,
    required this.child,
    required this.drawer,
  });

  @override
  State<SideDrawer> createState() => SideDrawerState();
}

class SideDrawerState extends State<SideDrawer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curve;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
  }

  void open() => _controller.forward();
  void close() => _controller.reverse();
  void toggle() => _controller.isForwardOrCompleted ? close() : open();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, _) {
        final t = _curve.value;
        final pageOffset = widget.drawerWidth * 0.85 * t;
        final pageScale = 1 - (1 - widget.pageScale) * t;

        return Stack(
          children: [
            Positioned(
              top: 0,
              bottom: 0,
              left: 0,
              width: widget.drawerWidth,
              child: Transform.translate(
                offset: Offset(-widget.drawerWidth * (1 - t), 0),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(28),
                    bottomRight: Radius.circular(28),
                  ),
                  child: widget.drawer,
                ),
              ),
            ),
            Transform.translate(
              offset: Offset(pageOffset, 0),
              child: Transform.scale(
                scale: pageScale,
                alignment: Alignment.centerRight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28 * t),
                  child: Stack(
                    children: [
                      widget.child,
                      if (t > 0.01)
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: close,
                            child: Container(
                              color: Colors.black.withValues(alpha: 0.15 * t),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
