package com.dimsseung.nemu

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.nio.ByteBuffer
import java.nio.ByteOrder
import org.tensorflow.lite.Interpreter

/** Only the RGB pixels of a square crop cross the channel, never camera metadata. */
object Vision {
    fun attach(context: Context, messenger: BinaryMessenger) {
        val queue = messenger.makeBackgroundTaskQueue()
        MethodChannel(messenger, "nemu/vision", io.flutter.plugin.common.StandardMethodCodec.INSTANCE, queue)
            .setMethodCallHandler { call, result ->
                if (call.method != "classify") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    result.success(classify(context, call.arguments as ByteArray))
                } catch (_: Exception) {
                    result.error("vision", "Model belum tersedia", null)
                } catch (_: LinkageError) {
                    result.error("vision", "Model belum tersedia", null)
                }
            }
    }

    private fun classify(context: Context, rgb: ByteArray): List<Int> {
        require(rgb.size == 224 * 224 * 3)
        val model = context.assets.open("efficientnet_lite0.tflite").use { stream ->
            val buffer = ByteBuffer.allocateDirect(stream.available()).order(ByteOrder.nativeOrder())
            val block = ByteArray(65536)
            while (true) {
                val count = stream.read(block)
                if (count < 0) break
                buffer.put(block, 0, count)
            }
            buffer.rewind()
            buffer
        }
        val input = ByteBuffer.allocateDirect(rgb.size * 4).order(ByteOrder.nativeOrder())
        for (pixel in rgb) input.putFloat(((pixel.toInt() and 255) - 127.5f) / 127.5f)
        input.rewind()
        val scores = arrayOf(FloatArray(1000))
        Interpreter(model, Interpreter.Options().setNumThreads(2)).use { it.run(input, scores) }
        return scores[0].indices.sortedByDescending { scores[0][it] }.take(5)
    }
}
