# Widget sul desktop: brano di Spotify con copertina, comandi, onde che seguono la musica, brani recenti e playlist.
# Legge i dati che Spotify passa a Windows: non serve nessun accesso all'account.
$ErrorActionPreference = 'Stop'
$nuovo = $false
$mutex = New-Object Threading.Mutex($true, 'SpotifyDesktopWidget', [ref]$nuovo)
if (-not $nuovo) { exit }
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml, System.Windows.Forms, System.Drawing, System.Runtime.WindowsRuntime, UIAutomationClient, UIAutomationTypes
Add-Type -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml -TypeDefinition @"
using System; using System.Runtime.InteropServices; using System.Windows; using System.Windows.Interop; using System.Windows.Media; using System.Windows.Media.Imaging; using System.Windows.Threading;
[Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] interface IElencoA { int a(); [PreserveSig] int Predefinita(int f, int r, out IDispA d); }
[Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] interface IDispA { [PreserveSig] int Attiva(ref Guid i, int c, IntPtr p, [MarshalAs(UnmanagedType.IUnknown)] out object o); }
[Guid("C02216F6-8C67-4B5B-9D00-D008E73E0064"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] interface ILivelloA { [PreserveSig] int Picco(out float v); }
[ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class ElencoA { }
public static class Sfondo {
  [StructLayout(LayoutKind.Sequential)] struct WP { public IntPtr h, dopo; public int x, y, cx, cy; public uint f; }
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr FindWindow(string c, string t);
  [DllImport("user32.dll", EntryPoint="SetWindowLongPtrW")] static extern IntPtr SetLong(IntPtr h, int i, IntPtr v);
  [DllImport("user32.dll", EntryPoint="GetWindowLongPtrW")] static extern IntPtr GetLong(IntPtr h, int i);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr d, int x, int y, int cx, int cy, uint f);
  [StructLayout(LayoutKind.Sequential)] struct Rett { public int l, t, r, b; }
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out Rett r);
  public static int[] Dove(string titolo) { IntPtr h = FindWindow(null, titolo); Rett r; return h != IntPtr.Zero && GetWindowRect(h, out r) ? new int[] { r.l, r.t, r.r, r.b } : null; }
  // Tiene il widget sotto alle altre finestre e legato al desktop, cosi' resta anche con Windows+D.
  public static void Aggancia(Window w) {
    IntPtr h = new WindowInteropHelper(w).Handle;
    SetLong(h, -20, (IntPtr)(GetLong(h, -20).ToInt64() | 0x80));
    SetLong(h, -8, FindWindow("Progman", null));
    HwndSource.FromHwnd(h).AddHook(Hook);
    SetWindowPos(h, (IntPtr)1, 0, 0, 0, 0, 0x0213);
  }
  static IntPtr Hook(IntPtr h, int m, IntPtr a, IntPtr l, ref bool ok) {
    if (m == 0x46) { WP p = (WP)Marshal.PtrToStructure(l, typeof(WP)); p.dopo = (IntPtr)1; p.f = (p.f & ~4u) | 0x200; Marshal.StructureToPtr(p, l, false); }
    return IntPtr.Zero;
  }
}
// Le onde seguono il volume vero dell'uscita audio.
public static class Onde {
  static ScaleTransform[] barre; static double[] ora; static DispatcherTimer t; static ILivelloA liv; static int giri; static double media = 0.2; static readonly Random caso = new Random();
  static void Trova() { try { IDispA d; object o; Guid g = typeof(ILivelloA).GUID; liv = null; if (((IElencoA)new ElencoA()).Predefinita(0, 1, out d) == 0 && d.Attiva(ref g, 23, IntPtr.Zero, out o) == 0) liv = (ILivelloA)o; } catch { liv = null; } }
  public static void Avvia(ScaleTransform[] b) { barre = b; ora = new double[b.Length]; t = new DispatcherTimer(DispatcherPriority.Background); t.Interval = TimeSpan.FromMilliseconds(55); t.Tick += delegate { Passo(); }; }
  public static bool Suona { set { if (value) { if (!t.IsEnabled) { Trova(); t.Start(); } } else ferma = true; if (value) ferma = false; } }
  static bool ferma;
  static void Passo() {
    if (++giri % 60 == 0) Trova();
    float p = 0; if (!ferma && liv != null && liv.Picco(out p) != 0) liv = null;
    double v = Math.Max(0, p - 0.035); media = Math.Max(0.02, media * 0.985 + v * 0.015); double forza = Math.Min(1, v / (media * 1.9)); double tot = 0;
    for (int i = 0; i < barre.Length; i++) {
      double x = (double)i / (barre.Length - 1), forma = 0.45 + 0.55 * Math.Sin(Math.PI * x), onda = 0.55 + 0.45 * Math.Sin(giri * 0.33 + i * 0.9) * Math.Cos(giri * 0.17 - i * 0.45);
      double meta = forza * forma * (0.55 * onda + 0.45 * caso.NextDouble()); ora[i] += (meta - ora[i]) * (meta > ora[i] ? 0.6 : 0.25); barre[i].ScaleY = Math.Max(0.06, ora[i]); tot += ora[i];
    }
    if (ferma && tot < 0.05) t.Stop();
  }
}
public static class Tinta {
  public static void Metti(Window w, Color c) { w.Resources["Luce"] = new SolidColorBrush(c); }
  // Colore vivo della copertina, schiarito quanto basta per leggersi sul fondo scuro.
  public static Color Di(BitmapSource s) {
    var c = new FormatConvertedBitmap(new TransformedBitmap(s, new ScaleTransform(32.0 / s.PixelWidth, 32.0 / s.PixelHeight)), PixelFormats.Bgra32, null, 0); int w = c.PixelWidth, h = c.PixelHeight; var b = new byte[w * h * 4]; c.CopyPixels(b, w * 4, 0);
    var peso = new double[12]; var sr = new double[12]; var sg = new double[12]; var sb = new double[12];
    for (int i = 0; i < b.Length; i += 4) { double B = b[i], G = b[i + 1], R = b[i + 2], mx = Math.Max(R, Math.Max(G, B)), mn = Math.Min(R, Math.Min(G, B)), d = mx - mn; if (mx < 40 || d < 25) continue;
      double hh = mx == R ? ((G - B) / d + 6) % 6 : mx == G ? (B - R) / d + 2 : (R - G) / d + 4; int k = (int)(hh * 2) % 12; double q = d / mx * d; peso[k] += q; sr[k] += R * q; sg[k] += G * q; sb[k] += B * q; }
    int m = 0; for (int k = 1; k < 12; k++) if (peso[k] > peso[m]) m = k;
    if (peso[m] < 400) return Color.FromRgb(0xF2, 0xEF, 0xE8);
    double r = sr[m] / peso[m], g = sg[m] / peso[m], bl = sb[m] / peso[m], su = 235 / Math.Max(r, Math.Max(g, bl)); r *= su; g *= su; bl *= su;
    for (int n = 0; n < 20 && 0.299 * r + 0.587 * g + 0.114 * bl < 150; n++) { r += (255 - r) * 0.1; g += (255 - g) * 0.1; bl += (255 - bl) * 0.1; }
    return Color.FromRgb((byte)r, (byte)g, (byte)bl);
  }
}
"@
[Windows.Media.Animation.Timeline]::DesiredFrameRateProperty.OverrideMetadata([Windows.Media.Animation.Timeline], (New-Object Windows.FrameworkPropertyMetadata([Nullable[int]]24)))

