package local.quota.widget;

import android.content.Context;
import android.content.SharedPreferences;
import org.json.JSONArray;
import org.json.JSONObject;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URI;
import java.util.Date;
import java.text.SimpleDateFormat;
import java.util.Locale;

public final class Store {
    static SharedPreferences prefs(Context c) { return c.getSharedPreferences("quota", Context.MODE_PRIVATE); }
    static long now() { return System.currentTimeMillis() / 1000; }
    static boolean privateHost(String h) {
        if (h == null || !h.matches("[0-9]{1,3}(\\.[0-9]{1,3}){3}")) return false;
        String[] s = h.split("\\."); int[] b = new int[4];
        for (int i=0; i<4; i++) { b[i] = Integer.parseInt(s[i]); if (b[i] > 255) return false; }
        return b[0]==10 || b[0]==127 || (b[0]==192 && b[1]==168) || (b[0]==172 && b[1]>=16 && b[1]<=31);
    }
    static String validAddress(String text) throws Exception {
        URI u = new URI(text.trim());
        if (!"http".equals(u.getScheme()) || !privateHost(u.getHost()) || u.getPort()<1 || u.getPort()>65535 || u.getUserInfo()!=null || u.getQuery()!=null || u.getFragment()!=null || !(u.getPath().isEmpty() || "/".equals(u.getPath()))) throw new Exception("PC 주소는 http://192.168.0.10:47321 형식의 로컬 IPv4 주소여야 합니다.");
        return "http://"+u.getHost()+":"+u.getPort();
    }
    static JSONObject snapshot(Context c) { try { return new JSONObject(prefs(c).getString("snapshot", "{}")); } catch (Exception e) { return new JSONObject(); } }
    static synchronized String refresh(Context c) {
        SharedPreferences p = prefs(c); String address=p.getString("address", ""), code=p.getString("code", "");
        if (address.isEmpty()) return "PC 연결 미설정";
        HttpURLConnection connection=null;
        try {
            String base=validAddress(address);
            if (!code.matches("[A-Za-z0-9_-]{32}")) throw new Exception("연결 코드를 확인하세요.");
            connection=(HttpURLConnection)new URI(base+"/usage").toURL().openConnection();
            connection.setConnectTimeout(2500); connection.setReadTimeout(2500); connection.setInstanceFollowRedirects(false); connection.setUseCaches(false);
            connection.setRequestProperty("Authorization", "Bearer "+code);
            int status=connection.getResponseCode();
            if (status==401) throw new Exception("연결 코드가 맞지 않습니다.");
            if (status!=200) throw new Exception("PC 응답 오류 · "+status);
            ByteArrayOutputStream bytes=new ByteArrayOutputStream();
            try (InputStream in=connection.getInputStream()) { byte[] buffer=new byte[4096]; int n; while((n=in.read(buffer))!=-1) { if(bytes.size()+n>65536) throw new Exception("PC 응답이 너무 큽니다."); bytes.write(buffer,0,n); } }
            JSONObject data=new JSONObject(bytes.toString("UTF-8"));
            if(data.optInt("schemaVersion")!=1 || !"codex_app_server".equals(data.optString("source")) || data.optJSONObject("codex")==null) throw new Exception("지원하지 않는 PC 응답입니다.");
            if (!address.equals(p.getString("address", "")) || !code.equals(p.getString("code", ""))) return "연결 설정 변경됨";
            p.edit().putString("snapshot",data.toString()).putLong("fetchedAt",now()).remove("error").apply();
            return "연결됨";
        } catch (Exception e) {
            String message=e.getMessage();
            if(message==null || !(message.startsWith("연결") || message.startsWith("PC") || message.startsWith("지원"))) message="PC 연결 안 됨 · 같은 Wi-Fi와 방화벽을 확인하세요.";
            p.edit().putString("error",message).apply(); return message;
        } finally { if(connection!=null) connection.disconnect(); }
    }
    static JSONObject manual(Context c) {
        if(prefs(c).getBoolean("followPc",true)) return snapshot(c).optJSONObject("chatgpt");
        try { return new JSONObject(prefs(c).getString("manual","{}")); } catch(Exception e){ return null; }
    }
    static JSONObject firstBucket(Context c) {
        JSONObject codex=snapshot(c).optJSONObject("codex"); JSONArray buckets=codex==null?null:codex.optJSONArray("limits");
        if(buckets==null || buckets.length()==0) return null;
        for(int i=0;i<buckets.length();i++){JSONObject b=buckets.optJSONObject(i);if(b!=null && "codex".equals(b.optString("id"))) return b;}
        return buckets.optJSONObject(0);
    }
    static String percent(JSONObject q) {
        if(q==null || q.isNull("remainingPercent")) return "조회 불가";
        double n=q.optDouble("remainingPercent",Double.NaN); if(Double.isNaN(n) || Double.isInfinite(n)) return "조회 불가";
        return String.format(Locale.getDefault(),"%.0f%% 남음",Math.max(0,Math.min(100,n)));
    }
    static String reset(JSONObject q) {
        if(q==null || q.isNull("resetsAt")) return "초기화 시각 제공 안 됨";
        long t=q.optLong("resetsAt"), seconds=t-now(); if(seconds<=0) return "초기화 시각 경과 · 확인 필요";
        String remaining=seconds>=86400?seconds/86400+"일 "+seconds%86400/3600+"시간":seconds>=3600?seconds/3600+"시간 "+seconds%3600/60+"분":Math.max(1,seconds/60)+"분";
        return remaining+" 후 초기화";
    }
    static String stamp(long seconds) { return new SimpleDateFormat("M/d HH:mm",Locale.getDefault()).format(new Date(seconds*1000)); }
    static String status(Context c) {
        JSONObject codex=snapshot(c).optJSONObject("codex"); long captured=codex==null?0:codex.optLong("capturedAt");
        if(captured<=0) return prefs(c).getString("error","자동 조회 연결 필요");
        boolean stale=now()-captured>180 || !"live".equals(snapshot(c).optString("status")) || prefs(c).contains("error");
        return (stale?"마지막 조회값":"연결됨")+" · "+stamp(captured)+(prefs(c).contains("error")?"\n"+prefs(c).getString("error",""):"");
    }
    static String manualText(Context c) {
        JSONObject m=manual(c); if(m==null || m.isNull("remaining") || !m.has("remaining")) return "ChatGPT · 수동 기록 미설정";
        String s="ChatGPT · "+m.optInt("remaining")+"회 남음 (수동)";
        if(m.has("resetsAt") && !m.isNull("resetsAt") && m.optLong("resetsAt")<=now()) s+="\n초기화 시각 경과 · 확인 필요";
        return s;
    }
}
