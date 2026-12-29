package tech.esworkshop.firebasebridge;

import android.os.Bundle;

import androidx.annotation.NonNull;

import com.google.firebase.analytics.FirebaseAnalytics;
import com.google.firebase.crashlytics.FirebaseCrashlytics;

import org.godotengine.godot.Dictionary;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/**
 * Firebase Analytics and Crashlytics for Chain Escape. GDScript reaches it
 * through Engine.get_singleton("FirebaseBridge") (scripts/analytics/analytics.gd).
 * Nothing is collected until set_enabled(true).
 */
public class FirebaseBridge extends GodotPlugin {
    private FirebaseAnalytics analytics;

    public FirebaseBridge(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "FirebaseBridge";
    }

    private FirebaseAnalytics analytics() {
        if (analytics == null && getActivity() != null) {
            analytics = FirebaseAnalytics.getInstance(getActivity());
        }
        return analytics;
    }

    /** Turns collecting on or off (Analytics and Crashlytics together). */
    @UsedByGodot
    public void set_enabled(boolean on) {
        FirebaseAnalytics a = analytics();
        if (a != null) {
            a.setAnalyticsCollectionEnabled(on);
            if (!on) {
                a.resetAnalyticsData();
            }
        }
        FirebaseCrashlytics.getInstance().setCrashlyticsCollectionEnabled(on);
    }

    /** One event; values may be whole numbers, decimals, text or true/false. */
    @UsedByGodot
    public void log_event(String name, Dictionary params) {
        FirebaseAnalytics a = analytics();
        if (a == null) {
            return;
        }
        Bundle bundle = new Bundle();
        if (params != null) {
            for (String key : params.get_keys()) {
                Object value = params.get(key);
                if (value instanceof Integer || value instanceof Long) {
                    bundle.putLong(key, ((Number) value).longValue());
                } else if (value instanceof Float || value instanceof Double) {
                    bundle.putDouble(key, ((Number) value).doubleValue());
                } else if (value instanceof Boolean) {
                    bundle.putLong(key, ((Boolean) value) ? 1L : 0L);
                } else if (value != null) {
                    bundle.putString(key, String.valueOf(value));
                }
            }
        }
        a.logEvent(name, bundle);
    }

    /** A fact about the player that stays (build kind, theme...). */
    @UsedByGodot
    public void set_user_property(String name, String value) {
        FirebaseAnalytics a = analytics();
        if (a != null) {
            a.setUserProperty(name, value);
        }
        FirebaseCrashlytics.getInstance().setCustomKey(name, value);
    }

    /** The screen the player is on (also kept for crash reports). */
    @UsedByGodot
    public void set_screen(String screen) {
        FirebaseAnalytics a = analytics();
        if (a != null) {
            Bundle bundle = new Bundle();
            bundle.putString(FirebaseAnalytics.Param.SCREEN_NAME, screen);
            bundle.putString(FirebaseAnalytics.Param.SCREEN_CLASS, screen);
            a.logEvent(FirebaseAnalytics.Event.SCREEN_VIEW, bundle);
        }
        FirebaseCrashlytics.getInstance().setCustomKey("screen", screen);
    }

    /** A line kept with the next crash report. */
    @UsedByGodot
    public void crash_log(String message) {
        FirebaseCrashlytics.getInstance().log(message);
    }

    /**
     * A problem that did not crash the game, sent as a non-fatal report.
     * [frames]: the GDScript backtrace, newest first, each "function|file|line";
     * it becomes the report's stack, so Crashlytics groups errors by where they
     * happened in the game's scripts (not all under this Java method).
     */
    @UsedByGodot
    public void record_error(String message, String[] frames) {
        GDScriptError error = new GDScriptError(message);
        if (frames != null && frames.length > 0) {
            StackTraceElement[] stack = new StackTraceElement[frames.length];
            for (int i = 0; i < frames.length; i++) {
                String[] part = frames[i].split("\\|", 3);
                String function = part.length > 0 && !part[0].isEmpty() ? part[0] : "?";
                String file = part.length > 1 ? part[1] : "?";
                int line = 0;
                try {
                    line = part.length > 2 ? Integer.parseInt(part[2]) : 0;
                } catch (NumberFormatException ignored) {
                }
                stack[i] = new StackTraceElement("GDScript", function, file, line);
            }
            error.setStackTrace(stack);
        }
        FirebaseCrashlytics.getInstance().recordException(error);
    }

    /** TEST builds: crashes the app on purpose (a Java crash) to check reports. */
    @UsedByGodot
    public void test_crash() {
        if (getActivity() == null) {
            return;
        }
        getActivity().runOnUiThread(() -> {
            throw new RuntimeException("Chain Escape test crash (Settings, tester tools)");
        });
    }

    /** The report's title in Crashlytics: "GDScriptError: <message>". */
    static class GDScriptError extends RuntimeException {
        GDScriptError(String message) {
            super(message);
        }
    }
}
