using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Automation;
using System.Web.Script.Serialization;

namespace MyLifeGraph {
    public sealed class WindowRule {
        public int[] weekdays {get;set;}
        public int startMinute {get;set;}
        public int endMinute {get;set;}
        public bool Active(DateTime now) {
            var day = ((int)now.DayOfWeek + 6) % 7 + 1;
            var minute = now.Hour*60 + now.Minute;
            if (startMinute < endMinute)
                return weekdays.Contains(day) && minute >= startMinute && minute < endMinute;
            return (weekdays.Contains(day) && minute >= startMinute) ||
                (weekdays.Contains(day == 1 ? 7 : day-1) && minute < endMinute);
        }
    }

    public sealed class Plan {
        public string id {get;set;}
        public string name {get;set;}
        public string icon {get;set;}
        public bool enabled {get;set;}
        public bool always {get;set;}
        public bool focus {get;set;}
        public int budgetMinutes {get;set;}
        public long untilEpochMs {get;set;}
        public long pausedUntil {get;set;}
        public WindowRule[] windows {get;set;}
        public string[] apps {get;set;}
        public string[] sites {get;set;}
        public bool Valid() {
            return !String.IsNullOrWhiteSpace(id) && id.Length<=100 &&
                !String.IsNullOrWhiteSpace(name) && name.Length<=60 && icon!=null &&
                !focus && budgetMinutes==0 && pausedUntil==0 && untilEpochMs>=0 &&
                windows!=null && windows.Length<=12 && windows.All(w=> w!=null && w.weekdays!=null &&
                    w.weekdays.Length>0 && w.weekdays.All(d=>d>=1 && d<=7) &&
                    w.startMinute>=0 && w.startMinute<1440 && w.endMinute>=0 && w.endMinute<1440 &&
                    w.startMinute!=w.endMinute) &&
                (always || untilEpochMs>0 || windows.Length>0) &&
                apps!=null && sites!=null && apps.Length+sites.Length>0 &&
                apps.Length<=500 && sites.Length<=500 && apps.All(Blocking.Safe) &&
                sites.All(s=> s!=null && s.Length<=1277 && !s.Contains("//") &&
                    Regex.IsMatch(s, @"^[a-z0-9.-]+\.[a-z0-9-]+(?:/[^\s?#\\]*)?$") && Blocking.Matches(s,s));
        }
        public bool Active(DateTimeOffset now) {
            long ms = now.ToUnixTimeMilliseconds();
            return enabled && pausedUntil<=ms && (always || untilEpochMs>ms || windows.Any(w=>w.Active(now.LocalDateTime)));
        }
    }

    public sealed class Preferences {
        public int revision {get;set;}
        public bool enabled {get;set;}
        public Plan[] plans {get;set;}
        public Preferences() { plans = new Plan[0]; }
        public bool Valid() {
            return revision>=0 && plans!=null && plans.Length<=100 && plans.All(p=>p!=null && p.Valid()) &&
                plans.Select(p=>p.id).Distinct().Count()==plans.Length;
        }
    }

