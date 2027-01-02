using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows.Forms;
using Microsoft.Win32.SafeHandles;

namespace MyLifeGraph {
    // Only the Flutter process owns these pipes. No address, port or credentials
    // are needed. Smoke runs have no rule store, process catalog or monitor.
    internal sealed class BlockingProtocol {
        [DllImport("kernel32.dll")] static extern IntPtr GetStdHandle(int id);
        sealed class Request {
            public int id {get;set;}
            public string name {get;set;}
            public string data {get;set;}
        }
        readonly JavaScriptSerializer json = new JavaScriptSerializer {MaxJsonLength=8000000};
        readonly Blocking rules;
        readonly Func<bool> approve;
        readonly Action hide;

        internal BlockingProtocol(Blocking rules,Func<bool> approve,Action hide) {
            this.rules=rules;
            this.approve=approve;
            this.hide=hide;
        }

        internal string Reply(string line) {
            int id=0;
            object result;
            try {
                if(line.Length>2000000)throw new InvalidDataException();
                var request=json.Deserialize<Request>(line);
                if(request.id<=0)throw new InvalidDataException();
                id=request.id;
                switch(request.name) {
                    case "status":
                        result=rules==null ? new Preferences() : rules.Status();
                        break;
                    case "catalog":
                        result=rules==null ? new {apps=new object[0]} : Blocking.Catalog();
                        break;
                    case "save":
                        if(rules==null)throw new InvalidOperationException();
                        result=rules.Save(request.data,approve);
                        hide();
                        break;
                    default:throw new InvalidDataException();
                }
            } catch(OperationCanceledException) { result=new {cancelled=true}; }
              catch(Exception) { result=new {error=true}; }
            return json.Serialize(new {id=id,result=result});
        }

        internal void Serve() {
            var encoding=new UTF8Encoding(false,true);
            // .NET Framework's console reader can stall after the first read
            // from Dart's Windows pipes. Read the redirected handles directly.
            using(var reader=new FileStream(new SafeFileHandle(GetStdHandle(-10),false),FileAccess.Read))
            using(var writer=new FileStream(new SafeFileHandle(GetStdHandle(-11),false),FileAccess.Write))
            using(var input=new StreamReader(reader,encoding))
            using(var output=new StreamWriter(writer,encoding) {AutoFlush=true}) {
                string line;
                while((line=input.ReadLine())!=null)output.WriteLine(Reply(line));
            }
        }
    }

    // The non-activating cover leaves the browser's own tab strip and URL bar usable.
    internal sealed class SiteCover : Form {
        readonly System.Windows.Forms.Timer check=new System.Windows.Forms.Timer{Interval=80};
        IntPtr browser;
        Rectangle lastBounds;
        int toolbar;
        long expires;
        internal Blocking Rules;

        protected override bool ShowWithoutActivation { get {return true;} }
        protected override CreateParams CreateParams {
            get { var p=base.CreateParams; p.ExStyle|=0x08000000; return p; }
        }
        internal SiteCover() {
            ShowInTaskbar=false;
            TopMost=true;
            FormBorderStyle=FormBorderStyle.None;
            BackColor=Color.FromArgb(21,23,35);
            Controls.Add(new Label {
                Text="Website blocked\r\n\r\nSwitch tabs or enter another address.",
                Font=new Font("Segoe UI",15),ForeColor=Color.FromArgb(228,231,247),
                TextAlign=ContentAlignment.MiddleCenter,Dock=DockStyle.Fill
            });
            check.Tick+=(sender,ev)=>{
                if(DateTime.UtcNow.Ticks>expires || Blocking.SiteBounds(browser,toolbar)!=lastBounds)HideCover();
            };
        }
        protected override void Dispose(bool disposing) {
            if(disposing)check.Dispose();
            base.Dispose(disposing);
        }
        internal void HideCover() {
            check.Stop();
            Hide();
        }
        internal void Cover(IntPtr window,int top,int revision) {
            var expiry=DateTime.UtcNow.AddSeconds(1.5).Ticks;
            if(!IsHandleCreated || IsDisposed)return;
            try {
                BeginInvoke(new Action(()=>{
                    if(IsDisposed)return;
                    var bounds=Blocking.SiteBounds(window,top);
                    var current=Rules.Status();
                    if(bounds.IsEmpty || !current.enabled || current.revision!=revision || DateTime.UtcNow.Ticks>=expiry) {
                        HideCover();
                        return;
                    }
                    browser=window;lastBounds=bounds;toolbar=top;expires=expiry;
                    Bounds=bounds;
                    if(!Visible)Show();
                    check.Start();
                }));
            } catch(InvalidOperationException) { /* closing */ }
        }
    }

    internal static class BlockingHost {
        sealed class Owner : IWin32Window {
            public IntPtr Handle {get;set;}
        }
        static bool Confirm(Process parent) {
            parent.Refresh();
            var owner=new Owner {Handle=parent.MainWindowHandle};
            return Blocking.IsForeground(owner.Handle) && MessageBox.Show(owner,
                "Minimize selected apps and cover blocked pages while MyLifeGraph is open? Only the active browser address is checked. No browsing history is saved.",
                "Enable Windows blocking",MessageBoxButtons.OKCancel,MessageBoxIcon.Information,
                MessageBoxDefaultButton.Button2)==DialogResult.OK;
        }

        [STAThread] static int Main(string[] args) {
            int parentId;
            if(args.Length!=2 || !Int32.TryParse(args[1],out parentId) || parentId<=0 ||
                (args[0]!="--blocking" && args[0]!="--smoke-blocking"))return 2;
            try {
                using(var parent=Process.GetProcessById(parentId)) {
                    // Closing Flutter must stop enforcement even during a modal
                    // permission prompt, a blocked read or a slow catalog query.
                    parent.Exited+=(sender,e)=>Environment.Exit(0);
                    parent.EnableRaisingEvents=true;
                    if(parent.HasExited)return 0;
                    if(!Console.IsInputRedirected || !Console.IsOutputRedirected)return 2;
                    string dir=null;
                    if(args[0]=="--blocking") {
                        var expected=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"my_life_graph.exe");
                        if(!String.Equals(parent.MainModule.FileName,expected,StringComparison.OrdinalIgnoreCase))return 2;
                        var local=Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
                        if(!Path.IsPathRooted(local))return 1;
                        dir=Path.Combine(local,"MyLifeGraph","Windows");
                        Directory.CreateDirectory(dir);
                    }
                    Application.EnableVisualStyles();
                    Application.SetCompatibleTextRenderingDefault(false);
                    using(var cover=new SiteCover()) {
                        // Create the hidden dispatcher on this STA before any timer can post to it.
                        if(cover.Handle==IntPtr.Zero)return 1;
                        using(var rules=dir==null ? null : new Blocking(dir,cover.Cover)) {
                            cover.Rules=rules;
                            var protocol=new BlockingProtocol(rules,
                                ()=>(bool)cover.Invoke(new Func<bool>(()=>Confirm(parent))),
                                ()=>cover.Invoke(new Action(cover.HideCover)));
                            var worker=new Thread(()=>{
                                try {protocol.Serve();}
                                catch(Exception) {Environment.ExitCode=1;}
                                finally {cover.BeginInvoke(new Action(Application.ExitThread));}
                            }) {IsBackground=true};
                            worker.Start();
                            Application.Run();
                            return Environment.ExitCode;
                        }
                    }
                }
            } catch(Exception) {return 1;}
        }
    }
}
