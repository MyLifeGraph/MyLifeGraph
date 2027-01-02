using System;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Web;

namespace MyLifeGraph {
    // Flutter owns PKCE and the session. The host only changes the return
    // address for Google, then returns one short-lived code to that profile.
    internal sealed class AccountLogin : IDisposable {
        internal const string Home = "https://my-life-graph.vercel.app/";
        internal const string Authorize = "https://oscrunlndfrecjilojja.supabase.co/auth/v1/authorize";
        internal const string Authority = "127.0.0.1:7357";
        readonly string path = "/windows/" + Guid.NewGuid().ToString("N") + "/";
        readonly TcpListener listener = new TcpListener(IPAddress.Loopback,7357);
        readonly CancellationTokenSource deadline = new CancellationTokenSource();
        internal string ReturnUrl { get { return "http://" + Authority + path; } }

        internal static bool IsAccount(string url) {
            Uri uri;
            return Uri.TryCreate(url,UriKind.Absolute,out uri) &&
                uri.UserInfo.Length==0 && uri.GetLeftPart(UriPartial.Authority)+"/"==Home;
        }

        internal static bool IsChallenge(string url) {
            return IsAccount(url) && new Uri(url).AbsolutePath=="/turnstile.html";
        }

        internal static string GoogleChallenge(string url) {
            Uri uri;
            if(!Uri.TryCreate(url,UriKind.Absolute,out uri) || uri.UserInfo.Length!=0 ||
               uri.GetLeftPart(UriPartial.Path)!=Authorize || uri.Fragment.Length!=0)return null;
            var query=HttpUtility.ParseQueryString(uri.Query);
            string challenge=query["code_challenge"]??"";
            if(query["provider"]!="google" || query["redirect_to"]!=Home ||
               query["flow_type"]!="pkce" || query["code_challenge_method"]!="s256" ||
               !Regex.IsMatch(challenge,@"\A[A-Za-z0-9_-]{43}\z"))return null;
            return challenge;
        }

        internal string Start(string challenge) {
            if(!Regex.IsMatch(challenge,@"\A[A-Za-z0-9_-]{43}\z"))throw new ArgumentException();
            listener.ExclusiveAddressUse=true;
            listener.Start(4);
            deadline.Token.Register(listener.Stop);
            deadline.CancelAfter(TimeSpan.FromMinutes(3));
            return Authorize+"?provider=google&flow_type=pkce&code_challenge_method=s256&code_challenge="+
                challenge+"&redirect_to="+Uri.EscapeDataString(ReturnUrl);
        }

        // Accept a single browser GET. Ignore unrelated loopback requests.
        // Never echo query strings, forward tokens, or accept a return host.
        internal string Parse(string request) {
            string[] lines=request.Split(new[]{"\r\n"},StringSplitOptions.None);
            if(lines.Length<4)return null;
            string[] parts=lines[0].Split(' ');
            if(parts.Length!=3 || parts[0]!="GET" || parts[2]!="HTTP/1.1" ||
               !parts[1].StartsWith(path+"?",StringComparison.Ordinal))return null;
            bool host=false;
            for(int i=1;i<lines.Length && lines[i]!="";i++) {
                if(!lines[i].StartsWith("Host:",StringComparison.OrdinalIgnoreCase))continue;
                if(host || lines[i].Substring(5).Trim()!=Authority)return null;
                host=true;
            }
            if(!host)return null;
            var q=HttpUtility.ParseQueryString(parts[1].Substring(path.Length+1));
            if(!string.IsNullOrEmpty(q["error"]))return "";
            string code=q["code"]??"";
            return q.Count==1 && Regex.IsMatch(code,@"\A[A-Za-z0-9_-]{20,128}\z") ? code : null;
        }

        internal Task<string> ReceiveAsync() {
            return Task.Run(()=> {
                try {
                    while(!deadline.IsCancellationRequested) {
                        using(var client=listener.AcceptTcpClient()) {
                            try {
                                client.ReceiveTimeout=1800;
                                client.SendTimeout=1800;
                                using(var stream=client.GetStream()) {
                                    var bytes=new byte[8192];
                                    int size=0;
                                    while(size<bytes.Length && !deadline.IsCancellationRequested) {
                                        int count=stream.Read(bytes,size,bytes.Length-size);
                                        if(count==0)break;
                                        size+=count;
                                        if(size>=4 && Encoding.ASCII.GetString(bytes,size-4,4)=="\r\n\r\n")break;
                                    }
                                    var request=Encoding.ASCII.GetString(bytes,0,size);
                                    var code=request.EndsWith("\r\n\r\n",StringComparison.Ordinal)?Parse(request):null;
                                    var body=code==null?"Invalid request.":code.Length==0?
                                        "Sign-in cancelled. Return to MyLifeGraph.":
                                        "Return to MyLifeGraph to finish signing in. You can close this tab.";
                                    var reply=Encoding.ASCII.GetBytes("HTTP/1.1 "+(code==null?"400 Bad Request":"200 OK")+
                                        "\r\nContent-Type: text/plain; charset=utf-8\r\nConnection: close"+
                                        "\r\nContent-Security-Policy: default-src 'none'; frame-ancestors 'none'"+
                                        "\r\nReferrer-Policy: no-referrer\r\nCache-Control: no-store\r\n\r\n"+body);
                                    stream.Write(reply,0,reply.Length);
                                    if(code!=null)return code;
                                }
                            } catch(IOException) { }
                        }
                    }
                } catch(SocketException) { if(!deadline.IsCancellationRequested)throw; }
                  catch(ObjectDisposedException) { if(!deadline.IsCancellationRequested)throw; }
                  catch(InvalidOperationException) { if(!deadline.IsCancellationRequested)throw; }
                finally {listener.Stop();}
                return null;
            });
        }
        public void Dispose() {
            if(deadline.IsCancellationRequested){deadline.Dispose();return;}
            deadline.Cancel();
            deadline.Dispose();
        }
    }
}
