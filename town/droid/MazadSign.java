package com.ali.mazad.sign;

import android.app.Activity;
import android.os.CancellationSignal;
import androidx.annotation.NonNull;
import androidx.core.content.ContextCompat;
import androidx.credentials.Credential;
import androidx.credentials.CredentialManager;
import androidx.credentials.CredentialManagerCallback;
import androidx.credentials.CustomCredential;
import androidx.credentials.GetCredentialRequest;
import androidx.credentials.GetCredentialResponse;
import androidx.credentials.exceptions.GetCredentialException;
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption;
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential;
import java.util.HashSet;
import java.util.Set;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

/** قائمة حسابات Google داخل اللعبة */
public class MazadSign extends GodotPlugin {
    public MazadSign(Godot godot) { super(godot); }

    @NonNull @Override public String getPluginName() { return "MazadSign"; }

    @NonNull @Override public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> s = new HashSet<>();
        s.add(new SignalInfo("signed", String.class));
        s.add(new SignalInfo("failed", String.class));
        return s;
    }

    /** يعيد تشغيل اللعبة بعد التحديث */
    @UsedByGodot public void restart() {
        final Activity a = getActivity();
        if (a == null) return;
        a.runOnUiThread(() -> org.godotengine.godot.utils.ProcessPhoenix.triggerRebirth(a));
    }

    @UsedByGodot public void sign(final String client, final String nonce) {
        final Activity a = getActivity();
        if (a == null) { emitSignal("failed", "no activity"); return; }
        a.runOnUiThread(() -> {
            try {
                GetSignInWithGoogleOption o = new GetSignInWithGoogleOption.Builder(client).setNonce(nonce).build();
                GetCredentialRequest r = new GetCredentialRequest.Builder().addCredentialOption(o).build();
                CredentialManager.create(a).getCredentialAsync(a, r, new CancellationSignal(), ContextCompat.getMainExecutor(a),
                    new CredentialManagerCallback<GetCredentialResponse, GetCredentialException>() {
                        @Override public void onResult(GetCredentialResponse x) {
                            Credential c = x.getCredential();
                            if (c instanceof CustomCredential && c.getType().startsWith("com.google.android.libraries.identity.googleid.TYPE_GOOGLE_ID_TOKEN"))
                                emitSignal("signed", GoogleIdTokenCredential.createFrom(c.getData()).getIdToken());
                            else emitSignal("failed", "type " + c.getType());
                        }
                        @Override public void onError(@NonNull GetCredentialException e) {
                            emitSignal("failed", (e.getType() + " " + e.getMessage()).toLowerCase());
                        }
                    });
            } catch (Throwable e) { emitSignal("failed", "error " + e.getMessage()); }
        });
    }
}
