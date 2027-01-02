using System;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using System.Web.Script.Serialization;
using System.Windows.Forms;

namespace MyLifeGraph.Windows {
    // A public, credential-free GitHub release feed independent of Android.
    internal static class Update {
        const string Repo = "MyLifeGraph/MyLifeGraph";
        const string Feed = "https://api.github.com/repos/" + Repo + "/releases?per_page=100&page=";
        const string Downloads = "https://github.com/" + Repo + "/releases/download/windows-v";
        const long MaxSetup = 512L * 1024 * 1024;
        const int MaxPage = 8 * 1024 * 1024;

        public sealed class Asset {
            public string name { get; set; }
            public string state { get; set; }
            public string browser_download_url { get; set; }
            public long size { get; set; }
        }
        public sealed class Release {
            public bool? draft { get; set; }
            public bool? prerelease { get; set; }
            public string published_at { get; set; }
            public string tag_name { get; set; }
            public Asset[] assets { get; set; }

            internal Asset Find(string name, Version version, long limit) {
                if (assets == null) return null;
                var matches = assets.Where(a => a != null && a.name == name).ToArray();
                if (matches.Length != 1) return null;
                var asset = matches[0];
                if (asset.state != "uploaded" || asset.size <= 0 || asset.size > limit ||
                    asset.browser_download_url != Downloads + version + "/" + name) return null;
                return asset;
            }
        }

        static void Copy(Stream source, Stream output, long limit) {
            var buffer = new byte[65536];
            int count;
            while ((count = source.Read(buffer, 0, buffer.Length)) != 0) {
                if ((limit -= count) < 0) throw new InvalidDataException("Release too large.");
                output.Write(buffer, 0, count);
            }
        }

        static void Fetch(string url, Stream output, long limit) {
#if INSTALLER_TEST
            using (var file = File.OpenRead(InstallerTests.Fixture(url))) Copy(file, output, limit);
#else
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
            Uri uri = new Uri(url);
            for (int redirects = 0; redirects < 4; redirects++) {
                var request = (HttpWebRequest)WebRequest.Create(uri);
                request.UserAgent = "MyLifeGraph-Windows-Updater";
                request.AllowAutoRedirect = false;
                request.Timeout = request.ReadWriteTimeout = 15000;
                using (var response = (HttpWebResponse)request.GetResponse()) {
                    if (response.StatusCode == HttpStatusCode.OK) {
                        if (response.ContentLength > limit) throw new InvalidDataException();
                        Copy(response.GetResponseStream(), output, limit);
                        return;
                    }
                    if ((int)response.StatusCode < 300 || (int)response.StatusCode >= 400 ||
                        !Uri.TryCreate(uri, response.Headers["Location"], out uri) ||
                        uri.Scheme != "https" || !uri.IsDefaultPort || uri.UserInfo != "" ||
                        (uri.Host != "release-assets.githubusercontent.com" &&
                         uri.Host != "objects.githubusercontent.com"))
                        throw new InvalidDataException("Unexpected release redirect.");
                }
            }
            throw new InvalidDataException("Too many redirects.");
#endif
        }

        static byte[] Read(string url, long limit) {
            using (var output = new MemoryStream()) {
                Fetch(url, output, limit);
                return output.ToArray();
            }
        }

        internal static Release Newest(Version installed) {
            Release best = null;
            var json = new JavaScriptSerializer { MaxJsonLength = MaxPage };
            for (int page = 1; page <= 3; page++) {
                string text = Encoding.UTF8.GetString(Read(Feed + page, MaxPage));
                var releases = json.Deserialize<Release[]>(text);
                if (releases == null || releases.Length > 100) throw new InvalidDataException();
                foreach (var release in releases) {
                    if (release == null || release.draft != false || release.prerelease != false ||
                        String.IsNullOrEmpty(release.published_at) || release.tag_name == null ||
                        !release.tag_name.StartsWith("windows-v", StringComparison.Ordinal)) continue;
                    Version v = Installer.VersionOf(release.tag_name.Substring(9));
                    if (v == null || v <= installed ||
                        release.Find(Installer.SetupName, v, MaxSetup) == null ||
                        release.Find(Installer.SetupName + ".sig", v, 1024) == null) continue;
                    best = release;
                    installed = v;
                }
                if (releases.Length < 100) return best;
            }
            throw new InvalidDataException("Incomplete release list.");
        }

