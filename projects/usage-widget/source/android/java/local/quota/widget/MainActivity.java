package local.quota.widget;

import android.app.Activity;
import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Bundle;
import android.text.InputType;
import android.view.View;
import android.view.WindowInsets;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import java.text.SimpleDateFormat;
import java.util.Locale;
import java.util.Date;
import org.json.JSONArray;
import org.json.JSONObject;

public class MainActivity extends Activity {
    static final int BG=Color.rgb(16,24,32), CARD=Color.rgb(25,37,47), INK=Color.rgb(244,248,250), MUTED=Color.rgb(148,167,182), ACCENT=Color.rgb(123,228,203);
    LinearLayout content,stats; EditText address,code,name,left,total,reset; TextView status; CheckBox follow; boolean busy;
    int dp(int n){return (int)(n*getResources().getDisplayMetrics().density+0.5f);}
    TextView text(String s,int size,int color){TextView v=new TextView(this);v.setText(s);v.setTextSize(size);v.setTextColor(color);v.setPadding(0,dp(5),0,dp(5));return v;}
    LinearLayout card(){LinearLayout v=new LinearLayout(this);v.setOrientation(1);v.setPadding(dp(18),dp(12),dp(18),dp(12));GradientDrawable b=new GradientDrawable();b.setColor(CARD);b.setCornerRadius(dp(18));v.setBackground(b);LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(-1,-2);lp.bottomMargin=dp(16);v.setLayoutParams(lp);return v;}
    EditText field(LinearLayout parent,String label,String value,boolean number){parent.addView(text(label,12,MUTED));EditText v=new EditText(this);v.setText(value);v.setTextColor(INK);v.setHintTextColor(MUTED);v.setTextSize(15);v.setSingleLine(true);v.setInputType(number?InputType.TYPE_CLASS_NUMBER:InputType.TYPE_CLASS_TEXT|InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);parent.addView(v,new LinearLayout.LayoutParams(-1,-2));return v;}
    Button button(LinearLayout parent,String label,View.OnClickListener listener){Button b=new Button(this);b.setText(label);b.setAllCaps(false);b.setTextColor(BG);b.setBackgroundTintList(android.content.res.ColorStateList.valueOf(ACCENT));LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(-1,dp(48));lp.topMargin=dp(10);parent.addView(b,lp);b.setOnClickListener(listener);return b;}
    @Override public void onCreate(Bundle state){
        super.onCreate(state);ScrollView scroll=new ScrollView(this);scroll.setBackgroundColor(BG);content=new LinearLayout(this);content.setOrientation(1);content.setPadding(dp(22),dp(24),dp(22),dp(24));scroll.addView(content);setContentView(scroll);
        scroll.setOnApplyWindowInsetsListener(new View.OnApplyWindowInsetsListener(){public WindowInsets onApplyWindowInsets(View v,WindowInsets insets){content.setPadding(dp(22),dp(24)+insets.getSystemWindowInsetTop(),dp(22),dp(24)+insets.getSystemWindowInsetBottom());return insets;}});
        content.addView(text("QUOTA",13,ACCENT));content.addView(text("내 AI 사용량",30,INK));content.addView(text("ChatGPT 기록 + Codex 자동 조회",13,MUTED));
        stats=new LinearLayout(this);stats.setOrientation(1);content.addView(stats);status=text("",11,MUTED);content.addView(status);
        button(content,"지금 새로고침",new View.OnClickListener(){public void onClick(View v){refresh();}});
        button(content,"홈 화면에 위젯 추가",new View.OnClickListener(){public void onClick(View v){AppWidgetManager m=AppWidgetManager.getInstance(MainActivity.this);if(m.isRequestPinAppWidgetSupported())m.requestPinAppWidget(new ComponentName(MainActivity.this,QuotaProvider.class),null,null);else Toast.makeText(MainActivity.this,"홈 화면을 길게 누른 후 위젯 → Quota 사용량을 선택하세요.",Toast.LENGTH_LONG).show();}});
        LinearLayout pair=card();content.addView(pair);pair.addView(text("PC 연결",20,INK));pair.addView(text("Windows 위젯의 ‘휴대폰 연결’을 켠 후 같은 Wi-Fi에서 주소와 연결 코드를 입력하세요. PC가 켜져 있어야 자동 조회할 수 있습니다.",12,MUTED));
        address=field(pair,"PC 주소",Store.prefs(this).getString("address",""),false);address.setHint("http://192.168.0.10:47321");
        code=field(pair,"연결 코드",Store.prefs(this).getString("code",""),false);code.setInputType(InputType.TYPE_CLASS_TEXT|InputType.TYPE_TEXT_VARIATION_PASSWORD);
        button(pair,"연결 저장",new View.OnClickListener(){public void onClick(View v){try{String base=Store.validAddress(address.getText().toString());String token=code.getText().toString().trim();if(!token.matches("[A-Za-z0-9_-]{32}"))throw new Exception("Windows에 표시된 연결 코드를 입력하세요.");boolean changed=!base.equals(Store.prefs(MainActivity.this).getString("address",""))||!token.equals(Store.prefs(MainActivity.this).getString("code",""));android.content.SharedPreferences.Editor e=Store.prefs(MainActivity.this).edit().putString("address",base).putString("code",token);if(changed)e.remove("snapshot").remove("fetchedAt").remove("error");e.apply();refresh();}catch(Exception e){Toast.makeText(MainActivity.this,e.getMessage(),Toast.LENGTH_LONG).show();}}});
        button(pair,"PC 연결 해제",new View.OnClickListener(){public void onClick(View v){Store.prefs(MainActivity.this).edit().remove("address").remove("code").remove("snapshot").remove("error").remove("fetchedAt").apply();address.setText("");code.setText("");render();QuotaProvider.renderAll(MainActivity.this);}});
        pair.addView(text("신뢰하는 Wi-Fi에서 사용하세요. 로그인 정보는 전송하지 않으며 로컬 HTTP로 조회값만 받습니다.",11,MUTED));
        LinearLayout manual=card();content.addView(manual);manual.addView(text("ChatGPT 수동 기록",20,INK));manual.addView(text("일반 대화의 공개 잔여량 조회 방법을 확인하지 못했습니다. 확인한 수치를 직접 기록하세요.",12,MUTED));
        follow=new CheckBox(this);follow.setText("PC의 ChatGPT 수동 기록 표시");follow.setTextColor(INK);follow.setChecked(Store.prefs(this).getBoolean("followPc",true));manual.addView(follow);follow.setOnClickListener(new View.OnClickListener(){public void onClick(View v){Store.prefs(MainActivity.this).edit().putBoolean("followPc",follow.isChecked()).apply();render();QuotaProvider.renderAll(MainActivity.this);}});
        JSONObject m=null;try{m=new JSONObject(Store.prefs(this).getString("manual","{}"));}catch(Exception ignored){}
        name=field(manual,"모델 / 한도 이름",m==null?"ChatGPT":m.optString("name","ChatGPT"),false);left=field(manual,"남은 횟수",m==null||m.isNull("remaining")?"":m.optString("remaining"),true);total=field(manual,"전체 한도 (선택)",m==null||m.isNull("total")?"":m.optString("total"),true);reset=field(manual,"초기화 시각 (선택, yyyy-MM-dd HH:mm)",m==null||m.isNull("resetsAt")?"":new SimpleDateFormat("yyyy-MM-dd HH:mm",Locale.getDefault()).format(new Date(m.optLong("resetsAt")*1000)),false);
        button(manual,"휴대폰에 기록 저장",new View.OnClickListener(){public void onClick(View v){try{int n=Integer.parseInt(left.getText().toString().trim());if(n<0)throw new Exception();JSONObject m=new JSONObject();m.put("name",name.getText().toString().trim());m.put("remaining",n);m.put("recordedAt",Store.now());m.put("source","manual_phone");String cap=total.getText().toString().trim();if(!cap.isEmpty()){int count=Integer.parseInt(cap);if(count<=0||n>count)throw new Exception();m.put("total",count);}String time=reset.getText().toString().trim();if(!time.isEmpty()){if(!time.matches("\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}"))throw new Exception();SimpleDateFormat f=new SimpleDateFormat("yyyy-MM-dd HH:mm",Locale.getDefault());f.setLenient(false);m.put("resetsAt",f.parse(time).getTime()/1000);}Store.prefs(MainActivity.this).edit().putString("manual",m.toString()).putBoolean("followPc",false).apply();follow.setChecked(false);render();QuotaProvider.renderAll(MainActivity.this);Toast.makeText(MainActivity.this,"수동 기록 저장됨",Toast.LENGTH_SHORT).show();}catch(Exception e){Toast.makeText(MainActivity.this,"횟수, 전체 한도와 날짜 형식을 확인하세요.",Toast.LENGTH_LONG).show();}}});
        button(manual,"1회 사용 기록",new View.OnClickListener(){public void onClick(View v){if(follow.isChecked()){Toast.makeText(MainActivity.this,"PC 기록은 Windows 위젯에서 수정하세요.",Toast.LENGTH_LONG).show();return;}try{JSONObject m=Store.manual(MainActivity.this);if(m==null||m.isNull("remaining"))throw new Exception();m.put("remaining",Math.max(0,m.optInt("remaining")-1));m.put("recordedAt",Store.now());Store.prefs(MainActivity.this).edit().putString("manual",m.toString()).apply();left.setText(String.valueOf(m.optInt("remaining")));render();QuotaProvider.renderAll(MainActivity.this);}catch(Exception e){Toast.makeText(MainActivity.this,"남은 횟수를 먼저 저장하세요.",Toast.LENGTH_SHORT).show();}}});
        button(content,"ChatGPT 열기 ↗",new View.OnClickListener(){public void onClick(View v){startActivity(new Intent(Intent.ACTION_VIEW,Uri.parse("https://chatgpt.com/")));}});
        content.addView(text("홈 위젯은 약 30분마다 갱신하며 절전 상태에서 지연될 수 있습니다. ↻를 누르면 즉시 조회합니다. 초기화 시각이 지나도 잔여량을 임의로 채우지 않습니다.",11,MUTED));render();refresh();
    }
    void refresh(){if(busy)return;busy=true;status.setText("PC 조회 중…");final ContextHolder holder=new ContextHolder(getApplicationContext());new Thread(new Runnable(){public void run(){Store.refresh(holder.context);QuotaProvider.renderAll(holder.context);runOnUiThread(new Runnable(){public void run(){busy=false;if(!isFinishing()&&!isDestroyed())render();}});}},"quota-activity-refresh").start();}
    void render(){stats.removeAllViews();JSONObject data=Store.snapshot(this),codex=data.optJSONObject("codex");JSONArray buckets=codex==null?null:codex.optJSONArray("limits");if(buckets==null||buckets.length()==0){LinearLayout c=card();c.addView(text("CODEX · 자동 조회",12,ACCENT));c.addView(text("연결 필요",28,INK));stats.addView(c);}else for(int i=0;i<buckets.length();i++){JSONObject b=buckets.optJSONObject(i);if(b==null)continue;LinearLayout c=card();c.addView(text("CODEX · "+codex.optString("plan","자동 조회")+(buckets.length()>1?" · "+b.optString("name",b.optString("id")):""),12,ACCENT));addQuota(c,b.optJSONObject("primary"));addQuota(c,b.optJSONObject("secondary"));stats.addView(c);}LinearLayout m=card();m.addView(text("CHATGPT · 수동 기록",12,MUTED));m.addView(text(Store.manualText(this),22,INK));JSONObject record=Store.manual(this);if(record!=null&&!record.isNull("recordedAt")&&record.has("remaining")){m.addView(text((Store.prefs(this).getBoolean("followPc",true)?"PC 기록":"휴대폰 기록")+" · "+record.optString("name","ChatGPT")+" · "+Store.stamp(record.optLong("recordedAt")),11,MUTED));}stats.addView(m);status.setText(Store.status(this));}
    void addQuota(LinearLayout c,JSONObject q){if(q==null)return;c.addView(text(q.optString("label","사용 한도")+" · "+Store.percent(q),26,INK));c.addView(text(Store.reset(q),12,MUTED));}
    static class ContextHolder{final android.content.Context context;ContextHolder(android.content.Context c){context=c;}}
}
