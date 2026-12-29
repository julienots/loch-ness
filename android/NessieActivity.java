package fr.lochness.horschamp;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.os.Bundle;
import android.os.Build;
import android.view.View;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.webkit.WebResourceRequest;

import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import java.io.InputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;

public final class NessieActivity extends Activity {
    private static final String GAME = "https://appassets.androidplatform.net/index.html";
    private WebView page;

    @Override @SuppressLint("SetJavaScriptEnabled")
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        page = new WebView(this);
        page.setBackgroundColor(0xff102426);
        WebSettings settings = page.getSettings();
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);
        settings.setBlockNetworkLoads(true);
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        page.setWebViewClient(new WebViewClient() {
            @Override public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                return !GAME.equals(request.getUrl().toString());
            }
        });
        setContentView(page);
        // An HTTPS origin gives the embedded document persistent DOM storage.
        // Load the bundled bytes directly while all network requests stay disabled.
        try (InputStream input = getAssets().open("index.html");
             ByteArrayOutputStream out = new ByteArrayOutputStream()) {
            byte[] chunk = new byte[16384];
            int length;
            while ((length = input.read(chunk)) != -1) out.write(chunk, 0, length);
            page.loadDataWithBaseURL(GAME, out.toString("UTF-8"), "text/html", "UTF-8", GAME);
        } catch (IOException e) {
            page.loadData("Le jeu est absent du paquet Android.", "text/plain", "UTF-8");
        }
    }

    @Override public void onWindowFocusChanged(boolean focused) {
        super.onWindowFocusChanged(focused);
        if (!focused) return;
        if (Build.VERSION.SDK_INT >= 30) {
            WindowInsetsController c = getWindow().getInsetsController();
            if (c != null) {
                c.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
                c.hide(WindowInsets.Type.systemBars());
            }
        } else {
            page.setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY |
                View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION);
        }
    }

    @Override public void onBackPressed() {
        page.evaluateJavascript("document.body.dataset.mode === 'home'", result -> {
            if ("true".equals(result)) finish();
            else page.evaluateJavascript("window.nessieBack && window.nessieBack()", null);
        });
    }

    @Override protected void onPause() {
        page.evaluateJavascript("window.nessiePause && window.nessiePause()", null);
        page.onPause();
        super.onPause();
    }

    @Override protected void onResume() {
        super.onResume();
        page.onResume();
    }

    @Override protected void onDestroy() {
        page.destroy();
        super.onDestroy();
    }
}
