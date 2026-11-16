package local.quota.widget;
import android.content.Context;
import android.content.SharedPreferences;
import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.atomic.AtomicInteger;
import org.json.JSONObject;

public class StoreTest {
    static class Memory implements SharedPreferences,SharedPreferences.Editor {
        final Map<String,Object> data=new HashMap<>();
        public String getString(String k,String f){return (String)data.getOrDefault(k,f);}
        public boolean getBoolean(String k,boolean f){return (Boolean)data.getOrDefault(k,f);}
        public long getLong(String k,long f){return (Long)data.getOrDefault(k,f);}
        public boolean contains(String k){return data.containsKey(k);}
        public Editor edit(){return this;}
        public Editor putString(String k,String v){data.put(k,v);return this;}
        public Editor putBoolean(String k,boolean v){data.put(k,v);return this;}
        public Editor putLong(String k,long v){data.put(k,v);return this;}
        public Editor remove(String k){data.remove(k);return this;}
        public void apply(){}
    }
    static int checks;
    static void check(boolean result,String name){if(!result)throw new AssertionError(name);checks++;}
    public static void main(String[] args) throws Exception {
        final Memory memory=new Memory(); Context context=new Context(){public SharedPreferences getSharedPreferences(String n,int m){return memory;}};
        check(Store.privateHost("192.168.1.8")&&!Store.privateHost("8.8.8.8")&&!Store.privateHost("192.168.300.8"),"private addresses only");
        check(Store.validAddress("http://192.168.1.8:47321/").equals("http://192.168.1.8:47321"),"normalize address");
        boolean rejected=false;try{Store.validAddress("http://x:y@192.168.1.8:47321");}catch(Exception e){rejected=true;}check(rejected,"reject credentials in URL");
        check(Store.percent(new JSONObject("{\"remainingPercent\":null}")).equals("조회 불가"),"missing stays unknown");
        check(Store.percent(new JSONObject("{\"remainingPercent\":150}")).startsWith("100%"),"clamp percent");
        final String token="12345678901234567890123456789012";
        final AtomicInteger responseMode=new AtomicInteger(); final AtomicInteger authOk=new AtomicInteger();
        HttpServer server=HttpServer.create(new InetSocketAddress("127.0.0.1",0),0);
        server.createContext("/usage",exchange->{
            if(("Bearer "+token).equals(exchange.getRequestHeaders().getFirst("Authorization")))authOk.incrementAndGet();
            int status=responseMode.get()==1?401:200;
            String payload=responseMode.get()==2?"{\"schemaVersion\":9}":"{\"schemaVersion\":1,\"source\":\"codex_app_server\",\"status\":\"live\",\"codex\":{\"capturedAt\":"+Store.now()+",\"limits\":[{\"id\":\"codex\",\"name\":\"codex\",\"primary\":{\"remainingPercent\":87}}]},\"chatgpt\":{\"remaining\":5}}";
            byte[] bytes=payload.getBytes(StandardCharsets.UTF_8);exchange.sendResponseHeaders(status,bytes.length);exchange.getResponseBody().write(bytes);exchange.close();
        }); server.start();
        try {
            memory.edit().putString("address","http://127.0.0.1:"+server.getAddress().getPort()).putString("code",token).apply();
            check(Store.refresh(context).equals("연결됨")&&authOk.get()==1,"authenticated HTTP refresh");
            check(Store.firstBucket(context).getJSONObject("primary").getInt("remainingPercent")==87,"parse shared snapshot");
            check(Store.status(context).startsWith("연결됨"),"fresh timestamp");
            String saved=memory.getString("snapshot","");responseMode.set(1);Store.refresh(context);
            check(memory.getString("snapshot","").equals(saved)&&memory.contains("error"),"401 preserves cache and marks failure");
            responseMode.set(2);Store.refresh(context);check(memory.getString("snapshot","").equals(saved),"invalid response preserves cache");
            JSONObject old=new JSONObject(saved);old.getJSONObject("codex").put("capturedAt",Store.now()-400);memory.edit().putString("snapshot",old.toString()).remove("error").apply();check(Store.status(context).startsWith("마지막 조회값"),"stale timestamp");
            check(Store.manual(context).getInt("remaining")==5,"follow PC manual record");
            memory.edit().putString("manual","{\"remaining\":10}").putBoolean("followPc",false).apply();check(Store.manual(context).getInt("remaining")==10,"phone manual override");
            check(Store.reset(new JSONObject("{\"resetsAt\":0}")).contains("확인 필요"),"expired reset requires confirmation");
        } finally { server.stop(0); }
        System.out.println("PASS: "+checks+" Android protocol/cache checks (JVM; launcher UI not tested)");
    }
}
