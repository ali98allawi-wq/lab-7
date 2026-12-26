package com.ali.mazad.sign;

import android.app.Activity;
import android.app.NotificationManager;
import android.app.job.JobInfo;
import android.app.job.JobScheduler;
import android.content.ComponentName;
import android.content.Context;
import android.content.pm.PackageManager;
import android.os.Build;
import androidx.annotation.NonNull;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/** إشعار التحديث: التطبيق يسأل كل ربع ساعة حتى واللعبة مسدودة، ويحتاج بس نت */
public class MazadNews extends GodotPlugin {
    static volatile boolean front = false;
    static final String PREF = "mazad_news", ASK = "android.permission.POST_NOTIFICATIONS";
    private boolean wait = false;

    public MazadNews(Godot godot) { super(godot); }

    @NonNull @Override public String getPluginName() { return "MazadNews"; }

    @Override public void onMainResume() {
        front = true;
        if (wait && getActivity() != null) { wait = false; NewsJob.once(getActivity()); }
    }

    @Override public void onMainPause() { front = false; }

    /** n: النسخة الشغالة. urls: وين يسأل، كل سطر رابط */
    @UsedByGodot public void watch(final int n, final String urls) {
        final Activity a = getActivity();
        if (a == null) return;
        front = true;
        a.getSharedPreferences(PREF, Context.MODE_PRIVATE).edit().putInt("n", n).putString("urls", urls).apply();
        a.runOnUiThread(() -> {
            try {
                NotificationManager m = (NotificationManager) a.getSystemService(Context.NOTIFICATION_SERVICE);
                m.cancel(NewsJob.NOTE);
                JobScheduler s = (JobScheduler) a.getSystemService(Context.JOB_SCHEDULER_SERVICE);
                s.schedule(new JobInfo.Builder(NewsJob.EVERY, new ComponentName(a, NewsJob.class))
                    .setPeriodic(15 * 60 * 1000L).setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY).setPersisted(true).build());
                if (Build.VERSION.SDK_INT >= 33 && a.checkSelfPermission(ASK) != PackageManager.PERMISSION_GRANTED) {
                    wait = true;
                    a.requestPermissions(new String[]{ASK}, 77);
                } else NewsJob.once(a);
            } catch (Throwable e) { android.util.Log.e("MazadNews", "watch", e); }
        });
    }
}
