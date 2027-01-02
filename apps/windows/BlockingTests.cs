using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Web.Script.Serialization;

namespace MyLifeGraph {
    static class BlockingTests {
        static readonly JavaScriptSerializer json=new JavaScriptSerializer();
        static void Expect(bool ok,[System.Runtime.CompilerServices.CallerLineNumber] int line=0) {
            if(!ok) throw new Exception("Windows blocking assertion failed at line "+line+".");
        }
        static string Request(int id,string name,string data="{}") {
            return json.Serialize(new {id=id,name=name,data=data});
        }
        static Dictionary<string,object> Result(string line,int id) {
            var message=json.Deserialize<Dictionary<string,object>>(line);
            Expect((int)message["id"]==id);
            return (Dictionary<string,object>)message["result"];
        }
        static Process StartWithPipes(string path,string args) {
            return Process.Start(new ProcessStartInfo(path,args) {
                UseShellExecute=false,CreateNoWindow=true,RedirectStandardInput=true,RedirectStandardOutput=true
            });
        }
        static Dictionary<string,object> Exchange(Process child,int id,string name) {
            child.StandardInput.WriteLine(Request(id,name));
            var answer=child.StandardOutput.ReadLineAsync();
            Expect(answer.Wait(8000));
            return Result(answer.Result,id);
        }
        static void CheckPipes(string helper) {
            using(var child=StartWithPipes(helper,"--smoke-blocking "+Process.GetCurrentProcess().Id)) {
                try {
                    var status=Exchange(child,1,"status");
                    Expect(!(bool)status["enabled"] && (int)status["revision"]==0);
                    var apps=(System.Collections.ICollection)Exchange(child,2,"catalog")["apps"];
                    Expect(apps.Count==0);
                    Expect((bool)Exchange(child,3,"save")["error"]);
                    child.StandardInput.Close();
                    Expect(child.WaitForExit(8000) && child.ExitCode==0);
                    Expect(child.StandardOutput.ReadToEnd()=="");
                } finally {if(!child.HasExited)child.Kill();}
            }
            // Hold the helper pipe open while the simulated Flutter process exits.
            using(var parent=StartWithPipes(Process.GetCurrentProcess().MainModule.FileName,"--lifetime-fixture"))
            using(var child=StartWithPipes(helper,"--smoke-blocking "+parent.Id)) {
                try {
                    Expect(!(bool)Exchange(child,1,"status")["enabled"]);
                    parent.StandardInput.Close();
                    Expect(parent.WaitForExit(8000) && parent.ExitCode==0);
                    Expect(child.WaitForExit(8000) && child.ExitCode==0);
                } finally {
                    if(!parent.HasExited)parent.Kill();
                    if(!child.HasExited)child.Kill();
                }
            }
        }
        static void Main(string[] args) {
            if(args.Length==1 && args[0]=="--lifetime-fixture"){Console.ReadLine();return;}
            CheckPipes(args[1]);
            var rule=new WindowRule{weekdays=new[]{7},startMinute=1380,endMinute=60};
            Expect(rule.Active(new DateTime(2026,1,4,23,00,00)));
            Expect(rule.Active(new DateTime(2026,1,5,0,45,00)));
            Expect(!rule.Active(new DateTime(2026,1,5,1,0,0)));
            Expect(!rule.Active(new DateTime(2026,1,6,0,0,0)));
            var plan=new Plan{id="p",name="Movies",icon="shield",enabled=true,always=true,
                windows=new WindowRule[0],sites=new[]{"youtube.com/shorts"},apps=new[]{"ExampleFixture"}};
            var plans=new[]{plan};
            Expect(plan.Valid() && plan.Active(DateTimeOffset.Now));
            Expect(Blocking.DenyApp(plans,"examplefixture"));
            Expect(!Blocking.DenyApp(plans,"ExampleFixture2"));
            Expect(Blocking.DenySite(plans,"https://www.youtube.com/shorts/abc?query=1"));
            Expect(Blocking.DenySite(plans,"m.youtube.com/shorts"));
            Expect(Blocking.DenySite(plans,"youtube.com/shorts?next=https://other.example"));
            Expect(Blocking.DenySite(plans,"youtube.com/shorts/abc#https://other.example"));
            Expect(Blocking.DenySite(plans,"https://YOUTUBE.COM/shorts/abc?query=value"));
            Expect(!Blocking.DenySite(plans,"chrome://youtube.com/shorts"));
            Expect(!Blocking.DenySite(plans,"other.example/?next=https://youtube.com/shorts"));
            foreach(var value in new[]{"notyoutube.com/shorts","youtube.com/shortstuff","youtube.com/watch?v=shorts",
                "youtube.com/Shorts","file:///shorts","https://youtube.com@evil.example/shorts",null})
                Expect(!Blocking.DenySite(plans,value));
            Expect(Blocking.Matches("youtube.com/watch?v=abc","youtube.com"));
            Expect(Blocking.Matches("example.com/with space/other","example.com/with%20space"));
            Expect(!Blocking.Matches("example.com/shorts%2Fother","example.com/shorts"));
            Expect(Blocking.Matches("example.com/shorts%2fother","example.com/shorts%2Fother"));
            Expect(!Blocking.Matches("example.com/shorts%252Fother","example.com/shorts%2Fother"));
            Expect(Blocking.SiteBounds(IntPtr.Zero,45).IsEmpty);
            foreach(var name in new[]{"explorer","MyLifeGraph","my_life_graph","MyLifeGraph.Auth","MyLifeGraph.Blocking",
                "MyLifeGraph-Windows-x64-Setup","SystemSettings","Taskmgr","winlogon","C:\\bad"})
                Expect(!Blocking.Safe(name));
            string dir=Directory.CreateDirectory(Path.Combine(args[0],"test-"+Guid.NewGuid().ToString("N"))).FullName;
            string file=Path.Combine(dir,"plans.json");
            var payload=json.Serialize(new Preferences{enabled=true,plans=plans});
            using(var rules=new Blocking(dir)){
                bool approved=false;
                int hidden=0;
                var protocol=new BlockingProtocol(rules,()=>approved,()=>hidden++);
                Expect(!rules.Status().enabled);
                Expect((bool)Result(protocol.Reply(Request(1,"save",payload)),1)["cancelled"]);
                Expect(!rules.Status().enabled && !File.Exists(file) && hidden==0);
                approved=true;
                Expect((int)Result(protocol.Reply(Request(2,"save",payload)),2)["revision"]==1);
                Expect((bool)Result(protocol.Reply(Request(3,"save",payload)),3)["error"]);
                Expect((bool)Result(protocol.Reply(Request(4,"unknown")),4)["error"]);
                Expect((bool)Result(protocol.Reply("invalid"),0)["error"]);
                Expect((bool)Result(protocol.Reply(Request(5,"status")),5)["enabled"] && hidden==1);
            }
            using(var rules=new Blocking(dir)){
                Expect(rules.Status().enabled && rules.Status().plans[0].sites[0]=="youtube.com/shorts");
                Expect(!rules.Save("{\"revision\":1,\"enabled\":true,\"plans\":[]}",()=>true).enabled);
            }
            File.WriteAllText(file,"broken");
            using(var rules=new Blocking(dir)){
                try {rules.Status();throw new Exception();}catch(InvalidDataException){}
            }
            File.Delete(file);
            Directory.Delete(dir);
            Console.WriteLine("OK - Windows pipes, smoke isolation, plans, times, processes, paths, permission, stale save and restore");
        }
    }
}