Add-Type -ReferencedAssemblies UIAutomationClient, UIAutomationTypes, WindowsBase, System.Web.Extensions -TypeDefinition @'
using System; using System.Collections.Generic; using System.Diagnostics; using System.IO; using System.Linq; using System.Net; using System.Text; using System.Text.RegularExpressions; using System.Threading; using System.Windows.Automation; using System.Runtime.InteropServices;
// Playlist: i nomi si leggono dalla libreria aperta in Spotify e partono premendo i suoi stessi pulsanti (accessibilita' di Windows).
public static class Libreria {
  public static string Cartella; public static volatile string Messaggio = ""; public static volatile int Versione; static int occupato; static DateTime finoA;
  static string FNomi { get { return Path.Combine(Cartella, "libreria.txt"); } } static string FCop { get { return Path.Combine(Cartella, "copertine.txt"); } }
  public static string[] Nomi() { try { return File.ReadAllLines(FNomi, Encoding.UTF8); } catch { return new string[0]; } }
  static List<string[]> Cop() { try { return File.ReadAllLines(FCop, Encoding.UTF8).Select(x => x.Split('\t')).Where(x => x.Length == 3).ToList(); } catch { return new List<string[]>(); } }
  static string[] Trova(string nome) { return Cop().LastOrDefault(x => x[1] == nome); }
  public static string Copertina(string nome) { var c = Trova(nome); return c == null || c[2] == "" ? "" : Path.Combine(Cartella, c[2]); }
  static void Di(string m, int secondi) { Messaggio = m; finoA = DateTime.Now.AddSeconds(secondi); }
  public static void Scade() { if (Messaggio != "" && DateTime.Now > finoA) Messaggio = ""; }
  static string Titolo(string n) { var m = Regex.Match(n, "^(.*?)(?: In evidenza| Pinned)? Playlist \u2022 "); return m.Success ? m.Groups[1].Value.Trim() : null; }
  static AutomationElement Finestra() { foreach (var p in Process.GetProcessesByName("Spotify")) try { if (p.MainWindowHandle != IntPtr.Zero) return AutomationElement.FromHandle(p.MainWindowHandle); } catch { } return null; }
  static List<KeyValuePair<string, AutomationElement>> Pulsanti(AutomationElement f) {
    var q = new CacheRequest(); q.Add(AutomationElement.NameProperty); var l = new List<KeyValuePair<string, AutomationElement>>();
    using (q.Activate()) foreach (AutomationElement e in f.FindAll(TreeScope.Descendants, new PropertyCondition(AutomationElement.ControlTypeProperty, ControlType.Button))) l.Add(new KeyValuePair<string, AutomationElement>((e.Cached.Name ?? "").Trim(), e));
    return l;
  }
  // Ridotto a icona o coperto, Spotify non disegna le pagine: per un attimo sta sopra, trasparente e senza ricevere clic, poi torna com'era.
  [StructLayout(LayoutKind.Sequential)] struct Posto { public int len, flags, cmd, minx, miny, maxx, maxy, l, t, r, b; }
  [DllImport("user32.dll")] static extern bool GetWindowPlacement(IntPtr h, ref Posto p); [DllImport("user32.dll")] static extern bool SetWindowPlacement(IntPtr h, ref Posto p);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h); [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int n); [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint c); [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int i); [DllImport("user32.dll")] static extern int SetWindowLong(IntPtr h, int i, int v); [DllImport("user32.dll")] static extern bool SetLayeredWindowAttributes(IntPtr h, uint k, byte a, uint f); [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr d, int x, int y, int w, int z, uint f);
  [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr p); [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId(); [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool si);
  static void Ridai(IntPtr da, IntPtr a) { uint io = GetCurrentThreadId(), lui = GetWindowThreadProcessId(da, IntPtr.Zero); bool ok = AttachThreadInput(io, lui, true); try { SetForegroundWindow(a); } finally { if (ok) AttachThreadInput(io, lui, false); } }
  static IntPtr velata, sotto; static int stile; static bool icona; static Posto posto;
  static void Vela(IntPtr h) {
    if (velata != IntPtr.Zero || h == IntPtr.Zero || (GetForegroundWindow() == h && !IsIconic(h))) return;
    posto = new Posto(); posto.len = Marshal.SizeOf(posto); GetWindowPlacement(h, ref posto); icona = IsIconic(h); sotto = GetWindow(h, 3); stile = GetWindowLong(h, -20); velata = h;
    SetWindowLong(h, -20, stile | 0x80000 | 0x20); SetLayeredWindowAttributes(h, 0, 1, 2); if (icona) ShowWindow(h, 4); SetWindowPos(h, new IntPtr(-1), 0, 0, 0, 0, 0x13);
  }
  static void Svela() {
    var h = velata; if (h == IntPtr.Zero) return; SetWindowPos(h, new IntPtr(-2), 0, 0, 0, 0, 0x13);
    if (icona) { posto.cmd = 7; SetWindowPlacement(h, ref posto); } else SetWindowPos(h, sotto == IntPtr.Zero ? new IntPtr(1) : sotto, 0, 0, 0, 0, 0x13);
    SetLayeredWindowAttributes(h, 0, 255, 2); SetWindowLong(h, -20, stile); velata = IntPtr.Zero;
  }
  static IntPtr Maniglia(AutomationElement f) { try { return new IntPtr(f.Current.NativeWindowHandle); } catch { return IntPtr.Zero; } }
  static bool Premi(AutomationElement e) { object p; if (!e.TryGetCurrentPattern(InvokePattern.Pattern, out p)) return false; ((InvokePattern)p).Invoke(); return true; }
  static void Salva(List<KeyValuePair<string, AutomationElement>> b) {
    var n = b.Select(x => Titolo(x.Key)).Where(x => !string.IsNullOrEmpty(x)).Distinct().ToArray();
    if (n.Length > 0 && !n.SequenceEqual(Nomi())) { File.WriteAllLines(FNomi, n, Encoding.UTF8); Versione++; }
  }
  static void Lavora(Action a) { if (Interlocked.Exchange(ref occupato, 1) == 1) return; var t = new Thread(() => { try { a(); } catch { Di("Spotify non risponde, riprova", 4); } finally { try { Svela(); } catch { } occupato = 0; } }); t.IsBackground = true; t.SetApartmentState(ApartmentState.MTA); t.Start(); }
  public static void Aggiorna(bool avvisa) { Lavora(() => {
    if (avvisa) Di("Leggo le playlist...", 15); var f = Finestra(); bool ok = false;
    for (int i = 0; i < 12 && f != null && !ok; i++) { var b = Pulsanti(f); if (b.Any(x => Titolo(x.Key) != null)) { Salva(b); ok = true; } else Thread.Sleep(500); }
    ScaricaCopertine(); if (avvisa) Di(ok ? "Playlist aggiornate" : "Apri Spotify e riprova", 4); }); }
  public static void Suona(string nome) { Lavora(() => {
    Di("Apro " + nome + "...", 30); var davanti = GetForegroundWindow(); var c = Trova(nome); string uri = c == null ? null : "spotify:playlist:" + c[0]; var f = Finestra(); bool chiesta = false;
    if (f == null) { Process.Start(uri ?? "spotify:"); chiesta = uri != null; for (int i = 0; i < 50 && f == null; i++) { Thread.Sleep(500); f = Finestra(); } if (f == null) { Di("Spotify non si apre", 4); return; } }
    var inizio = DateTime.Now; var ultima = inizio; int giro = 0; var fine = inizio.AddSeconds(16); bool salvata = false;
    while (DateTime.Now < fine) {
      List<KeyValuePair<string, AutomationElement>> b; try { b = Pulsanti(f); } catch { f = Finestra(); Thread.Sleep(400); if (f == null) break; continue; }
      var h = Maniglia(f); if (!IsIconic(h) && (DateTime.Now - inizio).TotalSeconds > 3) Vela(h);
      if (!salvata && b.Any(x => Titolo(x.Key) != null)) { Salva(b); salvata = true; }
      var suo = b.Where(x => x.Key.Length > nome.Length + 1 && x.Key.EndsWith(" " + nome) && Titolo(x.Key) == null).ToList();
      if (suo.Any(x => Regex.IsMatch(x.Key, "pausa|pause", RegexOptions.IgnoreCase))) { Di("Sta gi\u00e0 suonando", 3); return; }
      var play = suo.FirstOrDefault(x => Regex.IsMatch(x.Key, "^(Riproduci|Play) ")); 
      if (play.Value != null && Premi(play.Value)) { Di("Parte " + nome, 3); Thread.Sleep(400); Svela(); if (davanti != IntPtr.Zero && davanti != h && GetForegroundWindow() == h) Ridai(h, davanti); var k = new Thread(() => { Thread.Sleep(3000); try { ScaricaCopertine(); } catch { } }); k.IsBackground = true; k.Start(); return; }
      if (chiesta && (DateTime.Now - ultima).TotalSeconds > 3.5) { chiesta = false; giro++; }
      if (!chiesta) { ultima = DateTime.Now; if (IsIconic(h)) { Vela(h); Thread.Sleep(250); }
        var v = b.FirstOrDefault(x => Titolo(x.Key) == nome); if (v.Value != null && (giro % 2 == 0 || uri == null)) chiesta = Premi(v.Value); else if (b.Count > 15 && uri != null) { Process.Start(uri); chiesta = true; } }
      Thread.Sleep(300);
    }
    Di("Playlist non partita, riprova", 4); }); }
  // Copertine: solo delle playlist ascoltate da poco, con il servizio pubblico di Spotify.
  static readonly object chiave = new object(); static void ScaricaCopertine() { lock (chiave) Scarica(); }
  static void Scarica() {
    string b = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Packages\\SpotifyAB.SpotifyMusic_zpdnekdrzrea0\\LocalState\\Spotify\\Users"); if (!Directory.Exists(b)) return;
    ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12; var note = Cop(); bool nuove = false;
    foreach (string file in Directory.GetFiles(b, "list_player_play_history", SearchOption.AllDirectories)) {
      string s; using (var fs = new FileStream(file, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) using (var rd = new StreamReader(fs, Encoding.GetEncoding(28591))) s = rd.ReadToEnd();
      foreach (string id in Regex.Matches(s, "spotify:playlist:(\\w{22})").Cast<Match>().Select(m => m.Groups[1].Value).Distinct().Where(i => !note.Any(x => x[0] == i)).Take(20)) try {
        using (var w = new WebClient { Encoding = Encoding.UTF8 }) {
          var j = (Dictionary<string, object>)new System.Web.Script.Serialization.JavaScriptSerializer().DeserializeObject(w.DownloadString("https://open.spotify.com/oembed?url=https://open.spotify.com/playlist/" + id));
          string nome = ((string)j["title"]).Replace('\t', ' ').Trim(), cop = ""; object u;
          if (j.TryGetValue("thumbnail_url", out u) && ((string)u).StartsWith("https://")) { cop = id + ".cop"; w.DownloadFile((string)u, Path.Combine(Cartella, cop)); }
          File.AppendAllText(FCop, id + "\t" + nome + "\t" + cop + "\r\n", Encoding.UTF8); nuove = true; } } catch { }
    }
    if (nuove) Versione++;
  }
}
'@
$W0 = 860; $H0 = 246   # misure di base: il resto si scala
[xml]$x = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="Widget Spotify" Width="$W0" Height="$H0" WindowStyle="None" AllowsTransparency="True" Background="Transparent" ShowInTaskbar="False" ShowActivated="False" ResizeMode="NoResize" FontFamily="Bahnschrift, Segoe UI" Foreground="#F6F1EB">
 <Window.Resources>
  <SolidColorBrush x:Key="Luce" Color="#1ED760"/>
  <Style x:Key="Ic" TargetType="TextBlock"><Setter Property="FontFamily" Value="Segoe MDL2 Assets"/><Setter Property="HorizontalAlignment" Value="Center"/><Setter Property="VerticalAlignment" Value="Center"/></Style>
  <Style x:Key="Ta" TargetType="Border"><Setter Property="Width" Value="44"/><Setter Property="Height" Value="44"/><Setter Property="CornerRadius" Value="22"/><Setter Property="Background" Value="#01000000"/><Setter Property="Cursor" Value="Hand"/>
   <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="#26FFFFFF"/></Trigger></Style.Triggers></Style>
 </Window.Resources>
 <Grid>
 <Viewbox Stretch="Uniform">
 <Grid Width="$W0" Height="$H0">
  <Grid><Grid.Clip><RectangleGeometry Rect="0,0,$W0,$H0" RadiusX="16" RadiusY="16"/></Grid.Clip>
   <Rectangle Fill="#1E1C19"/>
   <Image x:Name="Fondo" Stretch="UniformToFill" Margin="-60" HorizontalAlignment="Center" VerticalAlignment="Center" Width="980" Height="980"><Image.Effect><BlurEffect Radius="55" RenderingBias="Performance"/></Image.Effect><Image.CacheMode><BitmapCache RenderAtScale="0.25"/></Image.CacheMode></Image>
   <Rectangle><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,0.4"><GradientStop Color="#8C12110F" Offset="0"/><GradientStop Color="#D812110F" Offset="0.5"/><GradientStop Color="#EE12110F" Offset="1"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
  </Grid>
  <Canvas>
   <Grid x:Name="Disco" Width="198" Height="198" Canvas.Left="24" Canvas.Top="24" RenderTransformOrigin="0.5,0.5">
    <Grid.CacheMode><BitmapCache/></Grid.CacheMode>
    <Ellipse Fill="#0B0A0A" Stroke="#3A3733" StrokeThickness="1"/>
    <Ellipse Margin="9" Stroke="#262422" StrokeThickness="1.5"/><Ellipse Margin="17" Stroke="#1E1C1B" StrokeThickness="2"/><Ellipse Margin="26" Stroke="#282624" StrokeThickness="1.5"/><Ellipse Margin="36" Stroke="#1E1C1B" StrokeThickness="2"/>
    <Path Data="M99,99 L152,15 A99,99 0 0 1 178,40 Z M99,99 L46,183 A99,99 0 0 1 20,158 Z" Fill="#24FFFFFF"/>
    <Ellipse Width="70" Height="70" Fill="{DynamicResource Luce}"/>
   </Grid>
   <Border Width="214" Height="214" Canvas.Left="16" Canvas.Top="16" CornerRadius="12" Background="#2D2B28" x:Name="Cornice" Cursor="Hand">
    <Grid><TextBlock Style="{StaticResource Ic}" Text="&#xE8D6;" FontSize="60" Foreground="#6B655D"/>
     <Border CornerRadius="12" x:Name="Copertina"/></Grid></Border>
   <Canvas x:Name="Barre" Canvas.Left="292" Canvas.Top="84" Width="262" Height="40"/>
   <TextBlock x:Name="Stato" Canvas.Left="292" Canvas.Top="14" FontSize="13" Foreground="{DynamicResource Luce}"/>
   <Canvas Canvas.Left="292" Canvas.Top="28" Width="262" Height="34" ClipToBounds="True"><TextBlock x:Name="Titolo" FontSize="25" FontWeight="Bold"><TextBlock.RenderTransform><TranslateTransform/></TextBlock.RenderTransform></TextBlock></Canvas>
   <TextBlock x:Name="Artista" Canvas.Left="292" Canvas.Top="60" Width="262" FontSize="17" Foreground="#D5CDC3" TextTrimming="CharacterEllipsis"/>
   <Grid x:Name="Linea" Canvas.Left="292" Canvas.Top="128" Width="262" Height="20" Background="#01000000" Cursor="Hand">
    <Rectangle Height="5" RadiusX="2.5" RadiusY="2.5" Fill="#40FFFFFF"/><Rectangle x:Name="Fatto" Height="5" RadiusX="2.5" RadiusY="2.5" Width="0" HorizontalAlignment="Left" Fill="{DynamicResource Luce}"/>
    <Ellipse x:Name="Pallino" Width="13" Height="13" HorizontalAlignment="Left" Fill="#F6F1EB"/></Grid>
   <TextBlock x:Name="Ora" Canvas.Left="292" Canvas.Top="149" FontSize="14" Foreground="#C9C1B7"/>
   <TextBlock x:Name="Fine" Canvas.Left="494" Canvas.Top="149" Width="60" TextAlignment="Right" FontSize="14" Foreground="#C9C1B7"/>
   <StackPanel Canvas.Left="286" Canvas.Top="173" Orientation="Horizontal" Height="60">
    <Border x:Name="Casuale" Style="{StaticResource Ta}" ToolTip="Ordine casuale"><TextBlock Style="{StaticResource Ic}" Text="&#xE8B1;" FontSize="18"/></Border>
    <Border x:Name="Prima" Style="{StaticResource Ta}" ToolTip="Brano prima" Margin="8,0,0,0"><TextBlock Style="{StaticResource Ic}" Text="&#xE892;" FontSize="20"/></Border>
    <Border x:Name="Suona" Width="58" Height="58" CornerRadius="29" Background="{DynamicResource Luce}" Cursor="Hand" Margin="8,0,8,0" ToolTip="Play / Pausa"><TextBlock x:Name="SuonaIc" Style="{StaticResource Ic}" Text="&#xE768;" FontSize="24" Foreground="#12110F"/></Border>
    <Border x:Name="Dopo" Style="{StaticResource Ta}" ToolTip="Brano dopo"><TextBlock Style="{StaticResource Ic}" Text="&#xE893;" FontSize="20"/></Border>
    <Border x:Name="Ripeti" Style="{StaticResource Ta}" ToolTip="Ripeti" Margin="8,0,0,0"><TextBlock Style="{StaticResource Ic}" Text="&#xE8EE;" FontSize="18"/></Border>
   </StackPanel>
   <StackPanel x:Name="Recenti" Canvas.Left="570" Canvas.Top="16" Width="54"/>
   <Rectangle Canvas.Left="642" Canvas.Top="16" Width="1" Height="214" Fill="#33FFFFFF"/>
   <TextBlock Canvas.Left="658" Canvas.Top="13" FontSize="15" FontWeight="Bold" Text="Le tue playlist"/>
   <Border x:Name="Rileggi" Canvas.Left="820" Canvas.Top="9" Width="26" Height="26" CornerRadius="13" Background="#01000000" Cursor="Hand" ToolTip="Aggiorna le playlist"><TextBlock Style="{StaticResource Ic}" Text="&#xE72C;" FontSize="13" Foreground="#C9C1B7"/></Border>
   <ScrollViewer x:Name="Scorri" Canvas.Left="652" Canvas.Top="38" Width="198" Height="194" VerticalScrollBarVisibility="Hidden" HorizontalScrollBarVisibility="Disabled" Focusable="False">
    <ScrollViewer.OpacityMask><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="Black" Offset="0.86"/><GradientStop Color="#30000000" Offset="1"/></LinearGradientBrush></ScrollViewer.OpacityMask>
    <StackPanel x:Name="Playlist" Margin="0,0,0,14"/></ScrollViewer>
  </Canvas>
 </Grid>
 </Viewbox>
 <Thumb x:Name="Presa" Width="22" Height="22" HorizontalAlignment="Right" VerticalAlignment="Bottom" Cursor="SizeNWSE" ToolTip="Trascina per ingrandire o rimpicciolire">
  <Thumb.Template><ControlTemplate TargetType="Thumb"><Grid Background="#01000000"><Path Data="M 17,8 L 8,17 M 17,13 L 13,17" Stroke="#B5ACA3" StrokeThickness="1.6" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/></Grid></ControlTemplate></Thumb.Template>
 </Thumb>
 </Grid>
</Window>
"@
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x))
$n = @{}; 'Fondo','Disco','Cornice','Copertina','Barre','Stato','Titolo','Artista','Linea','Fatto','Pallino','Ora','Fine','Casuale','Prima','Suona','SuonaIc','Dopo','Ripeti','Recenti','Rileggi','Scorri','Playlist','Presa' | ForEach-Object { $n[$_] = $w.FindName($_) }
$ic = [Globalization.CultureInfo]::InvariantCulture
$dati = Join-Path $env:LOCALAPPDATA 'SpotifyWidget'; [void](New-Item -ItemType Directory -Force $dati)
$posFile = Join-Path $dati 'posizione.txt'; $recFile = Join-Path $dati 'recenti.json'   # posizione: sinistra;alto;scala
$script:scala = 0.75; $script:chiave = ''; $script:brano = $null; $script:sessione = $null; $script:gestore = $null; $script:suona = $null; $script:durata = 0.0; $script:pos = 0.0; $script:quando = Get-Date; $script:tentativi = 0; $script:fermoFino = Get-Date

