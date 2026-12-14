package test.gallerycleaner.gallery_cleaner

import android.content.Intent
import android.content.pm.ApplicationInfo
import android.os.Bundle
import androidx.lifecycle.Lifecycle
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterFragmentActivity() {
    private var trashProbe: AndroidTrashProbe? = null
    private var trashBridge: AndroidTrashBridge? = null
    private var trashFixtures: AndroidTrashFixtures? = null
    private var orchestrationFixtures: AndroidTrashFixtures? = null
    private var trashOperation: String? = null
    private val fixtureRecreation = TrashRecreationGate()
    // Registered unconditionally, in stable order, before the Activity starts.
    private val trashLauncher = registerForActivityResult(ActivityResultContracts.StartIntentSenderForResult()) { result ->
        fixtureRecreation.clear(trashOperation)
        trashBridge?.onResult(trashOperation, result.resultCode)
        trashOperation = null
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        trashOperation = savedInstanceState?.getString("gallery.trash.operation")
        super.onCreate(savedInstanceState)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        outState.putString("gallery.trash.operation", trashOperation)
        super.onSaveInstanceState(outState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val runtime = AndroidTrashRuntime.get(this)
        trashBridge = AndroidTrashBridge(flutterEngine.dartExecutor.binaryMessenger, runtime, canLaunch = {
            !isFinishing && !isDestroyed && lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED) && hasWindowFocus()
        }) { id, intent ->
            trashOperation = id
            try {
                trashLauncher.launch(IntentSenderRequest.Builder(intent.intentSender).build())
                fixtureRecreation.launched(id)
            } catch (error: Exception) {
                fixtureRecreation.clear(id)
                trashOperation = null
                throw error
            }
        }
        if (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0) {
            trashFixtures = AndroidTrashFixtures(this, flutterEngine.dartExecutor.binaryMessenger, runtime,
                fixtureRecreation::arm)
            orchestrationFixtures = AndroidTrashFixtures(this, flutterEngine.dartExecutor.binaryMessenger, runtime,
                fixtureRecreation::arm, TrashFixtureProfile.ORCHESTRATION)
            trashProbe = AndroidTrashProbe(this, flutterEngine.dartExecutor.binaryMessenger) { runtime.busy }
        }
    }

    override fun onPause() {
        super.onPause()
        if (fixtureRecreation.consumePaused(trashOperation)) {
            // No timer before launch. The system Activity must first pause this host.
            window.decorView.post { if (!isFinishing && !isDestroyed) recreate() }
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
        orchestrationFixtures?.dispose()
        orchestrationFixtures = null
        trashFixtures?.dispose()
        trashFixtures = null
        trashBridge?.dispose()
        trashBridge = null
        trashProbe?.dispose()
        trashProbe = null
        super.onDestroy()
    }
}
