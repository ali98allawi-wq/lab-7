package com.ali.mazad.sign;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.job.JobInfo;
import android.app.job.JobParameters;
import android.app.job.JobScheduler;
import android.app.job.JobService;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.util.Log;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import org.json.JSONObject;

public class NewsJob extends JobService {
    static final int EVERY = 7101, ONCE = 7102, NOTE = 7103;

    static void once(Context c) {
        JobScheduler s = (JobScheduler) c.getSystemService(Context.JOB_SCHEDULER_SERVICE);
        s.schedule(new JobInfo.Builder(ONCE, new ComponentName(c, NewsJob.class))
            .setMinimumLatency(1500).setOverrideDeadline(8000).build());
    }

    @Override public boolean onStartJob(final JobParameters p) {
        new Thread(() -> {
            try { check(); } catch (Throwable e) { Log.e("MazadNews", "check", e); }
            jobFinished(p, false);
        }).start();
        return true;
    }

    @Override public boolean onStopJob(JobParameters p) { return false; }

    private void check() throws Exception {
        SharedPreferences s = getSharedPreferences(MazadNews.PREF, MODE_PRIVATE);
        int mine = s.getInt("n", 0), told = s.getInt("told", 0);
        for (String u : s.getString("urls", "").split("\n")) {
            JSONObject d = read(u);
            if (d == null) continue;
            int n = d.optInt("n", 0);
            String t = d.optString("t", "");
            Log.i("MazadNews", "news " + n + " mine " + mine + " told " + told + " front " + MazadNews.front);
            if (n > mine) {
                // وهو يلعب: شاشة اللعبة نفسها تكفي
                if (n > told && !MazadNews.front && show("مزاد السيارات: نزل تحديث جديد", t)) s.edit().putInt("told", n).apply();
            } else if (told == 0 && show("مزاد السيارات: عندك آخر تحديث", t)) s.edit().putInt("told", n).apply();
            return;
        }
    }

    private JSONObject read(String u) {
        HttpURLConnection h = null;
        try {
            h = (HttpURLConnection) new URL(u).openConnection();
            h.setConnectTimeout(12000);
            h.setReadTimeout(12000);
            h.setUseCaches(false);
            h.setRequestProperty("User-Agent", "mazad");
            h.setRequestProperty("Accept", "application/vnd.github.raw+json");
            if (h.getResponseCode() != 200) return null;
            InputStream i = h.getInputStream();
            ByteArrayOutputStream o = new ByteArrayOutputStream();
            byte[] b = new byte[4096];
            for (int k; (k = i.read(b)) > 0 && o.size() < 65536; ) o.write(b, 0, k);
            JSONObject d = new JSONObject(o.toString("UTF-8"));
            return d.has("n") ? d : null;
        } catch (Throwable e) {
            Log.w("MazadNews", "read " + e);
            return null;
        } finally { if (h != null) h.disconnect(); }
    }

    private int res(String k) { return getResources().getIdentifier(k, "drawable", getPackageName()); }

    private boolean show(String title, String text) {
        NotificationManager m = (NotificationManager) getSystemService(NOTIFICATION_SERVICE);
        if (!m.areNotificationsEnabled()) return false;
        NotificationChannel c = new NotificationChannel("updates", "التحديثات", NotificationManager.IMPORTANCE_HIGH);
        c.setDescription("إشعار من ينزل تحديث للعبة");
        m.createNotificationChannel(c);
        Intent i = getPackageManager().getLaunchIntentForPackage(getPackageName());
        if (text.isEmpty()) text = "اضغط حتى تفتح اللعبة وتنزله";
        Bitmap icon = BitmapFactory.decodeResource(getResources(), res("mz_icon"));
        Notification.Builder b = new Notification.Builder(this, "updates")
            .setSmallIcon(res("mz_note")).setColor(0xFFFFC93C).setLargeIcon(icon)
            .setContentTitle(title).setContentText(text).setAutoCancel(true).setShowWhen(true)
            .setStyle(new Notification.BigPictureStyle().bigPicture(BitmapFactory.decodeResource(getResources(), res("mz_news")))
                .setBigContentTitle(title).setSummaryText(text));
        if (i != null) b.setContentIntent(PendingIntent.getActivity(this, 0, i, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
        m.notify(NOTE, b.build());
        Log.i("MazadNews", "shown " + title);
        return true;
    }
}
