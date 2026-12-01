import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

/// Uses the existing flutter_embed_unity 2.0 native plugin with direct Android
/// composition. Its SurfaceView must not be routed through a virtual display.
class AndroidUnitySurface extends StatefulWidget {
  const AndroidUnitySurface({
    super.key,
    required this.onMessage,
    required this.onCreated,
  });

  final ValueChanged<String> onMessage;
  final ValueChanged<int> onCreated;

  @override
  State<AndroidUnitySurface> createState() => _AndroidUnitySurfaceState();
}

class _AndroidUnitySurfaceState extends State<AndroidUnitySurface> {
  // The registered view type and channel of the unchanged native Unity plugin.
  static const _viewType = 'com.learntoflutter/flutter_embed_unity';
  static const _channel = MethodChannel(_viewType);
  static final _listeners = <_AndroidUnitySurfaceState>[];

  @override
  void initState() {
    super.initState();
    if (_listeners.isEmpty) {
      _channel.setMethodCallHandler((call) async {
        if (call.method != 'sendToFlutter' || _listeners.isEmpty) return;
        final listener = _listeners.last;
        if (listener.mounted) listener.widget.onMessage(call.arguments.toString());
      });
    }
    _listeners.add(this);
  }

  @override
  void dispose() {
    _listeners.remove(this);
    if (_listeners.isEmpty) _channel.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PlatformViewLink(
      viewType: _viewType,
      surfaceFactory: (context, controller) => AndroidViewSurface(
        controller: controller as AndroidViewController,
        gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
          Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
        },
        hitTestBehavior: PlatformViewHitTestBehavior.opaque,
      ),
      onCreatePlatformView: (params) {
        // Require hybrid composition even when Unity adds/reuses its SurfaceView
        // after the factory's first layout. The default AndroidView may use VD.
        final controller = PlatformViewsService.initExpensiveAndroidView(
          id: params.id,
          viewType: _viewType,
          layoutDirection: Directionality.of(context),
          onFocus: () => params.onFocusChanged(true),
        );
        controller.addOnPlatformViewCreatedListener(params.onPlatformViewCreated);
        controller.addOnPlatformViewCreatedListener(widget.onCreated);
        controller.create();
        return controller;
      },
    );
  }
}
