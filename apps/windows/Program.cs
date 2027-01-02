using System;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Windows.Forms;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

namespace MyLifeGraph {
    internal sealed partial class App : Form {
        const string Origin = "https://mylifegraph.local";
        readonly WebView2 guest = new WebView2();
        readonly WebView2 device = new WebView2();
        readonly WebView2 account = new WebView2();
        Task<CoreWebView2Environment> localEnvironment;
        readonly string scenario;
        readonly string dir;
        readonly bool smoke;
        readonly Blocking blocking;
        readonly JavaScriptSerializer json = new JavaScriptSerializer {MaxJsonLength=8000000};
        bool saving;
        App(string test) {
            scenario=test;
            smoke=test!=null;
            dir=smoke?Path.Combine(Environment.CurrentDirectory,"windows-smoke",Guid.NewGuid().ToString("N")):
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"MyLifeGraph","Windows");
            Directory.CreateDirectory(dir);
            blocking=new Blocking(dir,smoke ? null : new Action<IntPtr,int,int>(Cover));
            Text="MyLifeGraph";
            var area=Screen.PrimaryScreen.WorkingArea;
            using(var g=Graphics.FromHwnd(IntPtr.Zero)) {
                var scale=g.DpiX/96f;
                MinimumSize=new Size(Math.Min(area.Width,(int)(480*scale)),Math.Min(area.Height,(int)(460*scale)));
                Size=new Size(Math.Min((int)(1210*scale),(int)(area.Width*0.94)),
                    Math.Min((int)(850*scale),(int)(area.Height*0.94)));
            }
            StartPosition=FormStartPosition.CenterScreen;
            BackColor=Color.FromArgb(16,18,29);
            Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            BuildTabs();
            Shown+=async (sender,ev)=>{
                await SelectTab(scenario=="--smoke"?guest:scenario=="--smoke-blocking"?device:account);
            };
            check.Tick+=(sender,ev)=>{
                if(DateTime.UtcNow.Ticks>expires || Blocking.SiteBounds(browser,toolbar)!=lastBounds)HideCover();
            };
            FormClosed+=(sender,ev)=>{CancelLogin();blocking.Dispose();check.Dispose();shield.Dispose();};
        }

        // The non-activating cover leaves the browser's own tab strip and URL bar usable.
        sealed class SiteCover : Form {
            protected override bool ShowWithoutActivation { get {return true;} }
            protected override CreateParams CreateParams {
                get { var p=base.CreateParams; p.ExStyle|=0x08000000; return p; }
            }
            public SiteCover() {
                ShowInTaskbar=false;
                TopMost=true;
                FormBorderStyle=FormBorderStyle.None;
                BackColor=Color.FromArgb(21,23,35);
                Controls.Add(new Label {
                    Text="Website blocked\r\n\r\nSwitch tabs or enter another address.",
                    Font=new Font("Segoe UI",15),ForeColor=Color.FromArgb(228,231,247),
                    TextAlign=ContentAlignment.MiddleCenter,Dock=DockStyle.Fill
                });
            }
        }
        readonly SiteCover shield=new SiteCover();
        readonly System.Windows.Forms.Timer check=new System.Windows.Forms.Timer{Interval=80};
        IntPtr browser;
        Rectangle lastBounds;
        int toolbar;
        long expires;
        void HideCover() {
            check.Stop();
            shield.Hide();
        }
        void Cover(IntPtr window,int top,int revision) {
            var expiry=DateTime.UtcNow.AddSeconds(1.5).Ticks;
            if(!IsHandleCreated || IsDisposed)return;
            try {
                BeginInvoke(new Action(()=>{
                    var bounds=Blocking.SiteBounds(window,top);
                    if(IsDisposed || shield.IsDisposed)return;
                    var current=blocking.Status();
                    if(bounds.IsEmpty || !current.enabled || current.revision!=revision || DateTime.UtcNow.Ticks>=expiry) {
                        HideCover();
                        return;
                    }
                    browser=window;lastBounds=bounds;toolbar=top;expires=expiry;
                    shield.Bounds=bounds;
                    if(!shield.Visible)shield.Show();
                    check.Start();
                }));
            } catch(InvalidOperationException) { }
        }