# ---------- Spotify attraverso Windows ----------
$comeTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$comeStream = ([System.IO.WindowsRuntimeStreamExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsStreamForRead' -and $_.GetParameters().Count -eq 1 })[0]
$tG = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager, Windows.Media.Control, ContentType = WindowsRuntime]
$tB = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties, Windows.Media.Control, ContentType = WindowsRuntime]
$tS = [Windows.Storage.Streams.IRandomAccessStreamWithContentType, Windows.Storage.Streams, ContentType = WindowsRuntime]
$tipoRipeti = [Windows.Media.MediaPlaybackAutoRepeatMode, Windows.Media, ContentType = WindowsRuntime]
function Wait-Risposta($op, $tipo) { $k = $comeTask.MakeGenericMethod($tipo).Invoke($null, @($op)); if ($k.Wait(1500)) { $k.Result } }
function Get-Spotify {
  if (-not $script:gestore) { $script:gestore = Wait-Risposta ($tG::RequestAsync()) $tG }
  $script:gestore.GetSessions() | Where-Object { $_.SourceAppUserModelId -match 'Spotify' } | Select-Object -First 1
}
function New-Immagine([byte[]]$b) {
  $m = New-Object IO.MemoryStream (, $b); $i = New-Object Windows.Media.Imaging.BitmapImage; $i.BeginInit(); $i.CacheOption = 'OnLoad'; $i.StreamSource = $m; $i.EndInit(); $i.Freeze(); $m.Dispose(); $i
}
function Get-Copertina($rif) {
  $s = Wait-Risposta ($rif.OpenReadAsync()) $tS; if (-not $s) { return }
  $r = $comeStream.Invoke($null, @($s)); $m = New-Object IO.MemoryStream; $r.CopyTo($m); $r.Dispose(); , $m.ToArray()
}

