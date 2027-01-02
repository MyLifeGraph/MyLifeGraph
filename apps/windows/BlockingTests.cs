using System;
using System.IO;
using System.Web.Script.Serialization;

namespace MyLifeGraph {
    static class BlockingTests {
        static void Expect(bool ok,[System.Runtime.CompilerServices.CallerLineNumber] int line=0) {
            if(!ok) throw new Exception("Windows blocking assertion failed at line "+line+".");
        }
        static void Main(string[] args) {
            AccountTests.Run();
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
            foreach(var name in new[]{"explorer","MyLifeGraph","SystemSettings","Taskmgr","winlogon","C:\\bad"})
                Expect(!Blocking.Safe(name));
            string dir=Directory.CreateDirectory(Path.Combine(args[0],"test-"+Guid.NewGuid().ToString("N"))).FullName;
            string file=Path.Combine(dir,"plans.json");
            var payload=new JavaScriptSerializer().Serialize(new Preferences{enabled=true,plans=plans});
            using(var rules=new Blocking(dir)){
                Expect(!rules.Status().enabled);
                try {rules.Save(payload,()=>false);throw new Exception();}catch(OperationCanceledException){}
                Expect(!rules.Status().enabled && !File.Exists(file));
                Expect(rules.Save(payload,()=>true).revision==1);
                try {rules.Save(payload,()=>true);throw new Exception();}catch(InvalidOperationException){}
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
            Console.WriteLine("OK - Windows plans, times, processes, paths, permission, concurrent save and restore");
        }
    }
}
