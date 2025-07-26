import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pointer_lock/pointer_lock.dart';

class LockableListenerController {
  bool isLocked = false;
  StreamSubscription<PointerLockMoveEvent>? _pointerLockSubscription;
  Function(PointerLockMoveEvent)? _onPointerMoved;

  void addListener(Function(PointerLockMoveEvent) onPointerMoved) {
    _onPointerMoved = onPointerMoved;
  }

  void removeListener() {
    _onPointerMoved = null;
  }

  void startLock() {
    if (isLocked) return;
    isLocked = true;
    _pointerLockSubscription = pointerLock
        .createSession(
          windowsMode: PointerLockWindowsMode.capture,
          cursor: PointerLockCursor.hidden,
        )
        .listen(
          (PointerLockMoveEvent event) {
            if (_onPointerMoved != null) {
              _onPointerMoved!(event);
            }
          },
          onError: (error) {
            debugPrint('Pointer lock error: $error');
            _pointerLockSubscription = null;
            isLocked = false;
          },
          onDone: () {
            debugPrint('Pointer lock session ended');
            _pointerLockSubscription = null;
            isLocked = false;
          },
        );
  }

  void stopLock() {
    if (!isLocked) return;
    isLocked = false;
    _pointerLockSubscription?.cancel();
    _pointerLockSubscription = null;
  }

  void dispose() {
    _pointerLockSubscription?.cancel();
    _pointerLockSubscription = null;
  }
}

class LockableListener extends StatefulWidget {
  final Widget child;
  final LockableListenerController? controller;
  final PointerDownEventListener? onPointerDown;
  final PointerMoveEventListener? onPointerMove;
  final PointerUpEventListener? onPointerUp;
  final PointerHoverEventListener? onPointerHover;
  final PointerCancelEventListener? onPointerCancel;

  const LockableListener({
    super.key,
    this.controller,
    required this.child,
    this.onPointerDown,
    this.onPointerMove,
    this.onPointerUp,
    this.onPointerHover,
    this.onPointerCancel,
  });

  @override
  State<LockableListener> createState() => _LockableListenerState();
}

class _LockableListenerState extends State<LockableListener> {
  Offset? cursorPosition;

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onPointerMoved);
  }

  @override
  void dispose() {
    widget.controller?.removeListener();
    widget.controller?.dispose();
    super.dispose();
  }

  void _onPointerMoved(PointerLockMoveEvent event) {
    if (cursorPosition != null) {
      cursorPosition = cursorPosition! + event.delta;
    }

    if (widget.onPointerMove != null) {
      widget.onPointerMove!(
        PointerMoveEvent(
          position: cursorPosition ?? Offset.zero,
          delta: event.delta,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) {
        if (widget.onPointerDown != null) {
          widget.onPointerDown!(event);
        }
        cursorPosition = event.position;
      },
      onPointerMove: (event) {
        if (widget.onPointerMove != null) {
          widget.onPointerMove!(event);
        }
        cursorPosition = event.position;
      },
      onPointerUp: (event) {
        if (widget.onPointerUp != null) {
          widget.onPointerUp!(event);
        }
        cursorPosition = null;
      },
      onPointerHover: (event) {
        if (widget.onPointerHover != null) {
          widget.onPointerHover!(event);
        }
        cursorPosition = event.position;
      },
      onPointerCancel: (event) {
        if (widget.onPointerCancel != null) {
          widget.onPointerCancel!(event);
        }
        cursorPosition = null;
      },
      child: widget.child,
    );
  }
}