# ---------- Aspetto ----------
function New-Anim($da, $a, $sec) { $q = New-Object Windows.Media.Animation.DoubleAnimation; if ($null -ne $da) { $q.From = $da }; $q.To = $a; $q.Duration = New-Object Windows.Duration ([TimeSpan]::FromSeconds($sec)); $q.EasingFunction = New-Object Windows.Media.Animation.CubicEase -Property @{ EasingMode = 'EaseOut' }; $q }
function New-Pennello($c) { New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString($c)) }
function Get-Tempo([double]$s) { '{0}:{1:00}' -f [Math]::Floor($s / 60), [Math]::Floor($s % 60) }
$scorre = $n.Titolo.RenderTransform
$gira = New-Object Windows.Media.RotateTransform; $esce = New-Object Windows.Media.TranslateTransform; $gruppo = New-Object Windows.Media.TransformGroup; $gruppo.Children.Add($gira); $gruppo.Children.Add($esce); $n.Disco.RenderTransform = $gruppo
$rotazione = New-Object Windows.Media.Animation.DoubleAnimation -Property @{ From = 0; To = 360; Duration = (New-Object Windows.Duration ([TimeSpan]::FromSeconds(5))); RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever }
$orologio = $rotazione.CreateClock(); $gira.ApplyAnimationClock([Windows.Media.RotateTransform]::AngleProperty, $orologio); $orologio.Controller.Pause()
$tr = @(); foreach ($i in 0..32) {
  $r = New-Object Windows.Shapes.Rectangle -Property @{ Width = 4.6; Height = 40; RadiusX = 2; RadiusY = 2; Opacity = 0.85; RenderTransformOrigin = '0.5,1' }; $r.SetResourceReference([Windows.Shapes.Shape]::FillProperty, 'Luce')
  $k = New-Object Windows.Media.ScaleTransform 1, 0.06; $r.RenderTransform = $k; [Windows.Controls.Canvas]::SetLeft($r, $i * 8.04); [void]$n.Barre.Children.Add($r); $tr += $k
}
[Onde]::Avvia([Windows.Media.ScaleTransform[]]$tr)

