package com.example.x_notebook

import android.view.MotionEvent
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        // Only request immediate delivery for strokes started by a pen.
        if (event.actionMasked == MotionEvent.ACTION_DOWN &&
            event.getToolType(0) == MotionEvent.TOOL_TYPE_STYLUS
        ) {
            window.decorView.requestUnbufferedDispatch(event)
        }
        return super.dispatchTouchEvent(event)
    }
}
