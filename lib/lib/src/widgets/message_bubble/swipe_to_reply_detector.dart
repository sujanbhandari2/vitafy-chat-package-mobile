import 'package:flutter/material.dart';

class SwipeToReplyDetector extends StatefulWidget {
  const SwipeToReplyDetector({
    super.key,
    required this.enabled,
    required this.isMine,
    required this.child,
    this.onCommit,
  });

  final bool enabled;
  final bool isMine;
  final VoidCallback? onCommit;
  final Widget child;

  @override
  State<SwipeToReplyDetector> createState() => SwipeToReplyDetectorState();
}

class SwipeToReplyDetectorState extends State<SwipeToReplyDetector> {
  static const double _kMaxPull = 56;
  static const double _kCommitThreshold = 40;
  double _pull = 0;

  bool _swipeNegative(BuildContext context) {
    final isLtr = Directionality.of(context) == TextDirection.ltr;
    return isLtr ? widget.isMine : !widget.isMine;
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (!widget.enabled || widget.onCommit == null) {
      return;
    }
    final negate = _swipeNegative(context);
    setState(() {
      final next = _pull + details.delta.dx;
      if (negate) {
        _pull = next.clamp(-_kMaxPull, 0.0);
      } else {
        _pull = next.clamp(0.0, _kMaxPull);
      }
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (!widget.enabled || widget.onCommit == null) {
      setState(() => _pull = 0);
      return;
    }
    final negate = _swipeNegative(context);
    final commit =
        negate ? _pull <= -_kCommitThreshold : _pull >= _kCommitThreshold;
    if (commit) {
      widget.onCommit!();
    }
    setState(() => _pull = 0);
  }

  void _onHorizontalDragCancel() {
    setState(() => _pull = 0);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return widget.child;
    }
    return GestureDetector(
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      onHorizontalDragCancel: _onHorizontalDragCancel,
      behavior: HitTestBehavior.deferToChild,
      child: Transform.translate(
        offset: Offset(_pull, 0),
        child: widget.child,
      ),
    );
  }
}