function Set-Testo($titolo, $artista) {
  $scorre.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, $null); $scorre.X = 0
  $n.Titolo.Text = $titolo; $n.Artista.Text = $artista
  $n.Titolo.Measure((New-Object Windows.Size ([double]::PositiveInfinity), ([double]::PositiveInfinity))); $di = $n.Titolo.DesiredSize.Width - 262
  if ($di -gt 2) {   # titolo lungo: scorre avanti e indietro
    $k = New-Object Windows.Media.Animation.DoubleAnimationUsingKeyFrames; $k.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever; $t = 2.5; $v = [Math]::Max(1.5, $di / 28)
    foreach ($c in @(0, 0), @($t, 0), @(($t + $v), (-$di)), @((2 * $t + $v), (-$di)), @((2 * $t + 2 * $v), 0)) { [void]$k.KeyFrames.Add((New-Object Windows.Media.Animation.LinearDoubleKeyFrame $c[1], ([Windows.Media.Animation.KeyTime]::FromTimeSpan([TimeSpan]::FromSeconds($c[0]))))) }
    $scorre.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, $k)
  }
}
function Set-Copertina($img) {
  if ($img) {
    $n.Fondo.Source = $img; $n.Copertina.Background = New-Object Windows.Media.ImageBrush $img -Property @{ Stretch = 'UniformToFill' }; $colore = [Tinta]::Di($img)
    foreach ($o in $n.Copertina, $n.Fondo) { $o.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Anim 0.15 1 0.7)) }
  } else { $n.Fondo.Source = $null; $n.Copertina.Background = $null; $colore = [Windows.Media.ColorConverter]::ConvertFromString('#1ED760') }
  [Tinta]::Metti($w, $colore)
}
function Set-Suona([bool]$si) {
  if ($script:suona -eq $si) { return }; $script:suona = $si
  $n.SuonaIc.Text = [string][char]$(if ($si) { 0xE769 } else { 0xE768 }); [Onde]::Suona = $si
  if ($si) { $orologio.Controller.Resume() } else { $orologio.Controller.Pause() }
  $esce.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, (New-Anim $null $(if ($si) { 50 } else { 0 }) 0.8))
}
function Set-Acceso($tasto, [bool]$si) { if ($si) { $tasto.Child.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'Luce') } else { $tasto.Child.Foreground = New-Pennello '#C9C1B7' }; $tasto.Child.Opacity = $(if ($si) { 1 } else { 0.75 }) }
function Show-Tempo {
  $p = $script:pos; if ($script:suona) { $p += ((Get-Date) - $script:quando).TotalSeconds }; $p = [Math]::Max(0, [Math]::Min($p, $script:durata))
  $f = $(if ($script:durata -gt 0) { $p / $script:durata } else { 0 }); $n.Fatto.Width = 262 * $f; $n.Pallino.Margin = "$((249 * $f).ToString('0.0', $ic)),0,0,0"
  $n.Ora.Text = Get-Tempo $p; $n.Fine.Text = Get-Tempo $script:durata
}

