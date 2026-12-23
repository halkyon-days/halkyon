package one.halky.halkyone_app;

import android.content.ActivityNotFoundException;
import android.content.Context;
import android.content.Intent;
import android.net.ConnectivityManager;
import android.net.Network;
import android.net.NetworkCapabilities;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import androidx.annotation.NonNull;
import androidx.core.content.FileProvider;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.EventChannel;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import java.io.File;
import java.util.HashMap;
import java.util.Map;

/**
 * What every Halkyon app needs from Android (Halkyon's ADR 0042): the default
 * network and whether it is metered, as `AndroidNetworkWatch` in Dart reads
 * it. Metered is what lacks NET_CAPABILITY_NOT_METERED (cellular, a phone's
 * hotspot, Wi-Fi marked metered), unless it is temporarily not metered (an
 * unmetered 5G plan, Android 11 on).
 *
 * <p>And the lock between the open app and a headless run after a push
 * (Halkyon's ADR 0054, D5), `AndroidRunLock` in Dart: held in the process,
 * where both engines run and a file's lock would exclude nothing; an engine
 * detached lets go of what it held, so a crash leaves nothing behind.
 *
 * <p>And passkeys through Credential Manager (ADR 0077), {@link PasskeyChannel},
 * shown over the app's activity.
 */
public final class HalkyonAppPlugin
    implements FlutterPlugin,
        ActivityAware,
        MethodChannel.MethodCallHandler,
        EventChannel.StreamHandler {
  private MethodChannel methods;
  private MethodChannel files;
  private Context context;
  private EventChannel events;
  private ConnectivityManager connectivity;
  private ConnectivityManager.NetworkCallback callback;
  private final Handler main = new Handler(Looper.getMainLooper());
  private MethodChannel run;
  private PasskeyChannel passkeys;

  /** The engines of the open app, which hold the lock against a run. */
  private static int appEngines = 0;

  /** The engine of the headless run under way, if one is. */
  private static HalkyonAppPlugin runEngine = null;

  /** Whether this engine is the open app's. */
  private boolean isApp = false;

  @Override
  public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
    context = binding.getApplicationContext();
    connectivity = (ConnectivityManager) context.getSystemService(Context.CONNECTIVITY_SERVICE);
    methods = new MethodChannel(binding.getBinaryMessenger(), "one.halky/network");
    methods.setMethodCallHandler(this);
    events = new EventChannel(binding.getBinaryMessenger(), "one.halky/network/changes");
    events.setStreamHandler(this);
    files = new MethodChannel(binding.getBinaryMessenger(), "one.halky/files");
    files.setMethodCallHandler(this::onFileCall);
    run = new MethodChannel(binding.getBinaryMessenger(), "one.halky/run");
    run.setMethodCallHandler(this::onRunCall);
    passkeys = new PasskeyChannel(binding.getBinaryMessenger());
  }

  @Override
  public void onAttachedToActivity(@NonNull ActivityPluginBinding binding) {
    passkeys.attach(binding.getActivity());
  }

  @Override
  public void onDetachedFromActivityForConfigChanges() {
    passkeys.detach();
  }

  @Override
  public void onReattachedToActivityForConfigChanges(@NonNull ActivityPluginBinding binding) {
    passkeys.attach(binding.getActivity());
  }

  @Override
  public void onDetachedFromActivity() {
    passkeys.detach();
  }

  /**
   * `openApp` (whether a run is under way, which the app waits for),
   * `running`, `claimRun` (whether this engine may run: no app open, no run
   * under way) and `releaseRun`.
   */
  private void onRunCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
    synchronized (HalkyonAppPlugin.class) {
      switch (call.method) {
        case "openApp":
          if (!isApp) {
            isApp = true;
            appEngines++;
          }
          result.success(runEngine != null);
          break;
        case "running":
          result.success(runEngine != null);
          break;
        case "claimRun":
          if (appEngines > 0 || runEngine != null) {
            result.success(false);
          } else {
            runEngine = this;
            result.success(true);
          }
          break;
        case "releaseRun":
          if (runEngine == this) {
            runEngine = null;
          }
          result.success(null);
          break;
        default:
          result.notImplemented();
      }
    }
  }

  @Override
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
    methods.setMethodCallHandler(null);
    files.setMethodCallHandler(null);
    events.setStreamHandler(null);
    run.setMethodCallHandler(null);
    passkeys.close();
    synchronized (HalkyonAppPlugin.class) {
      if (isApp) {
        isApp = false;
        appEngines--;
      }
      if (runEngine == this) {
        runEngine = null;
      }
    }
    onCancel(null);
  }

  @Override
  public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
    if ("current".equals(call.method)) {
      Network network = connectivity.getActiveNetwork();
      result.success(stateOf(network, network == null ? null : capabilitiesOf(network)));
    } else {
      result.notImplemented();
    }
  }

  /**
   * Opens the file at `path` (in the cache's `halkyon_opened/`, the provider's
   * one folder) as `mimeType` in the app the system picks; whether one took
   * it.
   */
  private void onFileCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
    if (!"open".equals(call.method)) {
      result.notImplemented();
      return;
    }
    String path = call.argument("path");
    String mimeType = call.argument("mimeType");
    try {
      Intent intent =
          new Intent(Intent.ACTION_VIEW)
              .setDataAndType(
                  FileProvider.getUriForFile(
                      context, context.getPackageName() + ".halkyone_app.files", new File(path)),
                  mimeType)
              .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_ACTIVITY_NEW_TASK);
      context.startActivity(intent);
      result.success(true);
    } catch (ActivityNotFoundException | IllegalArgumentException none) {
      // No app opens it, or it is outside the provider's folder.
      result.success(false);
    }
  }

  @Override
  public void onListen(Object arguments, EventChannel.EventSink sink) {
    onCancel(null);
    callback =
        new ConnectivityManager.NetworkCallback() {
          @Override
          public void onCapabilitiesChanged(
              @NonNull Network network, @NonNull NetworkCapabilities capabilities) {
            send(sink, stateOf(network, capabilities));
          }

          @Override
          public void onLost(@NonNull Network network) {
            send(sink, stateOf(null, null));
          }
        };
    connectivity.registerDefaultNetworkCallback(callback);
  }

  @Override
  public void onCancel(Object arguments) {
    if (callback != null) {
      try {
        connectivity.unregisterNetworkCallback(callback);
      } catch (IllegalArgumentException alreadyGone) {
        // Not registered any more: nothing to undo.
      }
      callback = null;
    }
  }

  /** The callbacks come on the system's thread; the channel takes the main one. */
  private void send(EventChannel.EventSink sink, Map<String, Object> state) {
    main.post(() -> sink.success(state));
  }

  private NetworkCapabilities capabilitiesOf(Network network) {
    try {
      return connectivity.getNetworkCapabilities(network);
    } catch (SecurityException refused) {
      return null;
    }
  }

  private static Map<String, Object> stateOf(Network network, NetworkCapabilities capabilities) {
    Map<String, Object> state = new HashMap<>();
    state.put("id", network == null ? "none" : String.valueOf(network.getNetworkHandle()));
    state.put("metered", capabilities != null && isMetered(capabilities));
    return state;
  }

  private static boolean isMetered(NetworkCapabilities capabilities) {
    if (capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)) {
      return false;
    }
    return Build.VERSION.SDK_INT < Build.VERSION_CODES.R
        || !capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_TEMPORARILY_NOT_METERED);
  }
}
