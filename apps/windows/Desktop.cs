using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Net.Sockets;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

namespace MyLifeGraph {
    internal sealed partial class App {
        WebView2 active;
        Button accountTab, guestTab, deviceTab, retry;
        readonly Label notice=new Label();
        AccountLogin login;
        Form challenge;
        bool opening;
        string accountError;
        readonly Color accent=Color.FromArgb(46,53,80);

        Button Tab(string text, WebView2 target) {
            var button=new Button {
                Text=text, AutoSize=true, AutoSizeMode=AutoSizeMode.GrowAndShrink,
                Padding=new Padding(9,3,9,3), Margin=new Padding(3,0,3,0),
                FlatStyle=FlatStyle.Flat, ForeColor=Color.FromArgb(215,220,238),
                Cursor=Cursors.Hand
            };
            button.FlatAppearance.BorderSize=0;
            button.FlatAppearance.MouseOverBackColor=Color.FromArgb(37,43,65);
            button.Click+=async(s,e)=>await SelectTab(target);
            return button;
        }

        void BuildTabs() {
            Font=new Font("Segoe UI",10);
            foreach(var view in new[]{guest,device,account}) {
                view.DefaultBackgroundColor=BackColor;
                view.Dock=DockStyle.Fill;
                view.Visible=false;
                Controls.Add(view);
            }
            accountTab=Tab("Account",account);
            guestTab=Tab("Guest",guest);
            deviceTab=Tab("App blocking",device);
            retry=Tab("Reload",null);
            retry.AccessibleDescription="Reload your account or cancel browser sign-in";
            var tabs=new FlowLayoutPanel {
                FlowDirection=FlowDirection.LeftToRight, AutoSize=true, Dock=DockStyle.Top,
                WrapContents=true, Padding=new Padding(7,5,7,5), BackColor=Color.FromArgb(21,24,37)
            };
            tabs.Controls.AddRange(new Control[]{accountTab,guestTab,deviceTab,retry});
            notice.TextAlign=ContentAlignment.MiddleCenter;
            notice.ForeColor=Color.FromArgb(226,230,251);
            notice.Dock=DockStyle.Fill;
            notice.Padding=new Padding(24);
            notice.Visible=false;
            Controls.Add(notice);
            Controls.Add(tabs);
        }

        void ShowStatus() {
            bool online=active==account;
            retry.Text=login==null?"Reload":"Cancel sign-in";
            retry.Visible=online && !opening;
            notice.Text=opening?"Opening MyLifeGraph…":login!=null?"Continue in your browser":accountError;
            notice.Visible=opening || (online && (login!=null || accountError!=null));
            foreach(var view in new[]{guest,device,account})view.Visible=view==active && !notice.Visible;
            accountTab.BackColor=online?accent:Color.Transparent;
            guestTab.BackColor=active==guest?accent:Color.Transparent;
            deviceTab.BackColor=active==device?accent:Color.Transparent;
        }

        async Task SelectTab(WebView2 target) {
            if(opening || saving)return;
            bool reload=target==null;
            if(reload)target=account;
            if(!reload && target==active)return;
            if(login!=null) {
                CancelLogin();
                if(!reload)account.CoreWebView2.Navigate(AccountLogin.Home);
            }
            active=target;
            opening=true;
            ShowStatus();
            try {
                if((target!=account || reload) && challenge!=null)challenge.Close();
                if(target==account) {
                    if(account.CoreWebView2==null)await OpenAccount();
                    else if(reload || accountError!=null) {
                        accountError=null;
                        account.CoreWebView2.Navigate(AccountLogin.Home);
                    }
                } else if(target.CoreWebView2==null)await OpenLocal(target);
            } catch(Exception error) {
                if(!IsDisposed)Fail(error.GetType().Name);
            } finally {
                opening=false;
                if(!IsDisposed) {
                    ShowStatus();
                    if(target.Visible)target.Focus();
                }
            }
        }

        static void Configure(CoreWebView2 core,bool online) {
            core.Settings.AreHostObjectsAllowed=false;
            core.Settings.AreDevToolsEnabled=false;
            core.Settings.AreDefaultContextMenusEnabled=false;
            core.Settings.IsStatusBarEnabled=false;
            core.Settings.IsWebMessageEnabled=!online;
            core.Settings.IsPasswordAutosaveEnabled=false;
            core.Settings.IsGeneralAutofillEnabled=false;
        }

