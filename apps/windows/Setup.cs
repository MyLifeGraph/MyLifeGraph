using System;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Windows.Forms;

namespace MyLifeGraph.Windows {
    internal static class Setup {
        static byte[] Read(ZipArchive zip, string name) {
            using (var stream = zip.GetEntry(name).Open())
            using (var data = new MemoryStream()) {
                stream.CopyTo(data);
                return data.ToArray();
            }
        }

        static void Extract(string stage, Version version) {
            using (var data = Assembly.GetExecutingAssembly().GetManifestResourceStream("Windows.zip"))
            using (var zip = new ZipArchive(data, ZipArchiveMode.Read)) {
                var files = Installer.ReadManifest(version, Read(zip, Installer.Manifest),
                    Read(zip, Installer.Signature));
                foreach (var entry in zip.Entries) {
                    var name = entry.FullName;
                    if (name != Installer.Manifest && name != Installer.Signature && !files.Remove(name))
                        throw new InvalidDataException("Unexpected file.");
                    var path = Installer.PayloadPath(stage, name);
                    var folder = Path.GetDirectoryName(path);
                    Directory.CreateDirectory(folder);
                    Installer.PlainPath(folder);
                    using (var input = entry.Open())
                    using (var output = new FileStream(path, FileMode.CreateNew, FileAccess.Write))
                        input.CopyTo(output);
                }
            }
            Installer.VerifyFolder(stage, version);
        }

        static void Shortcut(string folder, string target) {
            if (String.IsNullOrEmpty(folder)) return;
            Directory.CreateDirectory(folder);
            dynamic shell = Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
            dynamic link = shell.CreateShortcut(Path.Combine(folder, "MyLifeGraph.lnk"));
            link.TargetPath = target;
            link.WorkingDirectory = Path.GetDirectoryName(target);
            link.IconLocation = target + ",0";
            link.Save();
        }

        static void Install(string root, bool stageOnly, bool smoke) {
            var version = new Version(Build.Number);
            var current = Installer.Current(root);
            if (stageOnly && (current == null || version <= current)) return;
            if (current == null || version > current) {
                var stage = Path.Combine(root, "install-" + Guid.NewGuid().ToString("N"));
                Directory.CreateDirectory(stage);
                Installer.PlainPath(stage);
                Extract(stage, version);
                string target = Path.Combine(root, "app-" + version);
                // Only complete, verified directories are visible to the launcher.
                // Preserve damaged copies so a retry never overwrites unknown data.
                if (Directory.Exists(target)) {
                    Installer.PlainPath(target);
                    Directory.Move(target, Path.Combine(root, "damaged-" + Guid.NewGuid().ToString("N")));
                }
                Directory.Move(stage, target);
                current = version;
            }
            if (stageOnly) return;
            string launcher = Path.Combine(root, Installer.Launcher);
            string source = Path.Combine(root, "app-" + current, Installer.Launcher);
            var temp = Path.Combine(root, Guid.NewGuid().ToString("N") + ".tmp");
            File.Copy(source, temp);
            if (File.Exists(launcher)) {
                Installer.PlainPath(launcher);
                File.Replace(temp, launcher, null);
            } else File.Move(temp, launcher);
            if (smoke) return;
#if INSTALLER_TEST
            Shortcut(Path.Combine(root, "Start Menu"), launcher);
            Shortcut(Path.Combine(root, "Desktop"), launcher);
#else
            Shortcut(Environment.GetFolderPath(Environment.SpecialFolder.Programs), launcher);
            try { Shortcut(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), launcher); }
            catch (Exception) { /* A managed desktop may be read-only. */ }
#endif
        }

        [STAThread] static int Main(string[] args) {
            bool stage = args.Length == 1 && args[0] == "--stage";
            bool smoke = args.Length == 1 && args[0] == "--smoke";
            if (args.Length != 0 && !stage && !smoke) return 2;
            try {
                string root = smoke ? Path.Combine(Environment.CurrentDirectory, "windows-smoke",
                    Guid.NewGuid().ToString("N")) : Installer.Root;
                Directory.CreateDirectory(root);
                Installer.PlainPath(root);
                using (new FileStream(Path.Combine(root, "install.lock"),
                        FileMode.OpenOrCreate, FileAccess.Write, FileShare.None, 1,
                        FileOptions.DeleteOnClose))
                    Install(root, stage, smoke);
                if (!stage && !smoke) {
                    using (Installer.Start(Path.Combine(root, Installer.Launcher), "")) { }
                }
                return 0;
            } catch (Exception ex) {
                Console.Error.WriteLine(ex.Message);
#if !INSTALLER_TEST
                if (!stage && !smoke) MessageBox.Show(
                    "Could not install MyLifeGraph. Check disk space and download the installer again.",
                    "MyLifeGraph", MessageBoxButtons.OK, MessageBoxIcon.Error);
#endif
                return 1;
            }
        }
    }
}
