package org.opi.feedbench

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.window.ComposeArkUIViewController
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.coroutines.initMainHandler
import kotlin.experimental.ExperimentalNativeApi
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sin
import kotlin.native.CName
import platform.ArkTS.ArkTS_Napi_NativeModule.napi_env
import platform.ArkTS.ArkTS_Napi_NativeModule.napi_value

@OptIn(ExperimentalForeignApi::class, ExperimentalNativeApi::class)
@CName("FeedWaveController")
fun feedWaveController(env: napi_env, animated: Boolean): napi_value {
    initMainHandler(env)
    return ComposeArkUIViewController(env) { PlaybackWave(animated) }
}

@Composable
private fun PlaybackWave(animated: Boolean) {
    var elapsed by remember { mutableLongStateOf(0L) }
    if (animated) {
        LaunchedEffect(Unit) {
            val start = withFrameNanos { it }
            while (true) {
                withFrameNanos { elapsed = it - start }
            }
        }
    }
    Canvas(Modifier.fillMaxSize()) {
        // Only the drawing changes between frames. Keep composition and layout stable.
        val phase = elapsed * 5e-9f
        val mid = size.height * 0.5f
        val pitch = size.width / 12
        repeat(12) { i ->
            val amplitude = abs(sin(phase + i * 0.69f) * cos(i * 1.1f - phase * 0.6f))
            val half = mid * (0.15f + 0.64f * amplitude)
            val x = (i + 0.5f) * pitch
            drawLine(Color(0xEBFFFFFF), Offset(x, mid - half), Offset(x, mid + half),
                pitch * 0.54f, StrokeCap.Round)
        }
    }
}
