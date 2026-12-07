package test.gallerycleaner.gallery_cleaner

import android.content.Intent
import android.content.pm.ApplicationInfo
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var trashProbe: AndroidTrashProbe? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        if (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0) {
            trashProbe = AndroidTrashProbe(this, flutterEngine.dartExecutor.binaryMessenger)
        }
    }

    @Deprecated("Prototype uses FlutterActivity's Activity Result hook")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (trashProbe?.onActivityResult(requestCode, resultCode) == true) return
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        if (trashProbe?.onRequestPermissionsResult(requestCode) == true) return
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onDestroy() {
        trashProbe?.dispose()
        trashProbe = null
        super.onDestroy()
    }
}
