package com.learntoflutter.flutter_embed_unity_android.platformView

import android.view.InputDevice
import android.view.MotionEvent
import android.content.Context
import android.os.SystemClock
import java.lang.ref.WeakReference
import android.widget.FrameLayout
import io.flutter.Log
import android.view.View
import com.learntoflutter.flutter_embed_unity_android.constants.FlutterEmbedConstants.Companion.logTag
import com.learntoflutter.flutter_embed_unity_android.unity.UnityPlayerSingleton

// Since Unity 6000 the UnityPlayer class no longer impements Framelayout.
// Use a Custom Framelayout to override events that we used to override in UnityPLayerSingleton.kt.
public class CustomFrameLayout : FrameLayout  {

    constructor(context: Context) : super(context)

    // TODO: Is this still functional if not on UnityPLayer's own FrameLayout?
    override fun onWindowVisibilityChanged(visibility: Int) {
        Log.d(logTag, "CustomFrameLayout onWindowVisibilityChanged $visibility")

        cancelUnityTouch()
        if(visibility == View.VISIBLE) {
            // For some unknown reason, if window visibility changes quickly from View.VISIBLE
            // to View.GONE and back to View.VISIBLE, Unity UI appears to freeze.
            // This happens, for example, on orientation change, flutter hot reload, and
            // occasionally on widget rebuild if there is a significant change to the widget
            // tree (you can usually see this as a brief flicker of the widget).
            // The underlying UnityPlayer is still active and still responds to messages even
            // though it appears frozen, so it is purely a UI thing. Presumably a bug in Unity.
            // However using UnityPlayer to render in a View like this is not supported so
            // unlikely to be fixed by Unity
            // (see https://docs.unity3d.com/Manual/UnityasaLibrary-Android.html)
            // As a workaround, pause and resume the player unfreezes the UI
            Log.d(logTag, "UnityPlayerSingleton became visible, so pausing and resuming Unity")

            UnityPlayerSingleton.getInstance()?.pause();
            UnityPlayerSingleton.getInstance()?.resume();
           // pause()
           // resume()
        }

        super.onWindowVisibilityChanged(visibility)
    }

    companion object {
        private var attachedView = WeakReference<CustomFrameLayout>(null)

        // Physical contacts in the whole window bound how many Unity can own.
        fun onPhysicalPointerCount(deviceId: Int, eventTime: Long, count: Int) {
            val view = attachedView.get() ?: return
            view.removeCallbacks(view.releaseCheck)
            view.releaseCheckPending = false
            view.physicalPointerCount = count
            view.physicalDevice = deviceId
            view.physicalEventTime = eventTime
            view.armReleaseCheck()
        }
    }

    private var activeGesture: MotionEvent? = null
    private var activeIds = 0
    private var physicalPointerCount = 0
    private var physicalDevice = 0
    private var physicalEventTime = -1L
    private var releaseCheckPending = false
    private val releaseCheck = Runnable {
        releaseCheckPending = false
        if (hasExtraPointers()) cancelUnityTouch()
    }

    private fun hasExtraPointers(): Boolean {
        val event = activeGesture ?: return false
        return Integer.bitCount(activeIds) > physicalPointerCount &&
            event.eventTime <= physicalEventTime &&
            (event.deviceId == physicalDevice || event.deviceId == -1)
    }

    private fun armReleaseCheck() {
        if (releaseCheckPending || !hasExtraPointers()) return
        releaseCheckPending = true
        // Allow normal Flutter delivery first. Never time out a held finger.
        postDelayed(releaseCheck, 200L)
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        attachedView = WeakReference(this)
    }

    override fun onDetachedFromWindow() {
        cancelUnityTouch()
        if (attachedView.get() === this) attachedView.clear()
        physicalEventTime = -1L
        super.onDetachedFromWindow()
    }

    private fun clearGesture() {
        activeGesture?.recycle()
        activeGesture = null
        activeIds = 0
        if (releaseCheckPending) {
            removeCallbacks(releaseCheck)
            releaseCheckPending = false
        }
    }

    // The player survives route changes. Cancel before its child view is removed.
    fun cancelUnityTouch() {
        val event = activeGesture ?: return
        // A POINTER_UP snapshot still contains the finger that already lifted.
        val indices = (0 until event.pointerCount).filter {
            activeIds and (1 shl event.getPointerId(it)) != 0
        }
        val cancel = event.copy(
            eventTime = SystemClock.uptimeMillis(),
            action = MotionEvent.ACTION_CANCEL,
            pointerCount = indices.size,
            pointerProperties = Array(indices.size) { i ->
                MotionEvent.PointerProperties().also { event.getPointerProperties(indices[i], it) }
            },
            pointerCoords = Array(indices.size) { i ->
                MotionEvent.PointerCoords().also { event.getPointerCoords(indices[i], it) }
            }
        )
        clearGesture()
        try {
            super.dispatchTouchEvent(cancel)
        } finally {
            cancel.recycle()
        }
    }

    override fun onWindowFocusChanged(hasWindowFocus: Boolean) {
        if (!hasWindowFocus) cancelUnityTouch()
        super.onWindowFocusChanged(hasWindowFocus)
    }

    override fun dispatchTouchEvent(motionEvent: MotionEvent): Boolean {
        val action = motionEvent.actionMasked
        if (action == MotionEvent.ACTION_CANCEL) {
            cancelUnityTouch()
            return true
        }
        var ids = 0
        for (index in 0 until motionEvent.pointerCount) {
            ids = ids or (1 shl motionEvent.getPointerId(index))
        }
        val changedId = 1 shl motionEvent.getPointerId(motionEvent.actionIndex)
        val consistent = when (action) {
            MotionEvent.ACTION_DOWN -> {
                cancelUnityTouch()
                motionEvent.pointerCount == 1
            }
            MotionEvent.ACTION_MOVE -> ids == activeIds
            MotionEvent.ACTION_POINTER_DOWN ->
                activeIds != 0 && activeIds and changedId == 0 && ids == (activeIds or changedId)
            MotionEvent.ACTION_POINTER_UP -> motionEvent.pointerCount > 1 && ids == activeIds
            MotionEvent.ACTION_UP -> motionEvent.pointerCount == 1 && ids == activeIds
            else -> return super.dispatchTouchEvent(motionEvent)
        }
        if (!consistent) {
            cancelUnityTouch()
            return false
        }

        // Keep one device identity even if Flutter reconstructs part of the stream.
        val device = activeGesture?.deviceId ?: motionEvent.deviceId.takeUnless { it == 0 } ?: -1
        val event = if (motionEvent.deviceId != device)
            motionEvent.copy(deviceId = device, source = InputDevice.SOURCE_TOUCHSCREEN)
        else MotionEvent.obtain(motionEvent).apply { source = InputDevice.SOURCE_TOUCHSCREEN }
        try {
            when (action) {
                MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN, MotionEvent.ACTION_POINTER_UP -> {
                    activeGesture?.recycle()
                    activeGesture = MotionEvent.obtainNoHistory(event)
                    activeIds = if (action == MotionEvent.ACTION_POINTER_UP) ids xor changedId else ids
                    armReleaseCheck()
                }
                MotionEvent.ACTION_UP -> clearGesture()
            }
            val handled = super.dispatchTouchEvent(event)
            if (!handled && action == MotionEvent.ACTION_DOWN) clearGesture()
            return handled
        } finally {
            event.recycle()
        }
    }
}