        async Task OpenAccount() {
            var env=await CoreWebView2Environment.CreateAsync(null,Path.Combine(dir,"AccountProfile"));
            await account.EnsureCoreWebView2Async(env);
            var core=account.CoreWebView2;
            Configure(core,true);
            core.NavigationStarting+=(s,e)=>{
                if(AccountLogin.IsAccount(e.Uri))return;
                e.Cancel=true;
                if(!AccountLogin.IsAccount(core.Source) || active!=account || login!=null)return;
                string proof=AccountLogin.GoogleChallenge(e.Uri);
                if(proof!=null) {
                    BeginInvoke(new Action(()=>BeginLogin(proof)));
                } else if(e.IsUserInitiated)ExternalLink(e.Uri);
            };
            core.NavigationCompleted+=(s,e)=>{
                if(IsDisposed || e.WebErrorStatus==CoreWebView2WebErrorStatus.OperationCanceled)return;
                accountError=e.IsSuccess?null:"Could not connect. Check your connection and choose Reload.";
                ShowStatus();
            };
            core.NewWindowRequested+=(s,e)=>{
                e.Handled=true;
                if(!AccountLogin.IsAccount(core.Source) || active!=account)return;
                if(AccountLogin.IsChallenge(e.Uri))OpenChallenge(env,e);
                else if(e.IsUserInitiated)ExternalLink(e.Uri);
            };
            core.PermissionRequested+=(s,e)=>{
                if(!AccountLogin.IsAccount(e.Uri) || !e.IsUserInitiated ||
                    e.PermissionKind!=CoreWebView2PermissionKind.Microphone)
                    e.State=CoreWebView2PermissionState.Deny;
            };
            core.DownloadStarting+=(s,e)=>{
                if(!AccountLogin.IsAccount(core.Source) ||
                   !e.DownloadOperation.Uri.StartsWith("blob:"+AccountLogin.Home,StringComparison.Ordinal))
                    e.Cancel=true;
            };
            if(smoke)WatchSmoke(core,true);
            core.Navigate(AccountLogin.Home);
        }

        void ExternalLink(string url) {
            Uri uri;
            if(smoke || !Uri.TryCreate(url,UriKind.Absolute,out uri) || uri.Scheme!="https" ||
               uri.UserInfo.Length!=0 || !uri.IsDefaultPort || uri.Host=="mylifegraph.local" ||
               uri.Host==new Uri(AccountLogin.Authorize).Host)return;
            try { Process.Start(new ProcessStartInfo(uri.AbsoluteUri){UseShellExecute=true}); }
            catch(Exception) {MessageBox.Show(this,"Could not open the link in your browser.",Text);}
        }

        // Keep Turnstile's regular window.opener/postMessage flow, without
        // ever passing the CAPTCHA token through a native message.
        async void OpenChallenge(CoreWebView2Environment env,CoreWebView2NewWindowRequestedEventArgs e) {
            if(challenge!=null)return;
            var deferral=e.GetDeferral();
            Size size;
            using(var g=CreateGraphics()) {
                size=new Size(Math.Min(Width,(int)(460*g.DpiX/96f)),Math.Min(Height,(int)(580*g.DpiY/96f)));
            }
            var dialog=new Form {Text="Verify your account",ClientSize=size,
                StartPosition=FormStartPosition.CenterParent,BackColor=BackColor,ShowInTaskbar=false};
            challenge=dialog;
            dialog.FormClosed+=(s,a)=>{challenge=null;};
            var popup=new WebView2 {Dock=DockStyle.Fill,DefaultBackgroundColor=BackColor};
            dialog.Controls.Add(popup);
            try {
                dialog.Show(this);
                await popup.EnsureCoreWebView2Async(env);
                if(dialog.IsDisposed)return;
                var core=popup.CoreWebView2;
                Configure(core,true);
                core.NavigationStarting+=(s,a)=>{a.Cancel=a.Uri!="about:blank" && !AccountLogin.IsChallenge(a.Uri);};
                core.NewWindowRequested+=(s,a)=>{a.Handled=true;};
                core.PermissionRequested+=(s,a)=>{a.State=CoreWebView2PermissionState.Deny;};
                core.DownloadStarting+=(s,a)=>{a.Cancel=true;};
                core.WindowCloseRequested+=(s,a)=>dialog.Close();
                e.NewWindow=core;
            } catch(Exception) {
                if(!dialog.IsDisposed)dialog.Close();
            } finally { deferral.Complete(); }
        }

        static void CompleteLogin(CoreWebView2 core,string code) {
            core.Navigate(AccountLogin.Home+"?code="+Uri.EscapeDataString(code));
        }

        void CancelLogin() {
            var previous=login;
            login=null;
            if(previous!=null)previous.Dispose();
        }

        async void BeginLogin(string proof) {
            if(IsDisposed || active!=account || login!=null || !AccountLogin.IsAccount(account.CoreWebView2.Source))return;
            if(smoke) {
                if(scenario=="--smoke-auth")VerifyExchange(account.CoreWebView2);
                return;
            }
            var flow=new AccountLogin();
            login=flow;
            accountError=null;
            ShowStatus();
            try {
                string address=flow.Start(proof);
                Process.Start(new ProcessStartInfo(address){UseShellExecute=true});
                string code=await flow.ReceiveAsync();
                if(login!=flow || IsDisposed)return;
                if(!String.IsNullOrEmpty(code)) {
                    CompleteLogin(account.CoreWebView2,code);
                } else {
                    accountError="Sign-in cancelled or timed out. Choose Reload to try again.";
                }
            } catch(SocketException) {
                if(login==flow)accountError="Sign-in needs local port 7357. Close the local demo and choose Reload.";
            } catch(Exception) {
                if(login==flow)accountError="Could not open browser sign-in. Choose Reload to try again.";
            } finally {
                if(login==flow) {
                    CancelLogin();
                    if(!IsDisposed)ShowStatus();
                }
            }
        }
    }
}
