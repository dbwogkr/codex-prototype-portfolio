using System;
using System.Collections.Generic;
using System.Collections.Concurrent;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using Forms = System.Windows.Forms;

namespace QuotaWidget {
    public static class Json {
        public static object Get(object value, string key) { var d = value as Dictionary<string, object>; object x; return d != null && d.TryGetValue(key, out x) ? x : null; }
        public static string Str(object v) { return v == null ? null : Convert.ToString(v, CultureInfo.InvariantCulture); }
        public static double? Num(object v) { double n; return v != null && double.TryParse(Str(v), NumberStyles.Float, CultureInfo.InvariantCulture, out n) && !double.IsNaN(n) && !double.IsInfinity(n) ? (double?)n : null; }
        public static string Encode(object v) { return new JavaScriptSerializer().Serialize(v); }
        public static object Decode(string v) { return new JavaScriptSerializer().DeserializeObject(v); }
    }
    public class WindowQuota {
        public string label { get; set; }
        public double? remainingPercent { get; set; }
        public double? windowDurationMins { get; set; }
        public long? resetsAt { get; set; }
    }
    public class QuotaBucket {
        public string id { get; set; }
        public string name { get; set; }
        public WindowQuota primary { get; set; }
        public WindowQuota secondary { get; set; }
    }
    public class CodexData {
        public string plan { get; set; }
        public List<QuotaBucket> limits { get; set; }
        public long? capturedAt { get; set; }
    }
    public class ManualData {
        public string name { get; set; }
        public int? remaining { get; set; }
        public int? total { get; set; }
        public long? resetsAt { get; set; }
        public long? recordedAt { get; set; }
        public string source { get; set; }
    }
    public class Snapshot {
        public int schemaVersion { get; set; }
        public string source { get; set; }
        public string status { get; set; }
        public CodexData codex { get; set; }
        public ManualData chatgpt { get; set; }
    }
    public class Settings {
        public bool topmost { get; set; }
        public double left { get; set; }
        public double top { get; set; }
        public string codexPath { get; set; }
        public string pairingToken { get; set; }
        public bool shareEnabled { get; set; }
        public ManualData manual { get; set; }
        public Settings() { topmost = true; left = -1; top = -1; }
    }
    public static class Model {
        public static long Now() { return (long)(DateTime.UtcNow - new DateTime(1970, 1, 1)).TotalSeconds; }
        public static DateTime Local(long n) { return new DateTime(1970, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddSeconds(n).ToLocalTime(); }
        public static string Duration(double? n) {
            if (!n.HasValue) return "사용 한도";
            if (n == 10080) return "주간 한도";
            if (n.Value % 60 == 0) return (n.Value / 60).ToString("0") + "시간 한도";
            return n.Value.ToString("0") + "분 한도";
        }
        public static WindowQuota ParseWindow(object w) {
            if (w == null) return null;
            var used = Json.Num(Json.Get(w, "usedPercent")); var duration = Json.Num(Json.Get(w, "windowDurationMins")); var reset = Json.Num(Json.Get(w, "resetsAt"));
            return new WindowQuota { label = Duration(duration), remainingPercent = used.HasValue ? Math.Max(0, Math.Min(100, 100 - used.Value)) : (double?)null, windowDurationMins = duration, resetsAt = reset.HasValue ? (long?)reset.Value : null };
        }
        public static CodexData ParseLimits(object r) {
            var result = new CodexData { limits = new List<QuotaBucket>(), capturedAt = Now() };
            var map = Json.Get(r, "rateLimitsByLimitId") as Dictionary<string, object>;
            var list = new List<KeyValuePair<string, object>>();
            if (map != null && map.Count > 0) list.AddRange(map);
            else { var one = Json.Get(r, "rateLimits"); if (one != null) list.Add(new KeyValuePair<string, object>(Json.Str(Json.Get(one, "limitId")) ?? "codex", one)); }
            foreach (var entry in list) {
                var w = entry.Value; result.plan = result.plan ?? Json.Str(Json.Get(w, "planType"));
                result.limits.Add(new QuotaBucket { id = entry.Key, name = Json.Str(Json.Get(w, "limitName")) ?? entry.Key, primary = ParseWindow(Json.Get(w, "primary")), secondary = ParseWindow(Json.Get(w, "secondary")) });
            }
            result.plan = result.plan ?? Json.Str(Json.Get(Json.Get(r, "rateLimits"), "planType"));
            return result;
        }
        public static string ResetText(long? reset) {
            if (!reset.HasValue) return "초기화 시각 제공 안 됨";
            long seconds = reset.Value - Now();
            if (seconds <= 0) return "초기화 시각 경과 · 다시 확인 필요";
            var span = TimeSpan.FromSeconds(seconds);
            var countdown = span.TotalDays >= 1 ? ((int)span.TotalDays) + "일 " + span.Hours + "시간" : span.TotalHours >= 1 ? ((int)span.TotalHours) + "시간 " + span.Minutes + "분" : Math.Max(1, span.Minutes) + "분";
            return countdown + " 후 초기화 · " + Local(reset.Value).ToString("M/d HH:mm");
        }
    }
    public sealed class Rpc : IDisposable {
        Process process; Task reader; int nextId; readonly SemaphoreSlim gate = new SemaphoreSlim(1, 1);
        readonly ConcurrentDictionary<int, TaskCompletionSource<object>> pending = new ConcurrentDictionary<int, TaskCompletionSource<object>>();
        public readonly string executable;
        public Rpc(string exe) { executable = exe; }
        public static string Find(string custom) {
            if (!string.IsNullOrWhiteSpace(custom) && File.Exists(custom)) return custom;
            foreach (var dir in (Environment.GetEnvironmentVariable("PATH") ?? "").Split(';')) { try { string p = Path.Combine(dir.Trim('"'), "codex.exe"); if (File.Exists(p)) return p; } catch { } }
            string bin = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "OpenAI", "Codex", "bin");
            if (Directory.Exists(bin)) return Directory.GetFiles(bin, "codex.exe", SearchOption.AllDirectories).OrderByDescending(File.GetLastWriteTimeUtc).FirstOrDefault();
            return null;
        }
        async Task Ensure() {
            await gate.WaitAsync();
            try {
                if (process != null && !process.HasExited) return;
                if (string.IsNullOrEmpty(executable)) throw new InvalidOperationException("Codex 실행 파일을 찾지 못했습니다. 설정에서 선택하세요.");
                var info = new ProcessStartInfo(executable, "app-server --stdio") { UseShellExecute = false, CreateNoWindow = true, RedirectStandardInput = true, RedirectStandardOutput = true, RedirectStandardError = true, StandardOutputEncoding = Encoding.UTF8, StandardErrorEncoding = Encoding.UTF8 };
                process = Process.Start(info); process.ErrorDataReceived += delegate { }; process.BeginErrorReadLine();
                Process active = process;
                reader = Task.Run(async delegate {
                    try {
                        string line;
                        while ((line = await active.StandardOutput.ReadLineAsync()) != null) {
                            try { var m = Json.Decode(line); var id = Json.Num(Json.Get(m, "id")); TaskCompletionSource<object> completion;
                                if (id.HasValue && pending.TryRemove((int)id.Value, out completion)) {
                                    if (Json.Get(m, "error") != null) completion.TrySetException(new InvalidOperationException("사용량 조회에 실패했습니다. 로그인 상태와 네트워크를 확인하세요."));
                                    else completion.TrySetResult(Json.Get(m, "result"));
                                }
                            } catch { }
                        }
                    } catch { }
                    finally { foreach (var item in pending.ToArray()) { TaskCompletionSource<object> c; if (pending.TryRemove(item.Key, out c)) c.TrySetException(new IOException("Codex 연결이 종료되었습니다.")); } }
                });
                await Send("initialize", new { clientInfo = new { name = "quota_widget", title = "Quota Widget", version = "1.0.0" } });
                process.StandardInput.WriteLine(Json.Encode(new { method = "initialized", @params = new { } })); process.StandardInput.Flush();
            } catch { if (process != null) { try { process.Kill(); } catch { } process = null; } throw; }
            finally { gate.Release(); }
        }
        async Task<object> Send(string method, object parameters) {
            int id = Interlocked.Increment(ref nextId); var completion = new TaskCompletionSource<object>(); pending[id] = completion;
            try {
                process.StandardInput.WriteLine(Json.Encode(new { id = id, method = method, @params = parameters })); process.StandardInput.Flush();
                if (await Task.WhenAny(completion.Task, Task.Delay(18000)) != completion.Task) { TaskCompletionSource<object> ignored; pending.TryRemove(id, out ignored); throw new TimeoutException("조회 시간이 초과됐습니다. 연결을 확인하고 새로고침하세요."); }
                return await completion.Task;
            } catch { TaskCompletionSource<object> ignored; pending.TryRemove(id, out ignored); throw; }
        }
        public async Task<object> Call(string method, object parameters) { await Ensure(); return await Send(method, parameters); }
        public void Dispose() { if (process != null) { try { process.StandardInput.Close(); if (!process.WaitForExit(500)) process.Kill(); process.Dispose(); } catch { } process = null; } }
    }
    public sealed class Bridge : IDisposable {
        TcpListener listener; readonly string token; readonly Func<Snapshot> snapshot; CancellationTokenSource cancel = new CancellationTokenSource();
        public const int Port = 47321;
        public static bool Private(IPAddress ip) { var b = ip.MapToIPv4().GetAddressBytes(); return ip.AddressFamily == AddressFamily.InterNetwork && (b[0] == 10 || b[0] == 127 || (b[0] == 192 && b[1] == 168) || (b[0] == 172 && b[1] >= 16 && b[1] <= 31)); }
        public static string[] Addresses() { return NetworkInterface.GetAllNetworkInterfaces().Where(n => n.OperationalStatus == OperationalStatus.Up).SelectMany(n => n.GetIPProperties().UnicastAddresses).Select(a => a.Address).Where(a => Private(a) && !IPAddress.IsLoopback(a)).Select(a => "http://" + a + ":" + Port).Distinct().ToArray(); }
        public static string NewToken() { var b = new byte[24]; using (var rng = RandomNumberGenerator.Create()) rng.GetBytes(b); return Convert.ToBase64String(b).TrimEnd('=').Replace('+', '-').Replace('/', '_'); }
        public Bridge(string code, Func<Snapshot> state) { token = code; snapshot = state; }
        public void Start() { listener = new TcpListener(IPAddress.Any, Port); listener.Start(8); Task.Run(async delegate { while (!cancel.IsCancellationRequested) { try { var client = await listener.AcceptTcpClientAsync(); Task.Run(() => Handle(client)); } catch { if (cancel.IsCancellationRequested) break; } } }); }
        void Handle(TcpClient client) {
            using (client) {
                try {
                    if (!Private(((IPEndPoint)client.Client.RemoteEndPoint).Address)) return;
                    client.ReceiveTimeout = 3000; client.SendTimeout = 3000;
                    var stream = client.GetStream(); var text = new StringBuilder(); var clock = Stopwatch.StartNew();
                    while (text.Length < 8192) { if (clock.ElapsedMilliseconds > 5000) return; int b = stream.ReadByte(); if (b < 0) return; text.Append((char)b); if (text.Length >= 4 && text.ToString(text.Length - 4, 4) == "\r\n\r\n") break; }
                    if (!text.ToString().EndsWith("\r\n\r\n", StringComparison.Ordinal)) return;
                    string[] lines = text.ToString().Split(new[] { "\r\n" }, StringSplitOptions.None);
                    var request = lines[0].Split(' '); string auth = lines.Skip(1).FirstOrDefault(l => l.StartsWith("Authorization:", StringComparison.OrdinalIgnoreCase));
                    string supplied = auth == null ? "" : auth.Substring(auth.IndexOf(':') + 1).Trim(); string expected = "Bearer " + token;
                    int diff = supplied.Length ^ expected.Length; for (int i = 0; i < expected.Length; i++) diff |= expected[i] ^ (i < supplied.Length ? supplied[i] : 0);
                    int code = diff != 0 ? 401 : request.Length != 3 || request[0] != "GET" || request[1] != "/usage" ? 404 : 200;
                    string body = code == 200 ? Json.Encode(snapshot()) : Json.Encode(new { error = code == 401 ? "Unauthorized" : "Not found" });
                    byte[] bytes = Encoding.UTF8.GetBytes(body); string header = "HTTP/1.1 " + code + (code == 200 ? " OK" : code == 401 ? " Unauthorized" : " Not Found") + "\r\nContent-Type: application/json; charset=utf-8\r\nCache-Control: no-store\r\nX-Content-Type-Options: nosniff\r\nConnection: close\r\nContent-Length: " + bytes.Length + "\r\n\r\n";
                    byte[] h = Encoding.ASCII.GetBytes(header); stream.Write(h, 0, h.Length); stream.Write(bytes, 0, bytes.Length);
                } catch { }
            }
        }
        public void Dispose() { cancel.Cancel(); if (listener != null) listener.Stop(); }
    }
    public class Widget : Window {
        static readonly Brush Bg = Brush("#101820"), Card = Brush("#19252F"), Accent = Brush("#7BE4CB"), Muted = Brush("#94A7B6"), Ink = Brush("#F4F8FA");
        readonly string dataDir; Settings settings; Rpc rpc; Bridge bridge; Snapshot state; bool refreshing; bool compact; bool shuttingDown; bool preview;
        StackPanel body; TextBlock status, manualCount, manualDetails; StackPanel quotaCards; Border manualCard; Forms.NotifyIcon tray; DispatcherTimer timer;
        public static Brush Brush(string hex) { return (Brush)new BrushConverter().ConvertFromString(hex); }
        public static TextBlock Text(string value, double size, Brush color) { return new TextBlock { Text = value, FontSize = size, Foreground = color, TextWrapping = TextWrapping.Wrap }; }
        public Widget(string folder, bool isPreview) {
            preview = isPreview; dataDir = folder; Directory.CreateDirectory(dataDir);
            try { settings = new JavaScriptSerializer().Deserialize<Settings>(File.ReadAllText(Path.Combine(dataDir, "settings.json"))); } catch { settings = new Settings(); }
            try { state = new JavaScriptSerializer().Deserialize<Snapshot>(File.ReadAllText(Path.Combine(dataDir, "snapshot.json"))); } catch { state = null; }
            state = state ?? new Snapshot { schemaVersion = 1, source = "codex_app_server", status = "unavailable", codex = new CodexData { limits = new List<QuotaBucket>() } };
            state.chatgpt = settings.manual; if (state.codex == null) state.codex = new CodexData { limits = new List<QuotaBucket>() }; state.codex.limits = state.codex.limits ?? new List<QuotaBucket>();
            state.status = state.codex.capturedAt.HasValue ? "stale" : "unavailable";
            Title = "Quota · ChatGPT / Codex 사용량"; Width = 380; SizeToContent = SizeToContent.Height; WindowStyle = WindowStyle.None; ResizeMode = ResizeMode.NoResize; AllowsTransparency = true; Background = Brushes.Transparent; Topmost = settings.topmost; FontFamily = new FontFamily("Malgun Gothic");
            Left = settings.left >= 0 ? Math.Min(settings.left, SystemParameters.VirtualScreenWidth - Width) : SystemParameters.WorkArea.Right - Width - 24;
            Top = settings.top >= 0 ? Math.Min(settings.top, SystemParameters.WorkArea.Bottom - 160) : SystemParameters.WorkArea.Top + 42;
            var outer = new Border { Background = Bg, CornerRadius = new CornerRadius(22), BorderBrush = Brush("#33434E"), BorderThickness = new Thickness(1), Padding = new Thickness(22) };
            body = new StackPanel(); outer.Child = body; Content = outer;
            var header = new DockPanel { Margin = new Thickness(0, 0, 0, 18) };
            var close = Button("×", delegate { Close(); }); DockPanel.SetDock(close, Dock.Right); header.Children.Add(close);
            var hide = Button("—", delegate { Hide(); }); DockPanel.SetDock(hide, Dock.Right); header.Children.Add(hide);
            var collapse = Button("↕", delegate { compact = !compact; manualCard.Visibility = compact ? Visibility.Collapsed : Visibility.Visible; }); DockPanel.SetDock(collapse, Dock.Right); header.Children.Add(collapse);
            var heading = new StackPanel(); heading.Children.Add(Text("QUOTA", 12, Accent)); heading.Children.Add(Text("내 AI 사용량", 22, Ink)); header.Children.Add(heading); header.MouseLeftButtonDown += delegate(object s, MouseButtonEventArgs e) { if (e.OriginalSource is TextBlock || e.OriginalSource == header) { DragMove(); Save(); } }; body.Children.Add(header);
            quotaCards = new StackPanel(); body.Children.Add(quotaCards);
            manualCard = new Border { Background = Card, CornerRadius = new CornerRadius(14), Padding = new Thickness(16), Margin = new Thickness(0, 0, 0, 14) };
            var m = new StackPanel(); manualCard.Child = m; var mh = new DockPanel(); var edit = Button("설정", delegate { ManualDialog(); }); DockPanel.SetDock(edit, Dock.Right); mh.Children.Add(edit); mh.Children.Add(Text("CHATGPT · 수동 기록", 11, Muted)); m.Children.Add(mh);
            manualCount = Text("--", 30, Ink); manualCount.Margin = new Thickness(0, 8, 0, 6); m.Children.Add(manualCount);
            manualDetails = Text("", 11, Muted); m.Children.Add(manualDetails);
            var action = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(0, 12, 0, 0) };
            action.Children.Add(Button("1회 사용 기록", delegate { if (settings.manual != null && settings.manual.remaining.HasValue) { settings.manual.remaining = Math.Max(0, settings.manual.remaining.Value - 1); settings.manual.recordedAt = Model.Now(); state.chatgpt = settings.manual; Save(); Render(); } else ManualDialog(); }));
            action.Children.Add(Button("ChatGPT 열기 ↗", delegate { OpenUrl("https://chatgpt.com/"); })); m.Children.Add(action); body.Children.Add(manualCard);
            status = Text("연결 확인 중…", 10, Muted); body.Children.Add(status);
            var controls = new WrapPanel { Margin = new Thickness(0, 12, 0, 0) }; controls.Children.Add(Button("새로고침", async delegate { await Refresh(); })); controls.Children.Add(Button("로그인", async delegate { await Login(); })); controls.Children.Add(Button("휴대폰 연결", delegate { PairDialog(); })); controls.Children.Add(Button("설정", delegate { AppSettings(); })); body.Children.Add(controls);
            Render();
            if (!preview) {
                tray = new Forms.NotifyIcon { Icon = System.Drawing.SystemIcons.Information, Text = "Quota · AI 사용량", Visible = true };
                tray.DoubleClick += delegate { Dispatcher.Invoke(delegate { Show(); Activate(); }); };
                var menu = new Forms.ContextMenuStrip(); menu.Items.Add("위젯 열기", null, delegate { Dispatcher.Invoke(delegate { Show(); Activate(); }); }); menu.Items.Add("새로고침", null, delegate { Dispatcher.Invoke(async delegate { await Refresh(); }); }); menu.Items.Add("종료", null, delegate { Dispatcher.Invoke(delegate { Close(); }); }); tray.ContextMenuStrip = menu;
                rpc = new Rpc(Rpc.Find(settings.codexPath));
                if (settings.shareEnabled) StartBridge();
                timer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(30) }; int ticks = 0; timer.Tick += async delegate { Render(); if (++ticks % 2 == 0) await Refresh(); }; timer.Start();
                Loaded += async delegate { await Refresh(); };
            }
            Closing += delegate { shuttingDown = true; Save(); if (timer != null) timer.Stop(); if (tray != null) tray.Dispose(); if (rpc != null) rpc.Dispose(); if (bridge != null) bridge.Dispose(); };
        }
        Button Button(string text, RoutedEventHandler action) {
            var b = new Button { Content = text, Padding = new Thickness(9, 6, 9, 6), Margin = new Thickness(0, 0, 5, 0), Background = Brush("#263744"), Foreground = Ink, BorderThickness = new Thickness(0), FontSize = 11, Cursor = Cursors.Hand };
            b.Click += action; return b;
        }
        void Save() {
            try { settings.left = Left; settings.top = Top; settings.topmost = Topmost; settings.manual = state.chatgpt; File.WriteAllText(Path.Combine(dataDir, "settings.json"), Json.Encode(settings), Encoding.UTF8); File.WriteAllText(Path.Combine(dataDir, "snapshot.json"), Json.Encode(state), Encoding.UTF8); } catch { }
        }
        public Snapshot BridgeState() {
            var copy = new JavaScriptSerializer().Deserialize<Snapshot>(Json.Encode(state));
            if (copy.codex.capturedAt.HasValue && Model.Now() - copy.codex.capturedAt.Value > 180) copy.status = "stale";
            return copy;
        }
        void Render() {
            quotaCards.Children.Clear();
            var buckets = state.codex.limits;
            if (buckets.Count == 0) {
                var card = new Border { Background = Card, CornerRadius = new CornerRadius(14), Padding = new Thickness(16), Margin = new Thickness(0, 0, 0, 14) };
                var s = new StackPanel(); s.Children.Add(Text("CODEX · 자동 조회", 11, Accent)); s.Children.Add(Text("조회 대기", 30, Ink)); s.Children.Add(Text("기존 Codex 로그인으로 연결합니다.\n조회하지 못한 값은 표시하지 않습니다.", 11, Muted)); card.Child = s; quotaCards.Children.Add(card);
            }
            foreach (var bucket in buckets) {
                var card = new Border { Background = Card, CornerRadius = new CornerRadius(14), Padding = new Thickness(16), Margin = new Thickness(0, 0, 0, 14) }; var s = new StackPanel(); card.Child = s;
                s.Children.Add(Text("CODEX · " + (state.codex.plan ?? "자동 조회").ToUpperInvariant() + (buckets.Count > 1 ? " · " + bucket.name : ""), 11, Accent));
                AddWindow(s, bucket.primary); AddWindow(s, bucket.secondary); if (bucket.primary == null && bucket.secondary == null) s.Children.Add(Text("한도 정보 제공 안 됨", 16, Ink)); quotaCards.Children.Add(card);
            }
            var manual = state.chatgpt;
            manualCount.Text = manual != null && manual.remaining.HasValue ? manual.remaining + "회 남음" : "미설정";
            manualDetails.Text = manual != null && manual.remaining.HasValue ? (manual.name ?? "ChatGPT") + (manual.total.HasValue ? " · 설정 한도 " + manual.total + "회" : "") + "\n기록 " + Model.Local(manual.recordedAt ?? Model.Now()).ToString("M/d HH:mm") + (manual.resetsAt.HasValue ? "\n" + Model.ResetText(manual.resetsAt) : "") : "일반 대화의 공개 잔여량 조회 방법을 확인하지 못했습니다.\n직접 확인한 수치를 설정해 기록하세요.";
            if (!refreshing) {
                bool old = !state.codex.capturedAt.HasValue || Model.Now() - state.codex.capturedAt.Value > 180 || state.status != "live";
                status.Text = state.codex.capturedAt.HasValue ? (old ? "● 마지막 조회값 · " : "● 연결됨 · ") + Model.Local(state.codex.capturedAt.Value).ToString("HH:mm:ss") + " · 1분마다 갱신" : "● 자동 조회 연결 필요";
                status.Foreground = old ? Brush("#E8BE7A") : Accent;
            }
        }
        void AddWindow(StackPanel parent, WindowQuota q) {
            if (q == null) return;
            var line = new DockPanel { Margin = new Thickness(0, 12, 0, 5) }; var pct = Text(q.remainingPercent.HasValue ? q.remainingPercent.Value.ToString("0.#") + "% 남음" : "조회 불가", 22, Ink); DockPanel.SetDock(pct, Dock.Right); line.Children.Add(pct); line.Children.Add(Text(q.label, 12, Muted)); parent.Children.Add(line);
            var p = new ProgressBar { Minimum = 0, Maximum = 100, Value = q.remainingPercent ?? 0, Height = 5, Foreground = q.remainingPercent <= 15 ? Brush("#F2AA87") : Accent, Background = Brush("#30424E"), BorderThickness = new Thickness(0) }; parent.Children.Add(p);
            var reset = Text(Model.ResetText(q.resetsAt), 10, Muted); reset.Margin = new Thickness(0, 7, 0, 0); parent.Children.Add(reset);
        }
        async Task Refresh() {
            if (refreshing || shuttingDown || rpc == null) return;
            refreshing = true; status.Text = "● 사용량 조회 중…";
            try { var response = await rpc.Call("account/rateLimits/read", null); state.codex = Model.ParseLimits(response); state.status = state.codex.limits.Count > 0 ? "live" : "unavailable"; Save(); }
            catch (Exception ex) { state.status = "stale"; status.Text = ex.Message; rpc.Dispose(); rpc = new Rpc(Rpc.Find(settings.codexPath)); }
            finally { refreshing = false; Render(); if (state.status != "live") status.Text += " · 로그인 / 네트워크 확인"; }
        }
        async Task Login() {
            try { var result = await rpc.Call("account/login/start", new { type = "chatgpt" }); string url = Json.Str(Json.Get(result, "authUrl")); Uri uri;
                if (Uri.TryCreate(url, UriKind.Absolute, out uri) && uri.Scheme == "https" && (uri.Host == "auth.openai.com" || uri.Host == "chatgpt.com" || uri.Host.EndsWith(".openai.com", StringComparison.OrdinalIgnoreCase))) { OpenUrl(url); status.Text = "브라우저에서 로그인 후 새로고침하세요."; }
                else MessageBox.Show(this, "로그인 주소를 받지 못했습니다. Codex 앱에서 로그인 후 새로고침하세요.");
            } catch (Exception ex) { MessageBox.Show(this, ex.Message); }
        }
        public static void OpenUrl(string url) { try { Process.Start(new ProcessStartInfo(url) { UseShellExecute = true }); } catch { } }
        Window Dialog(string title, StackPanel panel) { return new Window { Title = title, Width = 430, SizeToContent = SizeToContent.Height, WindowStartupLocation = WindowStartupLocation.CenterOwner, Owner = this, Background = Bg, Foreground = Ink, FontFamily = FontFamily, ResizeMode = ResizeMode.NoResize, Content = new Border { Padding = new Thickness(24), Child = panel } }; }
        TextBox Field(StackPanel panel, string label, string value) { panel.Children.Add(Text(label, 12, Muted)); var field = new TextBox { Text = value ?? "", Margin = new Thickness(0, 6, 0, 14), Padding = new Thickness(9), Background = Card, Foreground = Ink, BorderBrush = Brush("#3C5261") }; panel.Children.Add(field); return field; }
        void ManualDialog() {
            var p = new StackPanel(); p.Children.Add(Text("ChatGPT 사용량 기록", 22, Ink)); p.Children.Add(Text("ChatGPT에서 확인한 수치를 입력하세요. 자동 조회값이 아닙니다.", 11, Muted)); var m = state.chatgpt;
            var name = Field(p, "모델 / 한도 이름", m == null ? "ChatGPT" : m.name); var left = Field(p, "남은 횟수", m == null ? "" : Json.Str(m.remaining)); var total = Field(p, "전체 한도 (선택)", m == null ? "" : Json.Str(m.total)); var reset = Field(p, "초기화 시각 (선택, yyyy-MM-dd HH:mm)", m == null || !m.resetsAt.HasValue ? "" : Model.Local(m.resetsAt.Value).ToString("yyyy-MM-dd HH:mm")); var error = Text("", 11, Brush("#F2AA87")); p.Children.Add(error); var d = Dialog("ChatGPT 기록", p);
            var buttons = new WrapPanel(); buttons.Children.Add(Button("저장", delegate {
                int remaining, cap; int? capacity = null; long? resetAt = null; DateTime dt;
                if (!int.TryParse(left.Text.Trim(), out remaining) || remaining < 0) { error.Text = "남은 횟수는 0 이상의 정수로 입력하세요."; return; }
                if (!string.IsNullOrWhiteSpace(total.Text)) { if (!int.TryParse(total.Text.Trim(), out cap) || cap <= 0 || remaining > cap) { error.Text = "전체 한도는 남은 횟수 이상의 양수여야 합니다."; return; } capacity = cap; }
                if (!string.IsNullOrWhiteSpace(reset.Text)) { if (!DateTime.TryParseExact(reset.Text.Trim(), "yyyy-MM-dd HH:mm", CultureInfo.InvariantCulture, DateTimeStyles.AssumeLocal, out dt)) { error.Text = "초기화 시각 형식을 확인하세요."; return; } resetAt = (long)(dt.ToUniversalTime() - new DateTime(1970, 1, 1)).TotalSeconds; }
                state.chatgpt = new ManualData { name = name.Text.Trim(), remaining = remaining, total = capacity, resetsAt = resetAt, recordedAt = Model.Now(), source = "manual_pc" }; settings.manual = state.chatgpt; Save(); Render(); d.Close();
            })); buttons.Children.Add(Button("기록 지우기", delegate { settings.manual = null; state.chatgpt = null; Save(); Render(); d.Close(); })); p.Children.Add(buttons); d.ShowDialog();
        }
        void StartBridge() { if (bridge != null) return; try { if (string.IsNullOrEmpty(settings.pairingToken)) settings.pairingToken = Bridge.NewToken(); bridge = new Bridge(settings.pairingToken, () => Dispatcher.Invoke<Snapshot>(new Func<Snapshot>(BridgeState))); bridge.Start(); settings.shareEnabled = true; Save(); } catch { if (bridge != null) bridge.Dispose(); bridge = null; settings.shareEnabled = false; MessageBox.Show(this, "휴대폰 연결 포트를 열지 못했습니다. 다른 위젯이 실행 중인지 확인하세요."); } }
        void PairDialog() {
            var p = new StackPanel(); p.Children.Add(Text("휴대폰과 연결", 22, Ink)); p.Children.Add(Text("같은 Wi-Fi의 안드로이드 앱에 아래 주소와 연결 코드를 입력하세요. PC가 켜져 있고 위젯이 실행 중이어야 합니다.", 12, Muted));
            var toggle = new CheckBox { Content = "이 PC의 사용량 공유 켜기", IsChecked = settings.shareEnabled, Foreground = Ink, Margin = new Thickness(0, 16, 0, 16) }; p.Children.Add(toggle);
            var addresses = Field(p, "PC 주소", string.Join("\n", Bridge.Addresses())); addresses.IsReadOnly = true; var code = Field(p, "연결 코드", settings.pairingToken ?? "공유를 켜면 생성됩니다."); code.IsReadOnly = true;
            p.Children.Add(Text("조회값만 공유하며 로그인 정보는 전송하지 않습니다. 연결은 로컬 네트워크의 HTTP를 사용하므로 신뢰하는 Wi-Fi에서 사용하세요. Windows 방화벽 창이 나오면 개인 네트워크만 허용하세요.", 11, Muted));
            toggle.Click += delegate { if (toggle.IsChecked == true) StartBridge(); else { if (bridge != null) bridge.Dispose(); bridge = null; settings.shareEnabled = false; Save(); } toggle.IsChecked = settings.shareEnabled; code.Text = settings.pairingToken ?? ""; addresses.Text = string.Join("\n", Bridge.Addresses()); };
            p.Children.Add(Button("연결 코드 재발급", delegate { bool enabled = settings.shareEnabled; if (bridge != null) bridge.Dispose(); bridge = null; settings.pairingToken = Bridge.NewToken(); if (enabled) StartBridge(); code.Text = settings.pairingToken; Save(); })); Dialog("휴대폰 연결", p).ShowDialog();
        }
        void AppSettings() {
            var p = new StackPanel(); p.Children.Add(Text("위젯 설정", 22, Ink)); var top = new CheckBox { Content = "항상 다른 창 위에 표시", IsChecked = Topmost, Foreground = Ink, Margin = new Thickness(0, 14, 0, 14) }; p.Children.Add(top); top.Click += delegate { Topmost = top.IsChecked == true; Save(); };
            var path = Field(p, "Codex 실행 파일 (비워두면 자동 탐색)", settings.codexPath); var d = Dialog("설정", p); p.Children.Add(Button("파일 선택", delegate { var picker = new Microsoft.Win32.OpenFileDialog { Filter = "Codex 실행 파일|codex.exe" }; if (picker.ShowDialog(d) == true) path.Text = picker.FileName; }));
            p.Children.Add(Text("제목을 드래그해 위치를 바꾸세요. — 버튼은 트레이로 숨기고, × 버튼은 종료합니다.", 11, Muted)); p.Children.Add(Button("적용", delegate { settings.codexPath = path.Text.Trim(); if (rpc != null) rpc.Dispose(); rpc = new Rpc(Rpc.Find(settings.codexPath)); Save(); d.Close(); })); d.ShowDialog();
        }
        public void Preview(string path) { var visual = (FrameworkElement)Content; visual.Measure(new Size(Width, double.PositiveInfinity)); double height = visual.DesiredSize.Height; visual.Arrange(new Rect(0, 0, Width, height)); visual.UpdateLayout(); var bitmap = new RenderTargetBitmap((int)Width, (int)Math.Ceiling(height), 96, 96, PixelFormats.Pbgra32); bitmap.Render(visual); var png = new PngBitmapEncoder(); png.Frames.Add(BitmapFrame.Create(bitmap)); using (var f = File.Create(path)) png.Save(f); }
    }
    public static class Program {
        [STAThread] public static int Main(string[] args) {
            string baseDir = AppDomain.CurrentDomain.BaseDirectory; string data = Path.Combine(baseDir, "data");
            try {
                if (args.Contains("--self-test")) { SelfTest(); return 0; }
                if (args.Contains("--bridge-test")) { BridgeTest(); return 0; }
                if (args.Contains("--probe")) { var client = new Rpc(Rpc.Find(null)); try { var raw = client.Call("account/rateLimits/read", null).GetAwaiter().GetResult(); var snapshot = new Snapshot { schemaVersion = 1, source = "codex_app_server", status = "live", codex = Model.ParseLimits(raw) }; Directory.CreateDirectory(data); File.WriteAllText(Path.Combine(data, "snapshot.json"), Json.Encode(snapshot), Encoding.UTF8); File.WriteAllText(Path.Combine(baseDir, "probe-result.txt"), "Live usage read succeeded; buckets=" + snapshot.codex.limits.Count); return 0; } finally { client.Dispose(); } }
                var app = new Application();
                if (args.Contains("--preview")) { var w = new Widget(data, true); w.Preview(Path.Combine(baseDir, "Windows-preview.png")); return 0; }
                bool created; using (var instance = new Mutex(true, "Local\\QuotaWidget" + baseDir.GetHashCode().ToString(), out created)) { if (!created) { MessageBox.Show("위젯이 이미 실행 중입니다. 시스템 트레이에서 열어주세요."); return 0; } app.Run(new Widget(data, false)); }
                return 0;
            } catch (Exception ex) { File.WriteAllText(Path.Combine(baseDir, "error.txt"), ex.GetType().Name + ": " + ex.Message, Encoding.UTF8); if (!args.Any()) MessageBox.Show("위젯을 시작하지 못했습니다. 폴더의 error.txt를 확인하세요."); return 1; }
        }
        static void Assert(bool ok, string name) { if (!ok) throw new Exception("TEST FAILED: " + name); }
        static void SelfTest() {
            var r = Json.Decode("{\"rateLimits\":{\"primary\":{\"usedPercent\":13,\"windowDurationMins\":300,\"resetsAt\":1791362102}},\"rateLimitsByLimitId\":{\"codex\":{\"planType\":\"plus\",\"primary\":{\"usedPercent\":13,\"windowDurationMins\":300,\"resetsAt\":1791362102},\"secondary\":{\"usedPercent\":2,\"windowDurationMins\":10080}}}}");
            var parsed = Model.ParseLimits(r); Assert(parsed.limits.Count == 1 && parsed.limits[0].primary.remainingPercent == 87 && parsed.limits[0].secondary.remainingPercent == 98, "used-to-remaining");
            Assert(Model.ParseWindow(Json.Decode("{\"usedPercent\":null}")).remainingPercent == null, "missing-is-unknown"); Assert(Model.ParseWindow(Json.Decode("{\"usedPercent\":120}")).remainingPercent == 0, "clamp");
            Assert(Model.ParseLimits(Json.Decode("{\"rateLimitsByLimitId\":{},\"rateLimits\":{\"limitId\":\"fallback\"}}" )).limits[0].id == "fallback", "legacy-fallback"); Assert(Model.ParseLimits(Json.Decode("{\"rateLimitsByLimitId\":{\"a\":{},\"b\":{}}}" )).limits.Count == 2, "multiple-buckets");
            Assert(Bridge.Private(IPAddress.Parse("192.168.1.2")) && !Bridge.Private(IPAddress.Parse("8.8.8.8")), "local-only"); Assert(Bridge.NewToken().Length == 32, "pair-token");
            var result = new Snapshot { schemaVersion = 1, source = "codex_app_server", status = "live", codex = parsed }; var wire = Json.Encode(result); Assert(!wire.Contains("accessToken") && !wire.Contains("accountId"), "sanitized-snapshot");
            File.WriteAllText(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "test-result.txt"), "PASS: 8 model/security checks", Encoding.UTF8);
        }
        static void BridgeTest() {
            string code = Bridge.NewToken(); var s = new Snapshot { schemaVersion = 1, source = "codex_app_server", status = "unavailable", codex = new CodexData { limits = new List<QuotaBucket>() } };
            using (var bridge = new Bridge(code, () => s)) {
                bridge.Start();
                Func<string, string, string> request = delegate(string auth, string path) {
                    using (var client = new TcpClient("127.0.0.1", Bridge.Port)) { client.ReceiveTimeout = 4000; var stream = client.GetStream(); byte[] bytes = Encoding.ASCII.GetBytes("GET " + path + " HTTP/1.1\r\nHost: localhost\r\nAuthorization: Bearer " + auth + "\r\n\r\n"); stream.Write(bytes, 0, bytes.Length); using (var reader = new StreamReader(stream)) return reader.ReadToEnd(); }
                };
                Assert(request("wrong", "/usage").StartsWith("HTTP/1.1 401"), "bridge-rejects-wrong-code");
                string response = request(code, "/usage"); Assert(response.StartsWith("HTTP/1.1 200") && response.Contains("codex_app_server") && !response.Contains(code), "bridge-authenticated-snapshot");
                Assert(request(code, "/other").StartsWith("HTTP/1.1 404"), "bridge-limits-route");
            }
            File.WriteAllText(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "bridge-test-result.txt"), "PASS: unauthorized 401, authenticated 200, unknown route 404", Encoding.UTF8);
        }
    }
}



