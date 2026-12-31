package br.ilhaaurora.serra3;
import android.app.Activity;
import android.os.Bundle;
import android.view.View;
import android.view.WindowManager;
import android.webkit.*;
import android.graphics.Color;
import android.widget.*;
import android.util.Log;

public final class Serra extends Activity {
 private WebView web;
 private static final String PAGE="file:///android_asset/Serra3.html";
 private boolean light;
 private void full(){
  getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_LAYOUT_STABLE
    |View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION|View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
    |View.SYSTEM_UI_FLAG_HIDE_NAVIGATION|View.SYSTEM_UI_FLAG_FULLSCREEN|View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY);
 }
 @Override public void onWindowFocusChanged(boolean focused){super.onWindowFocusChanged(focused);if(focused)full();}
 @Override protected void onCreate(Bundle state){
  super.onCreate(state);full();getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
  boot(getPreferences(0).getBoolean("light",android.os.Build.HARDWARE.contains("ranchu")));
 }
 private void saveRenderer(final WebView w, final String url, final int retries){
  if(w!=web||!url.equals(w.getUrl()))return;
  w.evaluateJavascript("document.getElementById('load').hidden ? (liteMode ? 2 : 3) : 0",
    new ValueCallback<String>(){public void onReceiveValue(String result){
     if(w!=web||!url.equals(w.getUrl()))return;
     if("2".equals(result)||"3".equals(result)){
      light="2".equals(result);
      Log.i("SerraIII","Ready true light "+light);
      getPreferences(0).edit().putBoolean("light",light).apply();
     }else if(retries>0){
      w.postDelayed(new Runnable(){public void run(){saveRenderer(w,url,retries-1);}},750);
     }
    }});
 }
 private void boot(boolean lite){
  light=lite;
  web=new WebView(this);web.setBackgroundColor(Color.rgb(12,18,36));
  web.setOverScrollMode(View.OVER_SCROLL_NEVER);
  WebSettings config=web.getSettings();
  config.setJavaScriptEnabled(true);config.setDomStorageEnabled(true);
  config.setAllowContentAccess(false);config.setAllowFileAccess(false);
  config.setAllowFileAccessFromFileURLs(false);config.setAllowUniversalAccessFromFileURLs(false);
  config.setBlockNetworkLoads(true);
  web.setWebChromeClient(new WebChromeClient(){
   @Override public boolean onConsoleMessage(ConsoleMessage msg){
    Log.i("SerraIII",msg.lineNumber()+" "+msg.message());return true;
   }
  });
  web.setWebViewClient(new WebViewClient(){
   @Override public boolean shouldOverrideUrlLoading(WebView w,WebResourceRequest r){
    String url=r.getUrl().toString();
    return !(PAGE.equals(url)||(PAGE+"?lite").equals(url)||(PAGE+"?3d").equals(url));
   }
   @Override public void onPageFinished(WebView w,String url){
    if(url.startsWith(PAGE))saveRenderer(w,url,12);
   }
   @Override public boolean onRenderProcessGone(final WebView w,RenderProcessGoneDetail why){
    if(w!=web)return true;
    Log.w("SerraIII","Renderer unavailable. Switching to safe startup.");
    LinearLayout recover=new LinearLayout(Serra.this);
    recover.setGravity(android.view.Gravity.CENTER);recover.setOrientation(LinearLayout.VERTICAL);
    TextView text=new TextView(Serra.this);
    text.setText("Não foi possível manter a tela gráfica aberta.");recover.addView(text);
    Button retry=new Button(Serra.this);retry.setText("Reabrir no modo leve");
    retry.setOnClickListener(new View.OnClickListener(){public void onClick(View v){ boot(true); }});
    recover.addView(retry);setContentView(recover);web=null;w.destroy();return true;
   }
  });
  setContentView(web);web.loadUrl(PAGE+(light?"?lite":"?3d"));
 }
 @Override public void onBackPressed(){
  if(web==null){finish();return;}
  web.evaluateJavascript("(()=>{if(typeof mode==='undefined'||mode==='garage')return true;if(mode==='map')closeMap();else if(mode==='drive')pause();else garage();return false})()",new ValueCallback<String>(){public void onReceiveValue(String v){if("true".equals(v))finish();}});
 }
 @Override protected void onPause(){if(web!=null){web.evaluateJavascript("window.onblur&&window.onblur()",null);web.onPause();}super.onPause();}
 @Override protected void onResume(){super.onResume();if(web!=null)web.onResume();}
 @Override protected void onDestroy(){if(web!=null){web.destroy();web=null;}super.onDestroy();}
}
