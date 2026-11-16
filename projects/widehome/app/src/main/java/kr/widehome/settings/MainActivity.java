package kr.widehome.settings;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.ResolveInfo;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.RippleDrawable;
import android.content.res.ColorStateList;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.provider.Settings;
import android.view.Gravity;
import android.view.View;
import android.view.WindowInsets;
import android.view.inputmethod.InputMethodManager;
import android.content.Context;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.SeekBar;
import android.widget.Switch;
import android.widget.TextView;
import android.widget.Toast;
import java.util.Locale;

public final class MainActivity extends Activity {
    private static final int BG=0xFF10191D, CARD=0xFF1C292E, TEXT=0xFFF1F5EF,
        MUTED=0xFFA6B8B8, ACCENT=0xFFBDFF9F, BORDER=0xFF344449;
    private SharedPreferences prefs;
    private LayoutPlan plan;
    private LinearLayout body, navigation;
    private ScrollView scroll;
    private int page;
    private boolean appsPreview;
    private ScreenPreview preview;
    private TextView planSummary;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        prefs=getSharedPreferences("widehome",MODE_PRIVATE);
        plan=new LayoutPlan(prefs.getInt("hc",5),prefs.getInt("hr",6),prefs.getInt("ac",5),
            prefs.getInt("ar",6),prefs.getInt("icons",85),prefs.getInt("margin",10),prefs.getBoolean("labels",true));
        page=state==null?0:state.getInt("page",0);
        appsPreview=prefs.getBoolean("appsPreview",false);
        if(Build.VERSION.SDK_INT>=30) getWindow().setDecorFitsSystemWindows(false);
        FrameLayout safe=new FrameLayout(this); safe.setBackgroundColor(BG);
        safe.setOnApplyWindowInsetsListener((v,insets)->{
            if(Build.VERSION.SDK_INT<30) { v.setPadding(insets.getSystemWindowInsetLeft(),insets.getSystemWindowInsetTop(),insets.getSystemWindowInsetRight(),insets.getSystemWindowInsetBottom()); return insets; }
            android.graphics.Insets bars=insets.getInsets(WindowInsets.Type.systemBars()|WindowInsets.Type.displayCutout());
            android.graphics.Insets ime=insets.getInsets(WindowInsets.Type.ime());
            v.setPadding(bars.left,bars.top,bars.right,Math.max(bars.bottom,ime.bottom)); return insets;
        });
        LinearLayout shell=column();
        FrameLayout.LayoutParams shellParams=new FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,FrameLayout.LayoutParams.MATCH_PARENT,Gravity.CENTER_HORIZONTAL);
        safe.addView(shell,shellParams);
        LinearLayout header=row(); header.setPadding(dp(22),dp(14),dp(18),dp(10));
        TextView brand=text("▦  넓은 화면",18,TEXT,true);
        header.addView(brand,new LinearLayout.LayoutParams(0,-2,1));
        TextView about=button("도움말",false,()->showAbout()); about.setTextSize(12); about.setMinHeight(dp(48));
        header.addView(about,new LinearLayout.LayoutParams(dp(76),-2)); shell.addView(header);
        scroll=new ScrollView(this); scroll.setFillViewport(true); scroll.setClipToPadding(false);
        body=column(); body.setPadding(dp(22),dp(10),dp(22),dp(24)); scroll.addView(body);
        shell.addView(scroll,new LinearLayout.LayoutParams(-1,0,1));
        navigation=row(); navigation.setPadding(dp(14),dp(10),dp(14),dp(10));
        navigation.setBackgroundColor(BG); shell.addView(navigation,new LinearLayout.LayoutParams(-1,-2));
        setContentView(safe); safe.requestApplyInsets(); render();
    }
    @Override protected void onResume() { super.onResume(); if(body!=null) render(); }
    @Override protected void onPause() { savePlan(); super.onPause(); }
    @Override protected void onSaveInstanceState(Bundle out) { out.putInt("page",page); super.onSaveInstanceState(out); }
    private int dp(float value) { return Math.round(value*getResources().getDisplayMetrics().density); }
    private LinearLayout column() { LinearLayout v=new LinearLayout(this); v.setOrientation(LinearLayout.VERTICAL); return v; }
    private LinearLayout row() { LinearLayout v=new LinearLayout(this); v.setOrientation(LinearLayout.HORIZONTAL); v.setGravity(Gravity.CENTER_VERTICAL); return v; }
    private TextView text(String value,float size,int color,boolean bold) {
        TextView t=new TextView(this); t.setText(value); t.setTextSize(size); t.setTextColor(color);
        t.setFontFeatureSettings("kern"); t.setLineSpacing(dp(3),1); t.setIncludeFontPadding(false);
        if(bold) t.setTypeface(Typeface.create("sans-serif-medium",Typeface.NORMAL)); return t;
    }
    private GradientDrawable shape(int color,int stroke,int radius) {
        GradientDrawable d=new GradientDrawable(); d.setColor(color); d.setCornerRadius(dp(radius));
        if(stroke!=0) d.setStroke(dp(1),stroke); return d;
    }
    private TextView button(String value,boolean primary,Runnable action) {
        TextView t=text(value,14,primary?BG:TEXT,true); t.setGravity(Gravity.CENTER); t.setMinHeight(dp(52));
        t.setPadding(dp(14),dp(12),dp(14),dp(12));
        t.setBackground(new RippleDrawable(ColorStateList.valueOf(0x334D8068),shape(primary?ACCENT:CARD,primary?0:BORDER,14),null));
        t.setClickable(true); t.setFocusable(true); t.setOnClickListener(v->action.run()); return t;
    }
    private void gap(LinearLayout target,int size) { View v=new View(this); target.addView(v,new LinearLayout.LayoutParams(1,dp(size))); }
    private void gap(int size) { gap(body,size); }
    private LinearLayout card() {
        LinearLayout c=column(); c.setPadding(dp(18),dp(18),dp(18),dp(18)); c.setBackground(shape(CARD,0,22));
        body.addView(c,new LinearLayout.LayoutParams(-1,-2)); return c;
    }
    private void add(TextView view) { body.addView(view,new LinearLayout.LayoutParams(-1,-2)); }
    private void title(String eyebrow,String heading,String detail) {
        add(text(eyebrow,11,ACCENT,true)); gap(12); add(text(heading,30,TEXT,true)); gap(10);
        add(text(detail,14,MUTED,false)); gap(24);
    }
    private void changePage(int next) {
        ((InputMethodManager)getSystemService(Context.INPUT_METHOD_SERVICE)).hideSoftInputFromWindow(body.getWindowToken(),0);
        page=next; render(); scroll.scrollTo(0,0);
    }
    private void render() {
        body.removeAllViews(); navigation.removeAllViews();
        String[] names={"설정","미리보기","메모"};
        for(int i=0;i<3;i++) { final int index=i; TextView b=button(names[i],page==i,()->changePage(index));
            b.setSelected(page==i); b.setContentDescription(names[i]+(page==i?", 선택됨":""));
            LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(0,-2,1); if(i>0)p.leftMargin=dp(8); navigation.addView(b,p); }
        if(page==1) renderPreview(); else if(page==2) renderNotes(); else renderSettings();
    }
    private String modelName() {
        return Build.MODEL.toUpperCase(Locale.ROOT).startsWith("SM-M446")?"Galaxy Jump3":Build.MODEL;
    }
    private String currentMetrics() {
        return getResources().getConfiguration().screenWidthDp+"dp  ·  글자 배율 "
            +String.format(Locale.KOREA,"%.2f",getResources().getConfiguration().fontScale);
    }
    private void renderSettings() {
        title(modelName().toUpperCase(Locale.ROOT)+"  /  ANDROID "+Build.VERSION.RELEASE,
            "같은 화면,\n더 많은 공간.","기존 홈 화면을 유지하면서\n화면 확대와 앱 배열을 조절해 보세요.");
        LinearLayout intro=card(); intro.setBackground(shape(0xFF243B32,0,22));
        intro.addView(text("01   먼저 화면 크기부터",11,ACCENT,true)); gap(intro,12);
        intro.addView(text("화면 확대를 한 단계 작게",21,TEXT,true)); gap(intro,9);
        intro.addView(text("디스플레이 설정에서 조절하면 화면에 더 많은 내용을 표시할 수 있어요.",14,0xFFC0D3C7,false)); gap(intro,16);
        intro.addView(button("디스플레이 설정 열기  ↗",true,()->showDisplayGuide())); gap(14);
        LinearLayout status=card(); status.addView(text("현재 앱 화면",11,MUTED,false)); gap(status,9);
        status.addView(text(currentMetrics(),17,TEXT,true)); gap(status,9);
        status.addView(text("설정 후 돌아오면 수치가 갱신됩니다. 분할 화면에서는 앱 영역의 너비예요.",12,MUTED,false)); gap(24);
        add(text("홈과 앱스도 넓게",19,TEXT,true)); gap(12);
        actionCard("02","홈 화면 배열","한 화면에 놓을 아이콘 수 조절",()->showHomeGuide(false)); gap(10);
        actionCard("03","앱스 화면 배열","앱 목록의 열과 행 수 조절",()->showHomeGuide(true)); gap(10);
        actionCard("04","배치 미리보기","홈·앱스의 격자와 아이콘 크기 비교",()->changePage(1)); gap(24);
        LinearLayout extra=card(); extra.addView(text("추가 옵션이 필요하다면",16,TEXT,true)); gap(extra,9);
        extra.addView(text("Good Lock의 Home Up에서 지원하는 격자·아이콘 옵션을 확인할 수 있어요. Jump3의 기기·One UI 버전에 따라 제공되지 않을 수 있습니다.",13,MUTED,false)); gap(extra,14);
        extra.addView(button("Good Lock 지원 확인  ↗",false,()->showGoodLockGuide())); gap(22);
        add(text("이 앱은 설정 바로가기와 배치 계획을 제공합니다. 실제 변경은 휴대폰의 설정 화면에서 선택하세요.",12,MUTED,false));
    }
    private void actionCard(String number,String heading,String detail,Runnable action) {
        LinearLayout c=card(); c.setBackground(new RippleDrawable(ColorStateList.valueOf(0x334D8068),shape(CARD,0,22),null));
        LinearLayout r=row(); TextView num=text(number,13,ACCENT,true); r.addView(num,new LinearLayout.LayoutParams(dp(34),-2));
        LinearLayout labels=column(); labels.addView(text(heading,17,TEXT,true)); gap(labels,6); labels.addView(text(detail,12,MUTED,false));
        r.addView(labels,new LinearLayout.LayoutParams(0,-2,1)); r.addView(text("↗",22,MUTED,false)); c.addView(r);
        c.setFocusable(true); c.setClickable(true); c.setContentDescription(heading+", "+detail); c.setOnClickListener(v->action.run());
    }
    private void showDialog(String heading,String detail,String positive,Runnable action) {
        ScrollView sc=new ScrollView(this); LinearLayout c=column(); c.setPadding(dp(24),dp(12),dp(24),dp(12));
        c.addView(text(detail,15,TEXT,false)); sc.addView(c);
        AlertDialog.Builder builder=new AlertDialog.Builder(this).setTitle(heading).setView(sc)
            .setNegativeButton("닫기",null);
        if(positive!=null) builder.setPositiveButton(positive,(dialog,which)->action.run());
        builder.show();
    }
    private void showDisplayGuide() {
        showDialog("화면을 더 넓게 쓰기",
            "1. 변경 전 화면 확대 단계를 메모 탭에 적어 두세요.\n\n2. 디스플레이 → 화면 확대에서 슬라이더를 한 단계 작게 조절하세요.\n\n3. 글자 크기와 스타일에서 읽기 편한 글자 크기를 고르세요.\n\n설정 이름은 One UI 버전에 따라 다를 수 있습니다. 변경 후 이 앱으로 돌아오면 현재 앱 화면 수치가 갱신됩니다.",
            "디스플레이 열기",()->openWithFallback(new Intent(Settings.ACTION_DISPLAY_SETTINGS)));
    }
    private void showHomeGuide(boolean apps) {
        String area=apps?"앱스":"홈";
        showDialog(area+" 화면 배열",
            "1. 삼성 설정에서 홈 화면을 선택하세요. 또는 홈 화면의 빈 곳을 길게 누른 뒤 설정을 누르세요.\n\n2. "+area+" 화면 배열 메뉴에서 제공되는 배열 중 열·행 수가 더 많은 것을 고르세요.\n\n3. 적용 버튼이 표시되면 눌러 주세요.\n\nOne UI 버전이나 앱스 정렬 방식에 따라 메뉴·배열이 다를 수 있습니다. 메뉴가 없으면 해당 버전에서는 지원하지 않을 수 있어요.\n\n이 앱의 미리보기는 실제 적용 가능한 배열 목록과 다를 수 있습니다.",
            "홈 설정 찾아가기",()->openHomePreferences());
    }
    private boolean tryOpen(Intent intent) {
        try { startActivity(intent); return true; }
        catch(ActivityNotFoundException|SecurityException e) { return false; }
    }
    private void openWithFallback(Intent intent) {
        if(!tryOpen(intent) && !tryOpen(new Intent(Settings.ACTION_SETTINGS)))
            Toast.makeText(this,"설정을 열 수 없어요. 휴대폰의 설정 앱에서 직접 찾아 주세요.",Toast.LENGTH_LONG).show();
    }
    private void openHomePreferences() {
        ResolveInfo home=getPackageManager().resolveActivity(new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME),0);
        String pkg=home!=null && home.activityInfo!=null?home.activityInfo.packageName:null;
        if(pkg!=null && !"android".equals(pkg) && tryOpen(new Intent(Intent.ACTION_APPLICATION_PREFERENCES).setPackage(pkg))) return;
        if(!"com.sec.android.app.launcher".equals(pkg) && tryOpen(new Intent(Intent.ACTION_APPLICATION_PREFERENCES).setPackage("com.sec.android.app.launcher"))) return;
        Toast.makeText(this,"설정에서 '홈 화면'을 선택하세요.",Toast.LENGTH_LONG).show();
        openWithFallback(new Intent(Settings.ACTION_SETTINGS));
    }
    private void showGoodLockGuide() {
        showDialog("Good Lock / Home Up",
            "Good Lock에서 Home Up 모듈이 제공되는지 확인해 보세요. 지원하는 경우 추가 배열·아이콘 옵션을 사용할 수 있습니다.\n\nJump3에서는 기기와 One UI 버전에 따라 앱이나 모듈이 제공되지 않을 수 있어요. 스토어의 호환 여부를 확인하세요.",
            "앱 / 스토어 열기",()->{
                Intent launch=getPackageManager().getLaunchIntentForPackage("com.samsung.android.goodlock");
                if(launch!=null && tryOpen(launch)) return;
                if(tryOpen(new Intent(Intent.ACTION_VIEW,Uri.parse("samsungapps://ProductDetail/com.samsung.android.goodlock")))) return;
                if(!tryOpen(new Intent(Intent.ACTION_VIEW,Uri.parse("https://galaxystore.samsung.com/detail/com.samsung.android.goodlock"))))
                    Toast.makeText(this,"Galaxy Store에서 Good Lock을 검색하세요.",Toast.LENGTH_LONG).show();
            });
    }
    private void renderPreview() {
        title("LAYOUT STUDIO","배치를 먼저 살펴보세요.","개념 미리보기입니다. 선택한 값은 이 앱에만 저장되며, 실제 홈 화면에 적용되지 않아요.");
        LinearLayout toggle=row(); String[] choices={"홈 화면","앱스 화면"};
        for(int i=0;i<2;i++) { boolean isApps=i==1; TextView t=button(choices[i],appsPreview==isApps,()->{
                appsPreview=isApps; savePlan(); render(); });
            t.setSelected(appsPreview==isApps); LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(0,-2,1);
            if(i>0)p.leftMargin=dp(8); toggle.addView(t,p); }
        body.addView(toggle); gap(14);
        LinearLayout c=card(); preview=new ScreenPreview(this,plan); preview.setApps(appsPreview);
        c.addView(preview,new LinearLayout.LayoutParams(-1,dp(350))); gap(c,12);
        planSummary=text("",14,ACCENT,true); planSummary.setGravity(Gravity.CENTER); c.addView(planSummary); updatePreview(); gap(16);
        add(text("빠른 비교",16,TEXT,true)); gap(10); LinearLayout presets=row();
        String[] presetNames={"기본","넓게","촘촘하게"}; for(int i=0;i<3;i++) { final int choice=i;
            TextView b=button(presetNames[i],false,()->{plan.preset(choice);savePlan();render();});
            LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(0,-2,1);if(i>0)p.leftMargin=dp(6);presets.addView(b,p); }
        body.addView(presets); gap(16);
        LinearLayout controls=card();
        counter(controls,"열 수",appsPreview?plan.appsColumns:plan.homeColumns,4,6, value->{
            if(appsPreview)plan.appsColumns=value;else plan.homeColumns=value;updatePreview();}); gap(controls,14);
        counter(controls,"행 수",appsPreview?plan.appsRows:plan.homeRows,5,8,value->{
            if(appsPreview)plan.appsRows=value;else plan.homeRows=value;updatePreview();}); gap(controls,18);
        slider(controls,"아이콘 크기",70,110,plan.iconPercent,"%",v->{plan.iconPercent=v;updatePreview();}); gap(controls,16);
        slider(controls,"좌우 여백",0,24,plan.margin,"dp",v->{plan.margin=v;updatePreview();}); gap(controls,12);
        Switch labels=new Switch(this);labels.setText("아이콘 이름 표시");labels.setTextColor(TEXT);labels.setTextSize(14);labels.setMinHeight(dp(48));
        labels.setChecked(plan.labels);labels.setOnCheckedChangeListener((v,checked)->{plan.labels=checked;updatePreview();});controls.addView(labels);gap(16);
        add(text("실제 배열·아이콘 크기·여백은 삼성 홈이 제공하는 옵션에 따라 달라집니다.",12,MUTED,false));gap(14);
        body.addView(button("실제 "+(appsPreview?"앱스":"홈")+" 배열 설정 찾아가기  ↗",true,()->showHomeGuide(appsPreview)));gap(12);
        body.addView(button("미리보기 초기화",false,()->{plan=new LayoutPlan(5,6,5,6,85,10,true);savePlan();render();}));
    }
    private interface IntChange { void set(int value); }
    private void counter(LinearLayout target,String label,int initial,int min,int max,IntChange action) {
        LinearLayout r=row(); r.addView(text(label,15,TEXT,true),new LinearLayout.LayoutParams(0,-2,1));
        final int[] value={initial}; TextView count=text(String.valueOf(initial),18,ACCENT,true);count.setGravity(Gravity.CENTER);
        TextView minus=button("−",false,()->{if(value[0]>min){value[0]--;count.setText(String.valueOf(value[0]));action.set(value[0]);}});
        minus.setContentDescription(label+" 줄이기");r.addView(minus,new LinearLayout.LayoutParams(dp(48),dp(48)));
        count.setAccessibilityLiveRegion(View.ACCESSIBILITY_LIVE_REGION_POLITE);r.addView(count,new LinearLayout.LayoutParams(dp(44),-2));
        TextView plus=button("+",false,()->{if(value[0]<max){value[0]++;count.setText(String.valueOf(value[0]));action.set(value[0]);}});
        plus.setContentDescription(label+" 늘리기");r.addView(plus,new LinearLayout.LayoutParams(dp(48),dp(48)));target.addView(r);
    }
    private void slider(LinearLayout target,String label,int min,int max,int initial,String unit,IntChange action) {
        LinearLayout r=row();r.addView(text(label,15,TEXT,true),new LinearLayout.LayoutParams(0,-2,1));
        TextView value=text(initial+unit,14,ACCENT,true);r.addView(value);target.addView(r);gap(target,8);
        SeekBar s=new SeekBar(this);s.setMin(min);s.setMax(max);s.setProgress(initial);s.setMinHeight(dp(48));s.setContentDescription(label);
        s.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){
            public void onProgressChanged(SeekBar bar,int progress,boolean user){value.setText(progress+unit);action.set(progress);}
            public void onStartTrackingTouch(SeekBar bar){} public void onStopTrackingTouch(SeekBar bar){savePlan();}
        });target.addView(s,new LinearLayout.LayoutParams(-1,-2));
    }
    private void updatePreview() {
        savePlan(); if(preview==null||planSummary==null)return;
        preview.updateDescription();preview.invalidate(); int cols=appsPreview?plan.appsColumns:plan.homeColumns, rows=appsPreview?plan.appsRows:plan.homeRows;
        planSummary.setText(cols+"열 × "+rows+"행  ·  최대 "+plan.capacity(appsPreview)+"칸");
    }
    private void savePlan() {
        if(prefs==null||plan==null)return;
        prefs.edit().putInt("hc",plan.homeColumns).putInt("hr",plan.homeRows).putInt("ac",plan.appsColumns).putInt("ar",plan.appsRows)
            .putInt("icons",plan.iconPercent).putInt("margin",plan.margin).putBoolean("labels",plan.labels).putBoolean("appsPreview",appsPreview).apply();
    }
    private void renderNotes() {
        title("MY SETUP","원래 설정을 기억해 두세요.","변경 전 화면 확대 단계와 배열을 적어 두면, 같은 설정 메뉴에서 다시 되돌리기 쉬워요.");
        LinearLayout baseline=card(); baseline.addView(text("기록한 화면 정보",13,MUTED,false));gap(baseline,10);
        String captured=prefs.getString("baseline",null);
        baseline.addView(text(captured==null?"아직 기록하지 않았어요.":captured,17,TEXT,true));gap(baseline,10);
        baseline.addView(text("앱 화면 너비와 글자 배율을 기록합니다. 실제 화면 확대 단계·격자 값은 아래에 직접 적어 주세요.",12,MUTED,false));gap(baseline,14);
        baseline.addView(button("현재 화면 정보 기록",false,()->{
            prefs.edit().putString("baseline",currentMetrics()).apply(); render();
            Toast.makeText(this,"현재 앱 화면 정보를 기록했어요.",Toast.LENGTH_SHORT).show();}));gap(18);
        LinearLayout c=card();c.addView(text("내 설정 메모",17,TEXT,true));gap(c,12);
        EditText note=new EditText(this);note.setTextColor(TEXT);note.setHintTextColor(MUTED);note.setTextSize(14);
        note.setGravity(Gravity.TOP);note.setHint("예: 화면 확대 3번째 단계\n홈 4×6, 앱스 5×6\n목표: 화면 확대 한 단계 작게");
        note.setMinLines(5);note.setMaxLines(10);note.setInputType(android.text.InputType.TYPE_CLASS_TEXT|android.text.InputType.TYPE_TEXT_FLAG_MULTI_LINE);
        note.setFilters(new android.text.InputFilter[]{new android.text.InputFilter.LengthFilter(2000)});
        note.setPadding(dp(12),dp(14),dp(12),dp(14));note.setBackground(shape(BG,BORDER,14));note.setText(prefs.getString("note",""));
        note.setContentDescription("변경 전 설정과 목표 메모");c.addView(note,new LinearLayout.LayoutParams(-1,-2));
        note.addTextChangedListener(new android.text.TextWatcher(){
            public void beforeTextChanged(CharSequence s,int start,int count,int after){}
            public void onTextChanged(CharSequence s,int start,int before,int count){prefs.edit().putString("note",s.toString()).apply();}
            public void afterTextChanged(android.text.Editable e){}
        });gap(c,10);c.addView(text("입력한 메모는 이 휴대폰에 자동 저장됩니다.",12,MUTED,false));gap(18);
        body.addView(button("되돌리는 방법",false,()->showDialog("원래 설정으로 되돌리기",
            "디스플레이 → 화면 확대에서 메모한 단계로 돌아가세요. 글자 크기도 변경했다면 원래 크기를 선택하세요.\n\n홈 화면 → 홈 화면 배열 / 앱스 화면 배열에서 메모한 원래 배열을 다시 고르세요. 배열을 바꾼 뒤 아이콘 위치는 직접 정리해야 할 수 있습니다.\n\n이 앱에는 시스템 설정을 자동 복원하는 기능이 없습니다.","디스플레이 열기",()->openWithFallback(new Intent(Settings.ACTION_DISPLAY_SETTINGS)))));gap(16);
        body.addView(button("휴대폰 소프트웨어 정보  ↗",false,()->openWithFallback(new Intent(Settings.ACTION_DEVICE_INFO_SETTINGS))));
    }
    private void showAbout() {
        showDialog("넓은 화면 1.0.0",
            "갤럭시 Jump3를 위한 화면 설정 도우미입니다. 기존 홈 앱을 유지합니다.\n\n• 설정: 디스플레이와 홈 배열 메뉴로 연결\n• 미리보기: 이 앱 안에서 격자·아이콘·여백 비교\n• 메모: 원래 설정을 휴대폰에 저장\n\n루트·접근성·시스템 쓰기 권한을 요청하지 않습니다. 광고·분석 도구·네트워크 권한이 없으며 메모를 외부로 보내지 않습니다. 외부 스토어는 버튼을 누를 때만 열립니다.\n\n앱을 삭제하면 메모와 배치 계획이 삭제됩니다. 휴대폰에서 직접 바꾼 화면 설정은 유지됩니다.\n\n메뉴 안내는 삼성 공식 지원 문서를 참고했습니다. One UI 버전에 따라 제공되는 기능이 다릅니다.",
            "삼성 Jump3 지원",()->tryOpen(new Intent(Intent.ACTION_VIEW,Uri.parse("https://www.samsung.com/sec/support/model/SM-M446KZKAKTC/"))));
    }
}
