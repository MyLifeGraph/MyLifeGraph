using System;
using System.Drawing;
using System.IO;
using System.Text;
using System.Text.RegularExpressions;
using System.Windows.Forms;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

namespace MyLifeGraph {
    // Only the verification page runs here. Passwords and account sessions
    // stay in Flutter. The one-use challenge travels over inherited pipes.
    internal sealed class AuthHelper : Form {
        const string Page = "https://my-life-graph.vercel.app/turnstile.html";
        const string Sample = "?sitekey=synthetic-verification&action=signin&nonce=abcdefghijklmnopqrstuvwxyz012345&client=native";
        readonly string url;
        readonly bool smoke;
        readonly WebView2 view = new WebView2 { Dock = DockStyle.Fill };
        readonly Timer deadline = new Timer { Interval = 120000 };
        int result = 2;  // User closed the window.
        bool done;

        [STAThread]
        static int Main(string[] args) {
            try {
                bool smoke = args.Length == 1 && args[0] == "--smoke";
                if (!smoke && (args.Length != 0 || !Console.IsInputRedirected || !Console.IsOutputRedirected)) return 1;
                string url = smoke ? Page + Sample : Console.ReadLine();
                if (url == null || !Regex.IsMatch(url, @"\A" + Regex.Escape(Page) +
                        @"\?sitekey=[A-Za-z0-9_-]{20,128}&action=(signin|signup|password_reset|signup_resend)&nonce=[A-Za-z0-9_-]{32}&client=native\z")) return 1;
                Application.EnableVisualStyles();
                Application.SetCompatibleTextRenderingDefault(false);
                using (var dialog = new AuthHelper(url, smoke)) {
                    Application.Run(dialog);
                    return dialog.result;
                }
            } catch { return 1; }
        }

        AuthHelper(string url, bool smoke) {
            this.url = url;
            this.smoke = smoke;
            Text = "MyLifeGraph — Human verification";
            StartPosition = FormStartPosition.CenterScreen;
            ClientSize = new Size(460, 520);
            MinimumSize = new Size(320, 400);
            AutoScaleMode = AutoScaleMode.Dpi;
            Controls.Add(view);
            deadline.Interval = smoke ? 15000 : 120000;
            deadline.Tick += (_, e) => Finish(3);
            FormClosed += (_, e) => { done = true; deadline.Dispose(); };
            Shown += Initialize;
        }

        async void Initialize(object sender, EventArgs args) {
            try {
                deadline.Start();
                var profile = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                    "MyLifeGraph", "Windows", smoke ? "VerificationSmoke" : "Verification");
                var environment = await CoreWebView2Environment.CreateAsync(null, profile);
                if (done) return;
                await view.EnsureCoreWebView2Async(environment);
                if (done) return;
                var core = view.CoreWebView2;
                core.Settings.AreDevToolsEnabled = false;
                core.Settings.AreHostObjectsAllowed = false;
                core.Settings.AreDefaultContextMenusEnabled = false;
                core.Settings.IsStatusBarEnabled = false;
                core.Settings.IsPasswordAutosaveEnabled = false;
                core.Settings.IsGeneralAutofillEnabled = false;
                core.NavigationStarting += (_, e) => { if (e.Uri != url) e.Cancel = true; };
                core.NavigationCompleted += (_, e) => { if (!e.IsSuccess) Finish(1); };
                core.NewWindowRequested += (_, e) => e.Handled = true;
                core.DownloadStarting += (_, e) => e.Cancel = true;
                core.PermissionRequested += (_, e) => e.State = CoreWebView2PermissionState.Deny;
                core.ProcessFailed += (_, e) => Finish(1);
                core.WebMessageReceived += (_, e) => {
                    if (done || e.Source != url || core.Source != url) return;
                    try {
                        string response = e.TryGetWebMessageAsString();
                        if (smoke) { Finish(response == "synthetic" ? 0 : 1); return; }
                        if (response.Length > 4096) { Finish(1); return; }
                        Console.Out.Write(response);
                        Console.Out.Flush();
                        Finish(0);
                    } catch { Finish(1); }
                };
                // Input is restricted to ASCII URL-safe characters above.
                await core.AddScriptToExecuteOnDocumentCreatedAsync(
                    "if(window===top && location.href==='" + url + "'){" +
                    "window.TurnstileToken={postMessage:s=>window.chrome.webview.postMessage(s)};}");
                if (done) return;
                if (smoke) {
                    // Exercise the real WebView and message path without a
                    // provider call, live widget, credentials or token output.
                    core.AddWebResourceRequestedFilter("*", CoreWebView2WebResourceContext.All);
                    core.WebResourceRequested += (_, e) => {
                        byte[] body = Encoding.UTF8.GetBytes(e.Request.Uri == url
                            ? "<script>TurnstileToken.postMessage('synthetic')</script>" : "");
                        e.Response = environment.CreateWebResourceResponse(new MemoryStream(body),
                            200, "OK", "Content-Type: text/html; charset=utf-8");
                    };
                }
                core.Navigate(url);
            } catch { Finish(1); }
        }

        void Finish(int exitCode) {
            if (done) return;
            done = true;
            result = exitCode;
            // Dispose the WebView after its current callback has returned.
            BeginInvoke(new Action(Close));
        }
    }
}
