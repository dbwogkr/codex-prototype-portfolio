package local.quota.widget;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.widget.RemoteViews;
import org.json.JSONObject;

public class QuotaProvider extends AppWidgetProvider {
    static final String REFRESH="local.quota.widget.REFRESH";
    @Override public void onReceive(final Context context, Intent intent) {
        if(REFRESH.equals(intent.getAction())) asyncRefresh(context);
        else super.onReceive(context,intent);
    }
    @Override public void onUpdate(Context c, AppWidgetManager manager, int[] ids) { asyncRefresh(c); }
    void asyncRefresh(final Context c) {
        final PendingResult pending=goAsync(); renderAll(c);
        new Thread(new Runnable(){ public void run(){ try { Store.refresh(c); renderAll(c); } finally { pending.finish(); } }},"quota-refresh").start();
    }
    public static void renderAll(Context c) {
        AppWidgetManager manager=AppWidgetManager.getInstance(c); int[] ids=manager.getAppWidgetIds(new ComponentName(c,QuotaProvider.class));
        for(int id:ids){
            RemoteViews views=new RemoteViews(c.getPackageName(),R.layout.widget);
            JSONObject bucket=Store.firstBucket(c), primary=bucket==null?null:bucket.optJSONObject("primary"), secondary=bucket==null?null:bucket.optJSONObject("secondary");
            String label=primary==null?"Codex":primary.optString("label","Codex");
            views.setTextViewText(R.id.codex,primary==null?"Codex · 연결 필요":label+" · "+Store.percent(primary));
            views.setProgressBar(R.id.progress,100,primary==null?0:(int)Math.round(Math.max(0,Math.min(100,primary.optDouble("remainingPercent",0)))),false);
            views.setTextViewText(R.id.secondary,secondary==null?(primary==null?"탭하여 PC 연결을 설정하세요":Store.reset(primary)):secondary.optString("label","주간 한도")+" · "+Store.percent(secondary)+"\n"+Store.reset(primary));
            views.setTextViewText(R.id.chatgpt,Store.manualText(c)); views.setTextViewText(R.id.status,Store.status(c));
            PendingIntent open=PendingIntent.getActivity(c,0,new Intent(c,MainActivity.class),PendingIntent.FLAG_UPDATE_CURRENT|PendingIntent.FLAG_IMMUTABLE);
            PendingIntent refresh=PendingIntent.getBroadcast(c,1,new Intent(c,QuotaProvider.class).setAction(REFRESH),PendingIntent.FLAG_UPDATE_CURRENT|PendingIntent.FLAG_IMMUTABLE);
            views.setOnClickPendingIntent(R.id.root,open); views.setOnClickPendingIntent(R.id.refresh,refresh); manager.updateAppWidget(id,views);
        }
    }
}
