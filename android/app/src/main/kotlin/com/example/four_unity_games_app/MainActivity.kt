package com.example.four_unity_games_app

import android.content.pm.ActivityInfo
import android.graphics.Bitmap
import android.graphics.Rect
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.InputDevice
import android.view.MotionEvent
import android.view.PixelCopy
import android.view.SurfaceView
import android.view.View
import android.view.ViewGroup
import android.view.ViewTreeObserver
import com.learntoflutter.flutter_embed_unity_android.platformView.CustomFrameLayout
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var presentationChannel: MethodChannel? = null
    private var orientationChannel: MethodChannel? = null
    private var unityGameActive = false

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        if (unityGameActive && event.isFromSource(InputDevice.SOURCE_TOUCHSCREEN)) {
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN ->
                    CustomFrameLayout.onPhysicalPointerCount(event.deviceId, event.eventTime, event.pointerCount)
                MotionEvent.ACTION_POINTER_UP ->
                    CustomFrameLayout.onPhysicalPointerCount(event.deviceId, event.eventTime, event.pointerCount - 1)
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL ->
                    CustomFrameLayout.onPhysicalPointerCount(event.deviceId, event.eventTime, 0)
            }
        }
        return super.dispatchTouchEvent(event)
    }

    override fun setRequestedOrientation(requestedOrientation: Int) {
        // Flutter menus/results and Unity share this Activity. Unity scene teardown
        // may request its old direction after Flutter has already returned home.
        val allowed = if (unityGameActive) requestedOrientation
            else ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
        super.setRequestedOrientation(allowed)
    }

    override fun onResume() {
        super.onResume()
        if (!unityGameActive) setRequestedOrientation(ActivityInfo.SCREEN_ORIENTATION_PORTRAIT)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        orientationChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "pocket_arcade/orientation"
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method != "setUnityGameActive") {
                    result.notImplemented()
                } else {
                    unityGameActive = call.argument<Boolean>("active") == true
                    if (!unityGameActive) {
                        setRequestedOrientation(ActivityInfo.SCREEN_ORIENTATION_PORTRAIT)
                    }
                    result.success(null)
                }
            }
        }
        presentationChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "pocket_arcade/unity_presentation"
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method != "isUnityFrameReady") {
                    result.notImplemented()
                } else {
                    val viewId = call.argument<Int>("viewId")
                    if (viewId == null) result.success(false)
                    else checkUnityFrame(viewId, result)
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        presentationChannel?.setMethodCallHandler(null)
        presentationChannel = null
        orientationChannel?.setMethodCallHandler(null)
        orientationChannel = null
        unityGameActive = false
        setRequestedOrientation(ActivityInfo.SCREEN_ORIENTATION_PORTRAIT)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun visibleSurface(viewId: Int): SurfaceView? {
        val root = flutterEngine?.platformViewsController?.getPlatformViewById(viewId)
            ?: return null
        // A view in a VirtualDisplay has a different root, even if isShown is true.
        if (root.rootView !== window.decorView || !root.isAttachedToWindow ||
            !root.isShown || !hasWindowFocus()) return null
        val surface = findSurface(root) ?: return null
        if (!surface.isAttachedToWindow || !surface.isShown ||
            surface.width <= 0 || surface.height <= 0 ||
            surface.width > surface.height || !surface.holder.surface.isValid) return null
        val bounds = Rect()
        if (!surface.getGlobalVisibleRect(bounds) ||
            bounds.width() < surface.width - 2 || bounds.height() < surface.height - 2) return null
        return surface
    }

    private fun findSurface(view: View): SurfaceView? {
        if (view is SurfaceView) return view
        if (view is ViewGroup) {
            for (i in 0 until view.childCount) {
                val candidate = findSurface(view.getChildAt(i))
                if (candidate != null) return candidate
            }
        }
        return null
    }

    private fun checkUnityFrame(viewId: Int, result: MethodChannel.Result) {
        val surface = visibleSurface(viewId)
        if (surface == null) {
            result.success(false)
            return
        }
        val width = surface.width
        val height = surface.height
        val bounds = Rect().also { surface.getGlobalVisibleRect(it) }
        val decor = window.decorView
        val observer = decor.viewTreeObserver
        var finished = false
        var timeout: Runnable? = null
        var commitCallback: Runnable? = null
        var drawCallback: ViewTreeObserver.OnDrawListener? = null
        val finish: (Boolean) -> Unit = { ready ->
            if (!finished) {
                finished = true
                timeout?.let { mainHandler.removeCallbacks(it) }
                if (observer.isAlive) {
                    if (Build.VERSION.SDK_INT >= 29) {
                        commitCallback?.let { observer.unregisterFrameCommitCallback(it) }
                    }
                    drawCallback?.let { observer.removeOnDrawListener(it) }
                }
                result.success(ready)
            }
        }
        val sampleFrame = Runnable {
            if (!finished) {
                if (visibleSurface(viewId) !== surface) {
                    finish(false)
                } else {
                    // The paused game can render. Require an actual queued Unity buffer;
                    // a Flutter post-frame callback alone says nothing about this surface.
                    val sample = Bitmap.createBitmap(8, 8, Bitmap.Config.ARGB_8888)
                    try {
                        PixelCopy.request(surface, sample, { status ->
                            val currentBounds = Rect()
                            val stillVisible = visibleSurface(viewId) === surface &&
                                surface.width == width && surface.height == height &&
                                surface.getGlobalVisibleRect(currentBounds) && currentBounds == bounds
                            sample.recycle()
                            finish(status == PixelCopy.SUCCESS && stillVisible)
                        }, mainHandler)
                    } catch (_: IllegalArgumentException) {
                        sample.recycle()
                        finish(false)
                    }
                }
            }
        }
        val deadline = Runnable { finish(false) }
        timeout = deadline
        mainHandler.postDelayed(deadline, 1500)
        if (Build.VERSION.SDK_INT >= 29 && decor.isHardwareAccelerated) {
            val callback = Runnable { mainHandler.post(sampleFrame) }
            commitCallback = callback
            observer.registerFrameCommitCallback(callback)
        } else {
            // API 26-28 has no frame-commit API. Wait for an Android draw traversal,
            // then sample the native surface; never substitute a fixed start delay.
            var drawObserved = false
            val callback = ViewTreeObserver.OnDrawListener {
                if (!drawObserved) {
                    drawObserved = true
                    mainHandler.post(sampleFrame)
                }
            }
            drawCallback = callback
            observer.addOnDrawListener(callback)
        }
        decor.postInvalidateOnAnimation()
    }
}