        static bool Local(string url) {
            Uri uri;
            return Uri.TryCreate(url,UriKind.Absolute,out uri) &&
                uri.GetLeftPart(UriPartial.Authority)==Origin &&
                (uri.AbsolutePath=="/" || uri.AbsolutePath=="/index.html");
        }
        bool LocalView(CoreWebView2 core) {
            return !IsDisposed && core!=null && (core==guest.CoreWebView2 || core==device.CoreWebView2)
                && Local(core.Source);
        }
        void Fail(string reason) {
            if(smoke) File.WriteAllText("smoke-result.txt",reason);
            else MessageBox.Show("Could not start MyLifeGraph. Check Microsoft Edge WebView2 and the app files.",Text);
            Environment.ExitCode=1;
            Close();
        }
        const string Bridge = @"(() => {
            if(window.top !== window || location.origin !== 'https://mylifegraph.local') return;
            let seq=0;
            const pending = new Map();
            chrome.webview.addEventListener('message', e => {
                const {id,result} = e.data;
                if(!pending.has(id))return;
                pending.get(id)(JSON.stringify(result)); pending.delete(id);
            });
            Object.defineProperty(window,'mlgWindows',{value:(name,data)=>new Promise(resolve=>{
                const id=++seq;
                pending.set(id,resolve);
                setTimeout(()=>{if(pending.delete(id)) resolve(JSON.stringify({error:'Request timed out. Reload plans.'}));},120000);
                chrome.webview.postMessage({id,name,data});
            })});
        })();";
        async Task OpenLocal(WebView2 view) {
            if(localEnvironment==null)
                localEnvironment=CoreWebView2Environment.CreateAsync(null,Path.Combine(dir,"Profile"));
            var env=await localEnvironment;
            await view.EnsureCoreWebView2Async(env);
            var core=view.CoreWebView2;
            Configure(core,false);
            core.SetVirtualHostNameToFolderMapping("mylifegraph.local",Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"ui"),
                CoreWebView2HostResourceAccessKind.Deny);
            core.NavigationStarting+=(s,e)=>{e.Cancel=!Local(e.Uri);};
            // NavigationStarting covers documents only. The guest bundle also
            // ships its renderer and fonts locally, so it needs no remote assets.
            core.AddWebResourceRequestedFilter("https://*",CoreWebView2WebResourceContext.All);
            core.AddWebResourceRequestedFilter("http://*",CoreWebView2WebResourceContext.All);
            core.WebResourceRequested+=(s,e)=>{
                if(!e.Request.Uri.StartsWith(Origin+"/",StringComparison.Ordinal))
                    e.Response=env.CreateWebResourceResponse(null,403,"Forbidden","");
            };
            core.NewWindowRequested+=(s,e)=>{e.Handled=true;};
            core.DownloadStarting+=(s,e)=>{e.Cancel=true;};
            core.PermissionRequested+=(s,e)=>{e.State=CoreWebView2PermissionState.Deny;};
            core.WebMessageReceived+=Message;
            await core.AddScriptToExecuteOnDocumentCreatedAsync(Bridge);
            if(smoke && scenario!="--smoke-account")WatchSmoke(core,false);
            core.Navigate(Origin+"/index.html"+(view==device?"#/device-blocking":""));
        }
        private sealed class Request {
            public int id {get;set;}
            public string name {get;set;}
            public string data {get;set;}
        }

        async void Message(object sender, CoreWebView2WebMessageReceivedEventArgs e) {
            var core=sender as CoreWebView2;
            if(!Local(e.Source) || !LocalView(core) || e.WebMessageAsJson.Length>2000000)return;
            Request req;
            try {req=json.Deserialize<Request>(e.WebMessageAsJson);}
            catch(Exception){return;}
            if(req==null || req.id<=0)return;
            object result;
            try {
                switch(req.name){
                    case "catalog": result=await Task.Run(()=>Blocking.Catalog());break;
                    case "status": result=blocking.Status();break;
                    case "save":
                        if(smoke || saving)throw new InvalidOperationException();
                        saving=true;
                        try {
                            await Task.Yield();
                            if(!LocalView(core) || active==null || active.CoreWebView2!=core)return;
                            result=blocking.Save(req.data,()=>MessageBox.Show(this,
                                "Minimize selected apps and cover blocked pages while MyLifeGraph is open? Only the active browser address is checked. No browsing history is saved.",
                                "Enable Windows blocking",MessageBoxButtons.OKCancel,MessageBoxIcon.Information)==DialogResult.OK);
                            HideCover();
                        } finally {saving=false;}
                        break;
                    default:return;
                }
            } catch(OperationCanceledException) { result=new {cancelled=true}; }
            catch(Exception) {result=new {error="Could not save your plan. Check the rules and retry."};}
            if(!LocalView(core))return;
            try {core.PostWebMessageAsJson(json.Serialize(new {id=req.id,result=result}));}
            catch(Exception) { /* navigation or closing */ }
        }
        [STAThread] static void Main(string[] args) {
            string test=args.FirstOrDefault(x=>x=="--smoke" || x=="--smoke-account" || x=="--smoke-blocking" || x=="--smoke-auth");
            bool first;
            using(var mutex=new Mutex(true,test!=null?"Local\\MyLifeGraph.Test":"Local\\MyLifeGraph.Windows",out first)) {
                if(!first) {
                    if(test!=null)Environment.ExitCode=2;
                    else MessageBox.Show("MyLifeGraph is already running. Close it before opening a new version.","MyLifeGraph");
                    return;
                }
                Application.EnableVisualStyles();
                Application.SetCompatibleTextRenderingDefault(false);
                Application.Run(new App(test));
            }
        }
    }
}
