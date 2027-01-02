package io.shtong.app.plugins

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.shtong.app.TokenGatewayService

class TokenGatewayPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {

    private lateinit var channel: MethodChannel
    private var context: android.content.Context? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(
            binding.binaryMessenger,
            "io.shtong.app/token_gateway",
        )
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        context = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val appContext = context
        if (appContext == null) {
            result.error("no_context", "application context unavailable", null)
            return
        }
        when (call.method) {
            "start" -> {
                TokenGatewayService.start(appContext)
                result.success(null)
            }
            "stop" -> {
                TokenGatewayService.stop(appContext)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }
}
