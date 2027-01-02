using System;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Web;

namespace MyLifeGraph {
    internal static class AccountTests {
        static void Expect(bool ok,[System.Runtime.CompilerServices.CallerLineNumber] int line=0) {
            if(!ok)throw new Exception("Windows account assertion failed at line "+line+".");
        }
        internal static void Run() {
            const string app=AccountLogin.Home;
            const string code="00000000-0000-0000-0000-000000000001";
            string proof=new string('x',43);
            string start=AccountLogin.Authorize+"?provider=google&redirect_to="+Uri.EscapeDataString(app)+
                "&flow_type=pkce&code_challenge="+proof+"&code_challenge_method=s256";
            Expect(AccountLogin.IsAccount(app+"#/today"));
            Expect(AccountLogin.IsChallenge(app+"turnstile.html?action=signin"));
            Expect(!AccountLogin.IsChallenge(app+"other.html?next=/turnstile.html"));
            foreach(string address in new[]{"https://mylifegraph.local/",app.Replace(".app/",".app.invalid/"),
                app.Replace("https","http"),app.Replace(".app/",".app:444/"),"file:///tmp/a",
                app.Replace("https://","https://name@")}) Expect(!AccountLogin.IsAccount(address));
            Expect(AccountLogin.GoogleChallenge(start)==proof);
            foreach(string bad in new[]{start.Replace("s256","plain"),start.Replace(proof,"short"),
                start.Replace("google","other"),start.Replace("supabase.co","supabase.co.invalid"),
                start.Replace("pkce","implicit"),start+"&provider=google",start+"&redirect_to=https://example.com",
                start.Replace("vercel","invalid"),start+"#token"})Expect(AccountLogin.GoogleChallenge(bad)==null);
            using(var flow=new AccountLogin()) {
                string path=new Uri(flow.ReturnUrl).AbsolutePath;
                string good="GET "+path+"?code="+code+" HTTP/1.1\r\nHost: "+AccountLogin.Authority+"\r\n\r\n";
                Expect(flow.Parse(good)==code);
                Expect(flow.Parse(good.Replace("code="+code,"error=access_denied"))=="");
                foreach(string bad in new[]{good.Replace("GET","POST"),good.Replace(path,"/other/"),
                    good.Replace("127.0.0.1","localhost"),good.Replace("Host:","Host: attacker\r\nHost:"),
                    good.Replace(code,"short"),good.Replace(code,code+"&code="+code),
                    good.Replace("code=","access_token="),good.Replace(code,code+"&refresh_token=x")})
                    Expect(flow.Parse(bad)==null);
                using(var second=new AccountLogin())Expect(second.Parse(good)==null);
                string url;
                try {url=flow.Start(proof);}
                catch(SocketException e) {
                    if(e.SocketErrorCode!=SocketError.AddressAlreadyInUse)throw;
                    Console.WriteLine("Port 7357 in use. Skipped live loopback test.");
                    return;
                }
                var args=HttpUtility.ParseQueryString(new Uri(url).Query);
                Expect(args["redirect_to"]==flow.ReturnUrl && args["code_challenge"]==proof);
                var result=flow.ReceiveAsync();
                Expect(Send(good.Replace(path,"/other/")).Contains("400 Bad Request"));
                string answer=Send(good);
                Expect(answer.Contains("200 OK") && answer.Contains("no-store") && !answer.Contains(code));
                Expect(result.Wait(4000) && result.Result==code);
            }
            using(var flow=new AccountLogin()) {
                flow.Start(proof);
                var pending=flow.ReceiveAsync();
                flow.Dispose();
                Expect(pending.Wait(4000) && pending.Result==null);
            }
            Console.WriteLine("OK - account origin, PKCE, loopback response, isolation, replay and cancellation");
        }

        static string Send(string request) {
            using(var client=new TcpClient("127.0.0.1",7357)) {
                client.ReceiveTimeout=4000;
                var bytes=Encoding.ASCII.GetBytes(request);
                var stream=client.GetStream();
                stream.Write(bytes,0,bytes.Length);
                return new StreamReader(stream).ReadToEnd();
            }
        }
    }
}
