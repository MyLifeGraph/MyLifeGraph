using System;
using System.IO;
using System.Threading;
#if STUB
// Local dummy for Flutter. Record the version that actually ran.
class Stub {
    static void Main() {
        var dir = new DirectoryInfo(Environment.CurrentDirectory);
        File.AppendAllText(Path.Combine(dir.Parent.FullName, "started.txt"), dir.Name + "\n");
    }
}
#else
using System.Linq;
using System.Web.Script.Serialization;

namespace MyLifeGraph.Windows {
    // Only compiled into disposable test binaries. Never contacts GitHub,
    // uses a production key or modifies the real Desktop or Start menu.
    internal static class InstallerTests {
        static readonly string Root = Installer.Root;
        static readonly string Work = Path.GetDirectoryName(Root);
        static readonly string Feed = Path.Combine(Work, "feed.json");
        static readonly string Setup = Path.Combine(Work, "0.1.1", Installer.SetupName);
        static readonly string First = Path.Combine(Work, "0.1.0", Installer.SetupName);
        static readonly Version Initial = new Version("0.1.0");

        internal static string Fixture(string url) {
            if (url == "https://api.github.com/repos/MyLifeGraph/MyLifeGraph/releases?per_page=100&page=1")
                return Feed;
            const string asset = "https://github.com/MyLifeGraph/MyLifeGraph/releases/download/windows-v0.1.1/";
            if (url == asset + Installer.SetupName) return Setup;
            if (url == asset + Installer.SetupName + ".sig") return Setup + ".sig";
            throw new InvalidDataException("Unexpected URL.");
        }

        static Update.Release Release(string version) {
            return new Update.Release {
                draft = false, prerelease = false, published_at = "2026-01-01T00:00:00Z",
                tag_name = "windows-v" + version,
                assets = new[] { "", ".sig" }.Select(ext => new Update.Asset {
                    name = Installer.SetupName + ext, size = new FileInfo(Setup + ext).Length,
                    state = "uploaded", browser_download_url =
                        "https://github.com/MyLifeGraph/MyLifeGraph/releases/download/windows-v" +
                        version + "/" + Installer.SetupName + ext
                }).ToArray()
            };
        }

        static void SetFeed(params Update.Release[] list) {
            File.WriteAllText(Feed, new JavaScriptSerializer().Serialize(list));
        }

        static void Expect(bool value, [System.Runtime.CompilerServices.CallerLineNumber] int line = 0) {
            if (!value) throw new Exception("Installer assertion at line " + line);
        }

        static void Reject(Action action) {
            try { action(); }
            catch (InvalidDataException) { return; }
            catch (System.Security.Cryptography.CryptographicException) { return; }
            throw new Exception("Expected rejection.");
        }

        static void WaitFor(Func<bool> ready) {
            for (int count = 0; count < 200; count++) {
                if (ready()) return;
                Thread.Sleep(50);
            }
            throw new TimeoutException("Timed out waiting for the local installer.");
        }

        static void Run(string path, string args) {
            using (var proc = Installer.Start(path, args)) {
                Expect(proc.WaitForExit(20000));
                Expect(proc.ExitCode == 0);
            }
        }

        [STAThread] static void Main() {
            foreach (var path in new[] { "../bad", "one/../two", @"C:\bad", "C:/bad",
                    "file.txt:ads", "dir//file", "./foo", "alias./foo", "/path", @"..\bad" })
                Reject(() => Installer.PayloadPath(Root, path));
            foreach (var value in new[] { null, "0.1", "00.1.0", "0.1.1.0", "1.2.3-beta", "65535.0.0" })
                Expect(Installer.VersionOf(value) == null);
            var draft = Release("1.0.0");
            draft.draft = true;
            var preview = Release("2.0.0");
            preview.prerelease = true;
            var android = Release("3.0.0");
            android.tag_name = "v3.0.0-pilot.1-rc.50";
            var duplicate = Release("4.0.0");
            duplicate.assets = duplicate.assets.Concat(duplicate.assets).ToArray();
            var foreign = Release("5.0.0");
            foreign.assets[0].browser_download_url = "https://example.org/other.exe";
            SetFeed(draft, preview, android, duplicate, foreign, Release("0.1.9"), Release("0.1.10"));
            Expect(Update.Newest(Initial).tag_name == "windows-v0.1.10");
            Expect(Update.Newest(new Version("0.1.10")) == null);

            SetFeed(Release("0.1.1"));
            Run(First, "--smoke");
            Expect(!Directory.Exists(Root));
            // First launch must be 0.1.0 even though the next one is available.
            Run(First, "");
            string started = Path.Combine(Root, "started.txt");
            WaitFor(() => File.Exists(started) && Directory.Exists(Path.Combine(Root, "app-0.1.1")));
            WaitFor(() => !File.Exists(Path.Combine(Root, "update.lock")));
            Expect(File.ReadAllText(started) == "app-0.1.0\n");
            Expect(File.Exists(Path.Combine(Root, "Desktop", "MyLifeGraph.lnk")));
            Expect(File.Exists(Path.Combine(Root, "Start Menu", "MyLifeGraph.lnk")));
            string launcher = Path.Combine(Root, Installer.Launcher);
            Run(launcher, "");
            WaitFor(() => File.ReadAllText(started).Contains("app-0.1.1"));
            Expect(Installer.Current(Root) == new Version("0.1.1"));
            Run(First, "--stage");
            Expect(Installer.Current(Root) == new Version("0.1.1"));
            string interrupted = Path.Combine(Root, "install-incomplete");
            Directory.CreateDirectory(interrupted);
            File.WriteAllText(Path.Combine(interrupted, Installer.App), "incomplete");
            Expect(Installer.Current(Root) == new Version("0.1.1"));

            // A corrupted version must never launch. An unexpected extra
            // executable and a damaged nested asset both invalidate a tree.
            var installed = Path.Combine(Root, "app-0.1.1");
            var extra = Path.Combine(installed, "extra.dll");
            File.WriteAllText(extra, "test");
            Expect(Installer.Current(Root) == Initial);
            File.Delete(extra);
            var nested = Path.Combine(installed, "data", "flutter_assets", "assets", "test.bin");
            File.AppendAllText(nested, "!");
            Expect(Installer.Current(Root) == Initial);
            Run(Setup, "--stage");
            Expect(Installer.Current(Root) == new Version("0.1.1"));
            Expect(File.ReadAllText(nested) == "test");
            Expect(Directory.GetDirectories(Root, "damaged-*").Length == 1);
            Expect(File.ReadAllText(Path.Combine(interrupted, Installer.App)) == "incomplete");

            WaitFor(() => !File.Exists(Path.Combine(Root, "update.lock")));
            var bytes = File.ReadAllBytes(Setup);
            File.WriteAllBytes(Setup, bytes.Take(bytes.Length - 1).ToArray());
            Reject(() => Update.Check(Initial));
            bytes[0] ^= 1;
            File.WriteAllBytes(Setup, bytes);
            Reject(() => Update.Check(Initial));
            bytes[0] ^= 1;
            File.WriteAllBytes(Setup, bytes);
            File.Copy(First + ".sig", Setup + ".sig", true);
            Reject(() => Update.Check(Initial));
            Expect(Installer.Current(Root) == new Version("0.1.1"));
            Console.WriteLine("Passed Windows installer and signed automatic update tests.");
        }
    }
}
#endif