    internal sealed class Blocking : IDisposable {
        [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
        [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr handle, out int id);
        [DllImport("user32.dll")] static extern bool ShowWindowAsync(IntPtr handle,int command);
        [DllImport("user32.dll")] static extern bool IsIconic(IntPtr handle);
        [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr handle);
        internal static bool IsForeground(IntPtr window) {
            return window!=IntPtr.Zero && window==GetForegroundWindow() && IsWindowVisible(window) && !IsIconic(window);
        }
        static readonly HashSet<string> Excluded = new HashSet<string>(StringComparer.OrdinalIgnoreCase) {
            "MyLifeGraph","my_life_graph","MyLifeGraph.Auth","MyLifeGraph.Blocking","MyLifeGraph-Windows-x64-Setup",
            "explorer","SystemSettings","Taskmgr","winlogon","consent","LockApp","LogonUI",
            "dwm","SearchHost","StartMenuExperienceHost","TextInputHost","ShellExperienceHost","ApplicationFrameHost",
            "SecurityHealthSystray","CredentialUIBroker","WindowsSecurity","msedgewebview2","Narrator","osk","Magnify",
            "RuntimeBroker","System","ctfmon","sihost","phoneexperiencehost","SecHealthUI","smartscreen"
        };
        static readonly string[] Browsers = {"chrome","msedge","brave"};
        static readonly int Current = Process.GetCurrentProcess().Id;
        static readonly string SystemDir = Environment.GetFolderPath(Environment.SpecialFolder.Windows) + "\\";
        public static bool Safe(string name) {
            return !String.IsNullOrWhiteSpace(name) && name.Length<200 &&
                name.IndexOfAny(Path.GetInvalidFileNameChars())<0 && !Excluded.Contains(name);
        }
        static Uri ParseAddress(string url) {
            if (String.IsNullOrWhiteSpace(url)) return null;
            // Chromium often hides the scheme. Ignore queries and fragments before
            // interpreting a scheme so redirect parameters cannot change the host.
            int suffix=url.IndexOfAny(new[]{'?','#'});
            if (suffix>=0) url=url.Substring(0,suffix);
            // Legacy .NET Framework Uri decodes escaped slashes into path
            // separators. Protect them and literal percent escapes separately.
            if (url.IndexOf('%')>=0)
                url=Regex.Replace(url,@"%(25|2[fF]|5[cC])",m=>"%25"+m.Groups[1].Value.ToUpperInvariant());
            Uri uri;
            if (!Uri.TryCreate(url.Contains("://") ? url : "https://"+url, UriKind.Absolute,out uri) ||
                (uri.Scheme!="http" && uri.Scheme!="https") || !String.IsNullOrEmpty(uri.UserInfo)) return null;
            return uri;
        }
        public static bool Matches(string url,string rule) {
            return Matches(ParseAddress(url),rule);
        }
        static bool Matches(Uri uri,string rule) {
            if (uri==null || String.IsNullOrWhiteSpace(rule)) return false;
            var index=rule.IndexOf('/');
            string domain=index<0?rule:rule.Substring(0,index);
            string host=uri.IdnHost.TrimEnd('.');
            if (!host.Equals(domain,StringComparison.OrdinalIgnoreCase) &&
                !host.EndsWith("."+domain,StringComparison.OrdinalIgnoreCase)) return false;
            if (index<0) return true;
            var prefix=rule.Substring(index);
            var path=uri.AbsolutePath.Replace("%252F","%2F").Replace("%255C","%5C").Replace("%2525","%25");
            return path==prefix || path.StartsWith(prefix+"/",StringComparison.Ordinal);
        }
        // Never walk page documents, inspect page content, search edits, or store visited addresses.
        static string Address(AutomationElement parent, ref int remaining, int depth, ref int toolbarBottom) {
            if (depth>12 || remaining<=0) return null;
            var walk = TreeWalker.ControlViewWalker;
            for (var item=walk.GetFirstChild(parent);item!=null && remaining-->0;item=walk.GetNextSibling(item)) {
                var current=item.Current;
                if(current.ControlType==ControlType.Document || current.ControlType==ControlType.Tab ||
                   current.ControlType==ControlType.List || current.ControlType==ControlType.Menu ||
                   current.IsOffscreen) continue;
                if(current.ControlType==ControlType.Edit) {
                    if(current.IsPassword || current.HasKeyboardFocus ||
                       !(current.ClassName=="OmniboxViewViews" || current.AutomationId=="addressEditBox" ||
                         current.AutomationId=="addressBar")) continue;
                    object pattern;
                    if(item.TryGetCurrentPattern(ValuePattern.Pattern,out pattern)) {
                        toolbarBottom=(int)Math.Ceiling(current.BoundingRectangle.Bottom);
                        return ((ValuePattern)pattern).Current.Value;
                    }
                    continue;
                }
                string result = Address(item,ref remaining,depth+1,ref toolbarBottom);
                if (result!=null) return result;
            }
            return null;
        }
        static bool Usable(Process process) {
            if(process.Id==Current || !Safe(process.ProcessName) || process.MainWindowHandle==IntPtr.Zero) return false;
            var path=process.MainModule.FileName;
            return !path.StartsWith(@"\\",StringComparison.Ordinal) &&
                !path.StartsWith(SystemDir,StringComparison.OrdinalIgnoreCase);
        }
        public static object Catalog() {
            var seen=new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            var results = new List<object>();
            foreach (var p in Process.GetProcesses()) using(p) {
                try {
                    if (!Usable(p) || !seen.Add(p.ProcessName)) continue;
                    string icon=null;
                    try {
                        using(var source=Icon.ExtractAssociatedIcon(p.MainModule.FileName))
                        using(var bitmap=source.ToBitmap())
                        using(var stream=new MemoryStream()) {
                            bitmap.Save(stream,System.Drawing.Imaging.ImageFormat.Png);
                            icon=Convert.ToBase64String(stream.ToArray());
                        }
                    } catch(Exception) { /* allow an icon fallback */ }
                    results.Add(new {packageName=p.ProcessName,label=p.ProcessName,category="Other",icon=icon});
                } catch(Exception) { /* protected or exited */ }
            }
            return new {apps=results};
        }

        readonly Timer timer;
        readonly Action<IntPtr,int,int> cover;
        [StructLayout(LayoutKind.Sequential)]
        struct Edges { public int Left,Top,Right,Bottom; }
        [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr window,out Edges bounds);
        public static Rectangle SiteBounds(IntPtr window,int top) {
            Edges rect;
            if(!IsForeground(window) ||
                !GetWindowRect(window,out rect) || top<=rect.Top || top>=rect.Bottom) return Rectangle.Empty;
            return Rectangle.FromLTRB(rect.Left,top,rect.Right,rect.Bottom);
        }
        internal static bool DenyApp(Plan[] active,string app) {
            return Safe(app) && active.Any(p=>p.apps.Contains(app,StringComparer.OrdinalIgnoreCase));
        }
        internal static bool DenySite(Plan[] active,string address) {
            var uri=ParseAddress(address);
            return uri!=null && active.Any(p=>p.sites.Any(s=>Matches(uri,s)));
        }
        volatile Preferences preferences;
        readonly string file;
        int working;
        bool failed;
        public Blocking(string dir,Action<IntPtr,int,int> coverSite=null) {
            cover=coverSite;
            file=Path.Combine(dir,"plans.json");
            preferences=new Preferences();
            if(File.Exists(file)) try {
                preferences=Parse(File.ReadAllText(file));
            } catch(Exception) { failed=true; preferences=new Preferences(); }
            timer=new Timer(Tick,null,Timeout.Infinite,Timeout.Infinite);
            Schedule();
        }
        static Preferences Parse(string json) {
            var value=new JavaScriptSerializer().Deserialize<Preferences>(json);
            if(value==null || !value.Valid()) throw new InvalidDataException();
            return value;
        }
        public Preferences Status() {
            if(failed) throw new InvalidDataException();
            return preferences;
        }
        public Preferences Save(string json, Func<bool> approve) {
            var next=Parse(json);
            if(next.revision!=Status().revision) throw new InvalidOperationException();
            next.enabled &= next.plans.Length>0;
            if(next.enabled && (!preferences.enabled || (next.plans.Any(p=>p.sites.Length>0) &&
                !preferences.plans.Any(p=>p.sites.Length>0))) && !approve()) throw new OperationCanceledException();
            next.revision=checked(next.revision+1);
            var temp=file+".new";
            File.WriteAllText(temp,new JavaScriptSerializer().Serialize(next));
            if(File.Exists(file)) File.Replace(temp,file,null);
            else File.Move(temp,file);
            preferences=next;
            Schedule();
            return next;
        }
        void Schedule() {
            if(preferences.enabled && cover!=null)timer.Change(0,600);
            else timer.Change(Timeout.Infinite,Timeout.Infinite);
        }
        void Tick(object ignored) {
            if(Interlocked.Exchange(ref working,1)!=0) return;
            IntPtr covered=IntPtr.Zero;
            int bottom=0;
            var snapshot=preferences;
            try {
                if(!snapshot.enabled)return;
                var now=DateTimeOffset.Now;
                var active=snapshot.plans.Where(p=>p.Active(now)).ToArray();
                if (active.Length==0) return;
                var window=GetForegroundWindow();
                if(!IsForeground(window))return;
                int id;
                GetWindowThreadProcessId(window,out id);
                if (id==Current || id<=0)return;
                using(var process=Process.GetProcessById(id)) {
                    var app=process.ProcessName;
                    bool denied=DenyApp(active,app);
                    bool checkSite=Browsers.Contains(app,StringComparer.OrdinalIgnoreCase) && active.Any(p=>p.sites.Length>0);
                    if ((!denied && !checkSite) || !Usable(process))return;
                    if (!denied && checkSite) {
                        int budget=140;
                        var address=Address(AutomationElement.FromHandle(window),ref budget,0,ref bottom);
                        if (String.IsNullOrWhiteSpace(address)) return;
                        denied=DenySite(active,address);
                    }
                    int still;
                    GetWindowThreadProcessId(window,out still);
                    if (denied && id==still && preferences==snapshot && !process.HasExited &&
                        IsForeground(window) && (DateTimeOffset.Now-now).TotalMilliseconds<900)
                    {
                        if(checkSite && !DenyApp(active,app)) covered=window;
                        else ShowWindowAsync(window,6);
                    }
                }
            } catch(Exception) { /* no action on unavailable windows or address bars */ }
            finally {
                try { cover(covered,bottom,snapshot.revision); }
                finally { Interlocked.Exchange(ref working,0); }
            }
        }
        public void Dispose() {preferences=new Preferences(); timer.Dispose();}
    }
}