        internal static void Check(Version installed) {
            var release = Newest(installed);
            if (release == null) return;
            var version = Installer.VersionOf(release.tag_name.Substring(9));
            var setup = release.Find(Installer.SetupName, version, MaxSetup);
            var sig = release.Find(Installer.SetupName + ".sig", version, 1024);
            var signature = Read(sig.browser_download_url, sig.size);
            var dir = Path.Combine(Installer.Root, "download-" + Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(dir);
            Installer.PlainPath(dir);
            string path = Path.Combine(dir, Installer.SetupName);
            try {
                using (var file = new FileStream(path, FileMode.CreateNew, FileAccess.Write))
                    Fetch(setup.browser_download_url, file, setup.size);
                // Keep the verified file read-locked through CreateProcess.
                using (var file = File.OpenRead(path)) {
                    if (file.Length != setup.size || signature.Length != sig.size)
                        throw new InvalidDataException("Incomplete download.");
                    var message = Installer.SetupName + " " + release.tag_name + "\n" +
                        Installer.Hash(file) + "\n";
                    Installer.Verify(Encoding.ASCII.GetBytes(message), signature);
                    using (var child = Installer.Start(path, "--stage")) {
                        child.WaitForExit();
                        if (child.ExitCode != 0) throw new IOException("Could not stage update.");
                    }
                }
            } finally {
                File.Delete(path);
                Directory.Delete(dir, false);
            }
        }

        [STAThread] static int Main(string[] args) {
            if (args.Length == 1 && args[0] == "--check") {
                try {
                    // A concurrent check, rate limit or offline session is harmless.
                    using (new FileStream(Path.Combine(Installer.Root, "update.lock"),
                            FileMode.OpenOrCreate, FileAccess.Write, FileShare.None, 1,
                            FileOptions.DeleteOnClose))
                        Check(new Version(Build.Number));
                    return 0;
                } catch (Exception ex) { Console.Error.WriteLine(ex.Message); return 1; }
            }
            // Test exactly the signed version selected by a freshly extracted
            // setup. No shortcuts, user installation, network or real profiles.
            if (args.Length == 1 && (args[0] == "--smoke" ||
                args[0] == "--smoke-account" || args[0] == "--smoke-blocking")) {
                string root = AppDomain.CurrentDomain.BaseDirectory.TrimEnd(Path.DirectorySeparatorChar);
                var version = Installer.Current(root);
                if (version == null) return 1;
                string exe = Path.Combine(root, "app-" + version, Installer.App);
                using (var app = System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo(exe, args[0]) {
                    UseShellExecute = false, WorkingDirectory = Environment.CurrentDirectory
                })) {
                    app.WaitForExit();
                    return app.ExitCode;
                }
            }
            if (args.Length != 0) return 2;
            try {
                var current = Installer.Current(Installer.Root);
                if (current == null) throw new InvalidDataException("Missing installation.");
                string folder = Path.Combine(Installer.Root, "app-" + current);
                using (Installer.Start(Path.Combine(folder, Installer.App), "")) { }
                // The verified versioned worker keeps the updater itself current.
                // Neither downloading nor staging blocks Flutter startup or exit.
                try { using (Installer.Start(Path.Combine(folder, Installer.Launcher), "--check")) { } }
                catch (Exception) { }
                return 0;
            } catch (Exception ex) {
                Console.Error.WriteLine(ex.Message);
#if !INSTALLER_TEST
                MessageBox.Show("Could not open MyLifeGraph. Run the installer again.", "MyLifeGraph",
                    MessageBoxButtons.OK, MessageBoxIcon.Error);
#endif
                return 1;
            }
        }
    }
}