# ---------- Brani recenti ----------
$script:recenti = @(); try { if (Test-Path -LiteralPath $recFile) { $script:recenti = @([IO.File]::ReadAllText($recFile) | ConvertFrom-Json | ForEach-Object { $_ }) } } catch {}
function Open-Spotify($uri = 'spotify:') { try { Start-Process $uri } catch { $n.Stato.Text = 'Spotify non si apre' } }
function Show-Recenti {
  $n.Recenti.Children.Clear(); $altri = @($script:recenti | Where-Object { $_.chiave -ne $script:chiave } | Select-Object -First 3)
  foreach ($i in 0..2) {
    $b = New-Object Windows.Controls.Border -Property @{ Width = 54; Height = 54; CornerRadius = 8; Margin = '0,0,0,14'; Background = (New-Pennello '#22FFFFFF') }
    if ($i -lt $altri.Count) {
      $r = $altri[$i]; $f = Join-Path $dati $r.file; $b.Tag = 'spotify:search:' + [Uri]::EscapeDataString("$($r.titolo) $($r.artista)"); $b.Cursor = 'Hand'; $b.ToolTip = "Di recente: $($r.titolo) - $($r.artista)"
      try { $b.Background = New-Object Windows.Media.ImageBrush (New-Immagine ([IO.File]::ReadAllBytes($f))) -Property @{ Stretch = 'UniformToFill' } } catch {}
      $b.Add_MouseLeftButtonDown({ param($s, $e) $e.Handled = $true; Open-Spotify $s.Tag })
    } else { $b.Child = New-Object Windows.Controls.TextBlock -Property @{ Text = [string][char]0xE8D6; FontFamily = 'Segoe MDL2 Assets'; FontSize = 18; Foreground = (New-Pennello '#66FFFFFF'); HorizontalAlignment = 'Center'; VerticalAlignment = 'Center' } }
    [void]$n.Recenti.Children.Add($b)
  }
}
function Add-Recente($titolo, $artista, [byte[]]$img) {
  $h = [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($script:chiave))).Replace('-', '').Substring(0, 16) + '.img'
  [IO.File]::WriteAllBytes((Join-Path $dati $h), $img)
  $script:recenti = @(@([pscustomobject]@{ chiave = $script:chiave; titolo = $titolo; artista = $artista; file = $h }) + @($script:recenti | Where-Object { $_.chiave -ne $script:chiave }) | Select-Object -First 4)
  [IO.File]::WriteAllText($recFile, (ConvertTo-Json @($script:recenti)))
  Get-ChildItem -LiteralPath $dati -Filter '*.img' | Where-Object { $_.Name -notin $script:recenti.file } | Remove-Item -Force
}

