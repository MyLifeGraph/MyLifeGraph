using System;
using System.IO;
using System.Threading.Tasks;
using Microsoft.Web.WebView2.Core;

namespace MyLifeGraph {
    internal sealed partial class App {
        bool checkingExchange;
        string exchangeStatus="no request";

        void VerifyExchange(CoreWebView2 core) {
            checkingExchange=true;
            // An empty profile has just generated a real verifier. Confirm that
            // the SDK tries to exchange the synthetic code, without sending it.
            string endpoint=new Uri(AccountLogin.Authorize).GetLeftPart(UriPartial.Authority)+"/auth/v1/token";
            core.AddWebResourceRequestedFilter(endpoint+"*",CoreWebView2WebResourceContext.All);
            core.WebResourceRequested+=(s,e)=>{
                var url=new Uri(e.Request.Uri);
                exchangeStatus=e.Request.Method;
                if(e.Request.Method=="OPTIONS") {
                    e.Response=core.Environment.CreateWebResourceResponse(null,204,"Test only",
                        "Access-Control-Allow-Origin: https://my-life-graph.vercel.app\r\nAccess-Control-Allow-Methods: POST\r\nAccess-Control-Allow-Headers: * , authorization\r\nCache-Control: no-store");
                    return;
                }
                e.Response=core.Environment.CreateWebResourceResponse(null,400,"Test only","Cache-Control: no-store");
                if(url.GetLeftPart(UriPartial.Path)==endpoint && url.Query=="?grant_type=pkce" &&
                    e.Request.Method=="POST")BeginInvoke(new Action(()=>FinishSmoke("OK")));
            };
            CompleteLogin(core,"00000000-0000-0000-0000-000000000001");
        }

        void FinishSmoke(string result) {
            if(IsDisposed)return;
            File.WriteAllText("smoke-result.txt",result);
            Environment.ExitCode=result=="OK"?0:1;
            Close();
        }

        // All smoke scenarios use an empty profile and never save a plan,
        // authenticate a user, start an external browser or read user data.
        void WatchSmoke(CoreWebView2 core,bool online) {
            core.NavigationCompleted+=async(s,e)=>{
                try {
                    if(checkingExchange) {
                        if(!e.IsSuccess)exchangeStatus=e.WebErrorStatus.ToString();
                        return;
                    }
                    if(!e.IsSuccess) {
                        if(scenario=="--smoke-auth" && e.WebErrorStatus==CoreWebView2WebErrorStatus.OperationCanceled)return;
                        Fail("Navigation failed: "+e.WebErrorStatus);return;
                    }
                    for(int i=0;i<60;i++) {
                        await Task.Delay(500);
                        string ready=await core.ExecuteScriptAsync("!!document.querySelector('flutter-view')");
                        if(ready!="true")continue;
                        await Task.Delay(2300);
                        if(online) {
                            if(!AccountLogin.IsAccount(core.Source) ||
                                await core.ExecuteScriptAsync("typeof window.mlgWindows==='undefined'")!="true" ||
                                core.Settings.IsWebMessageEnabled) {Fail("Account isolation");return;}
                        } else {
                            await core.ExecuteScriptAsync("window.mlgWindows('status','{}').then(r=>document.title=JSON.parse(r).revision===0?'ok':'fail')");
                            await Task.Delay(500);
                            if(core.DocumentTitle!="ok"){Fail("Bridge unavailable");return;}
                        }
                        using(var file=File.Create("windows-smoke.png"))
                            await core.CapturePreviewAsync(CoreWebView2CapturePreviewImageFormat.Png,file);
                        if(scenario=="--smoke-account") {
                            await core.ExecuteScriptAsync("sessionStorage.setItem('test-view','account')");
                            foreach(var local in new[]{guest,device}) {
                                await SelectTab(local);
                                bool available=false;
                                for(int j=0;j<90 && !available;j++) {
                                    await Task.Delay(150);
                                    available=await local.CoreWebView2.ExecuteScriptAsync(
                                        "!!document.querySelector('flutter-view') && !!window.mlgWindows && !sessionStorage.getItem('test-view')")=="true";
                                }
                                if(!available || account.Visible || !local.Visible) {Fail("Local tab isolation");return;}
                            }
                            await SelectTab(account);
                            if(!account.Visible || guest.Visible || device.Visible ||
                                await core.ExecuteScriptAsync("!window.mlgWindows && sessionStorage.getItem('test-view')==='account'")!="true") {
                                Fail("Account did not survive tab switch");return;
                            }
                        }
                        if(scenario=="--smoke-auth") {
                            await core.ExecuteScriptAsync("window.testHealth='pending';fetch('https://mylifegraph.duckdns.org/v1/health',{credentials:'omit',cache:'no-store'}).then(r=>window.testHealth=r.ok?'ok':'http').catch(()=>window.testHealth='error');");
                            for(int n=0;n<80;n++) {
                                if(await core.ExecuteScriptAsync("window.testHealth==='ok'")=="true")break;
                                if(n==79){Fail("Cannot reach production health");return;}
                                await Task.Delay(150);
                            }
                            // Check browser popup/opener and external navigation interception
                            // without sending a password or making a real OAuth request.
                            await core.ExecuteScriptAsync("window.open('/turnstile.html','smoke','popup');");
                            for(int n=0;n<40 && (challenge==null || challenge.Controls.Count==0);n++)await Task.Delay(100);
                            await Task.Delay(2100);
                            if(challenge==null){Fail("Popup unavailable");return;}
                            var popup=((Microsoft.Web.WebView2.WinForms.WebView2)challenge.Controls[0]).CoreWebView2;
                            if(!AccountLogin.IsChallenge(popup.Source) ||
                                await popup.ExecuteScriptAsync("!!window.opener && !window.mlgWindows")!="true") {
                                Fail("Challenge isolation or opener");return;
                            }
                            challenge.Close();
                            // Use the real Flutter control in the empty profile. The host
                            // cancels before an authorization request reaches the provider.
                            await core.ExecuteScriptAsync("document.querySelector('flt-semantics-placeholder')?.click()");
                            const string button=@"Array.from(document.querySelectorAll('flt-semantics')).find(n=>(n.getAttribute('aria-label')||n.textContent).trim()==='Continue with Google' && n.getAttribute('role')==='button')";
                            for(int n=0;n<40;n++) {
                                if(await core.ExecuteScriptAsync("!!("+button+")")=="true") {
                                    await core.ExecuteScriptAsync("("+button+").click()");
                                    for(int j=0;j<120 && !IsDisposed;j++)await Task.Delay(150);
                                    if(!IsDisposed)Fail(checkingExchange?"SDK code exchange unavailable "+exchangeStatus:"Google navigation did not reach the host");
                                    return;
                                }
                                await Task.Delay(150);
                            }
                            Fail("Google control unavailable");
                            return;
                        }
                        FinishSmoke("OK");
                        return;
                    }
                    Fail("No Flutter view");
                } catch(Exception error){if(!IsDisposed)Fail(error.GetType().Name);}
            };
        }
    }
}
