package one.halky.halkyone_app;

import android.app.Activity;
import android.os.Build;
import android.os.CancellationSignal;
import androidx.annotation.NonNull;
import androidx.credentials.CreateCredentialResponse;
import androidx.credentials.CreatePublicKeyCredentialRequest;
import androidx.credentials.CreatePublicKeyCredentialResponse;
import androidx.credentials.CredentialManager;
import androidx.credentials.CredentialManagerCallback;
import androidx.credentials.GetCredentialRequest;
import androidx.credentials.GetCredentialResponse;
import androidx.credentials.GetPublicKeyCredentialOption;
import androidx.credentials.PublicKeyCredential;
import androidx.credentials.exceptions.CreateCredentialCancellationException;
import androidx.credentials.exceptions.CreateCredentialException;
import androidx.credentials.exceptions.CreateCredentialProviderConfigurationException;
import androidx.credentials.exceptions.GetCredentialCancellationException;
import androidx.credentials.exceptions.GetCredentialException;
import androidx.credentials.exceptions.GetCredentialProviderConfigurationException;
import androidx.credentials.exceptions.NoCredentialException;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import java.util.Collections;

/**
 * Passkeys through Android's Credential Manager (ADR 0077, D3), `AndroidPasskeys` in
 * Dart: Android 14 on, where a password manager (Proton Pass, Bitwarden, Google's)
 * answers through the system without Google's services in the app. WebAuthn's JSON
 * goes in and comes out as it is; what it carries (the PRF's output among it) is the
 * Dart side's to read and to keep from the instance.
 *
 * <p>`supported`; `create` and `get`, each with `optionsJson` (WebAuthn's
 * PublicKeyCredentialCreationOptionsJSON, PublicKeyCredentialRequestOptionsJSON), answering
 * the RegistrationResponseJSON or AuthenticationResponseJSON. Refusals are errors coded
 * `cancelled` (the person closed the sheet), `none` (no passkey of the instance's),
 * `unsupported` (Android before 14, or no password manager set up for passkeys),
 * `unavailable` (no activity to show the sheet over) and `failed` (anything else, its
 * type and message given).
 */
final class PasskeyChannel implements MethodChannel.MethodCallHandler {
  private final MethodChannel channel;
  private Activity activity;

  PasskeyChannel(BinaryMessenger messenger) {
    channel = new MethodChannel(messenger, "one.halky/passkeys");
    channel.setMethodCallHandler(this);
  }

  void attach(Activity activity) {
    this.activity = activity;
  }

  void detach() {
    activity = null;
  }

  void close() {
    channel.setMethodCallHandler(null);
    activity = null;
  }

  private static boolean supported() {
    return Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE;
  }

  @Override
  public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
    switch (call.method) {
      case "supported":
        result.success(supported());
        return;
      case "create":
      case "get":
        break;
      default:
        result.notImplemented();
        return;
    }
    if (!supported()) {
      result.error("unsupported", "Passkeys take Android 14 or later.", null);
      return;
    }
    Activity shown = activity;
    if (shown == null) {
      result.error("unavailable", "No activity to show the passkey's sheet over.", null);
      return;
    }
    String options = call.argument("optionsJson");
    CredentialManager credentials = CredentialManager.create(shown);
    if ("create".equals(call.method)) {
      create(shown, credentials, options, result);
    } else {
      get(shown, credentials, options, result);
    }
  }

  private static void create(
      Activity activity,
      CredentialManager credentials,
      String options,
      MethodChannel.Result result) {
    credentials.createCredentialAsync(
        activity,
        new CreatePublicKeyCredentialRequest(options),
        new CancellationSignal(),
        activity.getMainExecutor(),
        new CredentialManagerCallback<CreateCredentialResponse, CreateCredentialException>() {
          @Override
          public void onResult(CreateCredentialResponse response) {
            if (response instanceof CreatePublicKeyCredentialResponse) {
              result.success(
                  ((CreatePublicKeyCredentialResponse) response).getRegistrationResponseJson());
            } else {
              result.error("failed", "Not a passkey: " + response.getType(), null);
            }
          }

          @Override
          public void onError(@NonNull CreateCredentialException e) {
            if (e instanceof CreateCredentialCancellationException) {
              result.error("cancelled", e.getMessage(), null);
            } else if (e instanceof CreateCredentialProviderConfigurationException) {
              result.error("unsupported", e.getMessage(), null);
            } else {
              result.error("failed", e.getType() + ": " + e.getMessage(), null);
            }
          }
        });
  }

  private static void get(
      Activity activity,
      CredentialManager credentials,
      String options,
      MethodChannel.Result result) {
    GetCredentialRequest request =
        new GetCredentialRequest(
            Collections.singletonList(new GetPublicKeyCredentialOption(options)));
    credentials.getCredentialAsync(
        activity,
        request,
        new CancellationSignal(),
        activity.getMainExecutor(),
        new CredentialManagerCallback<GetCredentialResponse, GetCredentialException>() {
          @Override
          public void onResult(GetCredentialResponse response) {
            if (response.getCredential() instanceof PublicKeyCredential) {
              result.success(
                  ((PublicKeyCredential) response.getCredential()).getAuthenticationResponseJson());
            } else {
              result.error("failed", "Not a passkey: " + response.getCredential().getType(), null);
            }
          }

          @Override
          public void onError(@NonNull GetCredentialException e) {
            if (e instanceof GetCredentialCancellationException) {
              result.error("cancelled", e.getMessage(), null);
            } else if (e instanceof NoCredentialException) {
              result.error("none", e.getMessage(), null);
            } else if (e instanceof GetCredentialProviderConfigurationException) {
              result.error("unsupported", e.getMessage(), null);
            } else {
              result.error("failed", e.getType() + ": " + e.getMessage(), null);
            }
          }
        });
  }
}