# ---------- Playlist ----------
[Libreria]::Cartella = $dati; $scelteFile = Join-Path $dati 'scelte.json'; $script:versione = -1
$script:cima = @(); $script:nascoste = @(); try { $q = [IO.File]::ReadAllText($scelteFile) | ConvertFrom-Json; $script:cima = @($q.cima); $script:nascoste = @($q.nascoste) } catch {}
function Save-Scelte { [IO.File]::WriteAllText($scelteFile, (ConvertTo-Json @{ cima = @($script:cima); nascoste = @($script:nascoste) })); Show-Playlist }
function Show-Playlist {
  $tutte = [Libreria]::Nomi(); $n.Playlist.Children.Clear(); $tinte = '#7A4B8C', '#2F6F73', '#9A5A34', '#3E5C99', '#8A3F55', '#4F7A3E'
  $nomi = @(@($script:cima | Where-Object { $_ -in $tutte }) + @($tutte | Where-Object { $_ -notin $script:cima }) | Where-Object { $_ -notin $script:nascoste })
  foreach ($p in $nomi) {
    $riga = New-Object Windows.Controls.Border -Property @{ Height = 46; CornerRadius = 8; Padding = '6,3,6,3'; Cursor = 'Hand'; Background = (New-Pennello '#01000000'); Tag = $p; ToolTip = "Ascolta $p" }
    $g = New-Object Windows.Controls.DockPanel; $riga.Child = $g
    $c = New-Object Windows.Controls.Border -Property @{ Width = 38; Height = 38; CornerRadius = 6; Margin = '0,0,10,0'; Background = (New-Pennello $tinte[($p.ToCharArray() | Measure-Object { [int]$_ } -Sum).Sum % 6]) }
    $f = [Libreria]::Copertina($p); $foto = $false; if ($f) { try { $c.Background = New-Object Windows.Media.ImageBrush (New-Immagine ([IO.File]::ReadAllBytes($f))) -Property @{ Stretch = 'UniformToFill' }; $foto = $true } catch {} }
    if (-not $foto) { $c.Child = New-Object Windows.Controls.TextBlock -Property @{ Text = [string][char]$(if ($p -match '^(Brani che ti piacciono|Liked Songs)$') { 0xEB52 } else { 0xE8D6 }); FontFamily = 'Segoe MDL2 Assets'; FontSize = 16; HorizontalAlignment = 'Center'; VerticalAlignment = 'Center' } }
    [void]$g.Children.Add($c); [void]$g.Children.Add((New-Object Windows.Controls.TextBlock -Property @{ Text = $p; FontFamily = 'Bahnschrift, Segoe UI Emoji'; FontSize = 16; VerticalAlignment = 'Center'; TextTrimming = 'CharacterEllipsis' }))
    $riga.Add_MouseEnter({ param($s, $e) $s.Background = New-Pennello '#26FFFFFF' }); $riga.Add_MouseLeave({ param($s, $e) $s.Background = New-Pennello '#01000000' })
    $riga.Add_MouseLeftButtonDown({ param($s, $e) $e.Handled = $true; [Libreria]::Suona($s.Tag); $n.Stato.Text = "Apro $($s.Tag)..." })
    $mp = New-Object Windows.Controls.ContextMenu
    foreach ($v in @('Metti in cima', 'cima'), @('Nascondi dal widget', 'nascondi'), @('Mostra di nuovo quelle nascoste', 'mostra')) {
      $x = New-Object Windows.Controls.MenuItem -Property @{ Header = $v[0]; Tag = "$($v[1])|$p" }
      $x.Add_Click({ param($s, $e) $a, $nome = $s.Tag -split '\|', 2
        if ($a -eq 'cima') { $script:cima = @($nome) + @($script:cima | Where-Object { $_ -ne $nome }) } elseif ($a -eq 'nascondi') { $script:nascoste = @($script:nascoste) + $nome } else { $script:nascoste = @() }; Save-Scelte })
      [void]$mp.Items.Add($x)
    }
    $riga.ContextMenu = $mp; [void]$n.Playlist.Children.Add($riga)
  }
  if (-not $nomi.Count) { [void]$n.Playlist.Children.Add((New-Object Windows.Controls.TextBlock -Property @{ Text = $(if ($script:nascoste.Count) { 'Le hai nascoste tutte: tasto destro sul widget per rivederle.' } else { 'Apri Spotify e premi la freccia qui sopra.' }); TextWrapping = 'Wrap'; FontSize = 14; Margin = '6,8,6,0'; Foreground = (New-Pennello '#C9C1B7') })) }
}
$n.Rileggi.Add_MouseLeftButtonDown({ param($s, $e) $e.Handled = $true; [Libreria]::Aggiorna($true) })
$n.Scorri.Add_PreviewMouseWheel({ param($s, $e) $e.Handled = $true; $n.Scorri.ScrollToVerticalOffset($n.Scorri.VerticalOffset - $e.Delta * 46 / 120) })

# ---------- Lettura ----------
function Update-Dati {
  if ([Libreria]::Versione -ne $script:versione) { $script:versione = [Libreria]::Versione; Show-Playlist }
  [Libreria]::Scade(); $avviso = [Libreria]::Messaggio
  $s = $null; try { $s = Get-Spotify } catch { $script:gestore = $null }
  $script:sessione = $s
  if (-not $s) {
    if ($script:chiave -ne '-') { $script:chiave = '-'; Set-Suona $false; $script:durata = 0.0; $script:pos = 0.0; Set-Testo 'Spotify è chiuso' 'Premi play per aprirlo'; Set-Copertina $null; Show-Recenti; Show-Tempo; Set-Acceso $n.Casuale $false; Set-Acceso $n.Ripeti $false }
    $n.Stato.Text = $(if ($avviso) { $avviso } else { 'Spotify' }); return
  }
  $i = $s.GetPlaybackInfo(); $t = $s.GetTimelineProperties(); $si = "$($i.PlaybackStatus)" -eq 'Playing'
  $b = Wait-Risposta ($s.TryGetMediaPropertiesAsync()) $tB
  if ($b -and $b.Title) {
    $c = "$($b.Title)|$($b.Artist)"
    if ($c -ne $script:chiave) { $script:chiave = $c; $script:tentativi = 0; $script:conCopertina = $false
      $script:spot = -not $b.Artist -or $b.Title -match '^(\W|Spotify|Advertisement|Pubblicità)$'   # le pubblicità non hanno un vero titolo
      if ($script:spot) { Set-Testo 'Pubblicità' 'La musica torna tra poco' } else { Set-Testo $b.Title $b.Artist }; Show-Recenti }
    # La copertina arriva un attimo dopo il titolo: si aspetta un giro, poi si riprova qualche volta.
    if (-not $script:conCopertina -and $script:tentativi -lt 8) {
      $script:tentativi++
      if ($script:tentativi -ge 2 -and $b.Thumbnail) { try { $img = Get-Copertina $b.Thumbnail; if ($img.Length -gt 500) { Set-Copertina (New-Immagine $img); $script:conCopertina = $true; if (-not $script:spot) { Add-Recente $b.Title $b.Artist $img } } } catch {} }
      if ($script:tentativi -eq 8 -and -not $script:conCopertina) { Set-Copertina $null }
    }
  }
  if ((Get-Date) -lt $script:fermoFino) { return }
  Set-Suona $si; $n.Stato.Text = $(if ($avviso) { $avviso } elseif ($si) { 'In riproduzione su Spotify' } else { 'In pausa su Spotify' })
  $script:durata = $t.EndTime.TotalSeconds; $script:pos = $t.Position.TotalSeconds; $script:quando = $t.LastUpdatedTime.LocalDateTime
  Set-Acceso $n.Casuale ([bool]$i.IsShuffleActive); $rip = "$($i.AutoRepeatMode)"; Set-Acceso $n.Ripeti ($rip -in 'Track', 'List'); $n.Ripeti.Child.Text = [string][char]$(if ($rip -eq 'Track') { 0xE8ED } else { 0xE8EE })
  Show-Tempo
}
$presto = New-Object Windows.Threading.DispatcherTimer; $presto.Interval = [TimeSpan]::FromMilliseconds(350); $presto.Add_Tick({ $presto.Stop(); try { Update-Dati } catch {} })
function Add-Clic($tasto, $azione) {
  $tasto.Tag = $azione
  $tasto.Add_MouseLeftButtonDown({ param($s, $e) $e.Handled = $true; if (-not $script:sessione) { Open-Spotify; return }; try { & $s.Tag $script:sessione } catch { $script:gestore = $null }; $presto.Stop(); $presto.Start() })
}
Add-Clic $n.Suona { param($s) [void]$s.TryTogglePlayPauseAsync(); if ($script:suona) { $script:pos += ((Get-Date) - $script:quando).TotalSeconds }; $script:quando = Get-Date; Set-Suona (-not $script:suona) }
Add-Clic $n.Prima { param($s) [void]$s.TrySkipPreviousAsync() }
Add-Clic $n.Dopo { param($s) [void]$s.TrySkipNextAsync() }
Add-Clic $n.Casuale { param($s) [void]$s.TryChangeShuffleActiveAsync(-not $s.GetPlaybackInfo().IsShuffleActive) }
Add-Clic $n.Ripeti { param($s) $r = "$($s.GetPlaybackInfo().AutoRepeatMode)"; $dopo = $(if ($r -eq 'None') { 'List' } elseif ($r -eq 'List') { 'Track' } else { 'None' }); [void]$s.TryChangeAutoRepeatModeAsync([Enum]::Parse($tipoRipeti, $dopo)) }
$n.Linea.Add_MouseLeftButtonDown({ param($s, $e) $e.Handled = $true
  if (-not $script:sessione -or $script:durata -le 0) { return }
  $f = [Math]::Max(0, [Math]::Min(1, $e.GetPosition($n.Linea).X / 262)); $script:pos = $f * $script:durata; $script:quando = Get-Date; $script:fermoFino = (Get-Date).AddSeconds(1.2)
  try { [void]$script:sessione.TryChangePlaybackPositionAsync([long]($script:pos * 1e7)) } catch {}; Show-Tempo })
$n.Cornice.Add_MouseLeftButtonDown({ param($s, $e) if ($e.ClickCount -eq 2) { $e.Handled = $true; Open-Spotify } })

# ---------- Finestra ----------
function Set-Scala([double]$s) { $script:scala = [Math]::Max(0.45, [Math]::Min(2.2, $s)); $w.Width = $W0 * $script:scala; $w.Height = $H0 * $script:scala }
function Save-Stato { [IO.File]::WriteAllText($posFile, ([int]$w.Left, [int]$w.Top, $script:scala.ToString('0.000', $ic) -join ';')) }
function Test-Visibile($l, $t) { $p = New-Object Drawing.Point ([int]$l + 40), ([int]$t + 40); [bool]([Windows.Forms.Screen]::AllScreens | Where-Object { $_.Bounds.Contains($p) }) }
function Set-Accanto {   # a destra del widget "Uso delle AI", se c'e'
  $v = [Sfondo]::Dove('Widget Uso Claude Code'); if ($v -and (Test-Visibile ($v[2] + 12) $v[1])) { $w.Left = $v[2] + 12; $w.Top = $v[1]; return }
  try { $q = [IO.File]::ReadAllText((Join-Path $env:LOCALAPPDATA 'UsoClaudeCode-posizione.txt')).Trim().Split(';'); $l = [double]$q[0] + 400 * [double]::Parse($q[2], $ic) + 12; if (Test-Visibile $l $q[1]) { $w.Left = $l; $w.Top = [double]$q[1]; return } } catch {}
  $a = [Windows.SystemParameters]::WorkArea; $w.Left = $a.Right - $w.Width - 16; $w.Top = $a.Top + 16
}
# Posto e misura di partenza
function Set-Posto { Set-Scala 0.770; Set-Accanto }
$w.WindowStartupLocation = 'Manual'; Set-Posto
try { $q = [IO.File]::ReadAllText($posFile).Trim().Split(';'); Set-Scala ([double]::Parse($q[2], $ic)); if (Test-Visibile $q[0] $q[1]) { $w.Left = [double]$q[0]; $w.Top = [double]$q[1] } else { Set-Accanto } } catch {}
$w.Add_SourceInitialized({ [Sfondo]::Aggancia($w) })
$w.Add_MouseLeftButtonDown({ $l0 = $w.Left; $t0 = $w.Top; $w.DragMove(); if ($w.Left -ne $l0 -or $w.Top -ne $t0) { Save-Stato } })
# La misura resta bloccata finche' non si spunta "Cambia misura" nel menu (a ogni avvio e' di nuovo bloccata)
$script:sblocco = $false; $n.Presa.Visibility = 'Collapsed'
$n.Presa.Add_DragDelta({ param($s, $e) Set-Scala ($script:scala + [Math]::Max($e.HorizontalChange / $W0, $e.VerticalChange / $H0)) })
$n.Presa.Add_DragCompleted({ Save-Stato })
$salva = New-Object Windows.Threading.DispatcherTimer; $salva.Interval = [TimeSpan]::FromMilliseconds(600); $salva.Add_Tick({ $salva.Stop(); Save-Stato })
$w.Add_MouseWheel({ param($s, $e) if (-not $script:sblocco) { return }; Set-Scala ($script:scala * $(if ($e.Delta -gt 0) { 1.06 } else { 1 / 1.06 })); $salva.Stop(); $salva.Start() })
$menu = New-Object Windows.Controls.ContextMenu
function Add-Voce($nome, $azione) { $v = New-Object Windows.Controls.MenuItem; $v.Header = $nome; $v.Add_Click($azione); [void]$menu.Items.Add($v) }
Add-Voce 'Apri Spotify' { Open-Spotify }
$cambia = New-Object Windows.Controls.MenuItem -Property @{ Header = 'Cambia misura (rotella o angolo)'; IsCheckable = $true }
$cambia.Add_Click({ $script:sblocco = $cambia.IsChecked; $n.Presa.Visibility = $(if ($script:sblocco) { 'Visible' } else { 'Collapsed' }) }); [void]$menu.Items.Add($cambia)
Add-Voce 'Rimetti al suo posto' { Set-Posto; Save-Stato }
Add-Voce 'Mostra le playlist nascoste' { $script:nascoste = @(); Save-Scelte }
Add-Voce 'Chiudi il widget' { $w.Close() }
$w.ContextMenu = $menu
$guarda = New-Object Windows.Threading.DispatcherTimer; $guarda.Interval = [TimeSpan]::FromSeconds(1); $guarda.Add_Tick({ try { Update-Dati } catch { if ($env:SPOTIFY_WIDGET_PROVA) { Add-Content (Join-Path $dati 'errori.txt') "$_ $($_.ScriptStackTrace)" } } }); $guarda.Start()
$w.Add_Loaded({ Show-Recenti; [Libreria]::Aggiorna($false); try { Update-Dati } catch { if ($env:SPOTIFY_WIDGET_PROVA) { Add-Content (Join-Path $dati 'errori.txt') "$_ $($_.ScriptStackTrace)" } } })
[void]$w.ShowDialog()
