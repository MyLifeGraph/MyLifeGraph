using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;

namespace MyLifeGraph.Windows {
    // Shared by the installer and the small, stable shortcut target. The key is
    // compiled into both binaries. Never take a verification key from a release.
    internal static class Installer {
        internal const string App = "my_life_graph.exe";
        internal const string Launcher = "MyLifeGraph.exe";
        internal const string SetupName = "MyLifeGraph-Windows-x64-Setup.exe";
        internal const string Manifest = "windows-files.txt";
        internal const string Signature = "windows-files.sig";

#if INSTALLER_TEST
        internal static readonly string Root = Build.TestRoot;
#else
        internal static readonly string Root = Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            "Programs", "MyLifeGraph");
#endif

        internal static Version VersionOf(string value) {
            Version version;
            if (!Version.TryParse(value, out version) || version.Build < 0 ||
                version.Revision >= 0 || version.ToString() != value ||
                Math.Max(version.Major, Math.Max(version.Minor, version.Build)) > 65534)
                return null;
            return version;
        }

        internal static string Hash(Stream stream) {
            using (var sha = SHA256.Create())
                return BitConverter.ToString(sha.ComputeHash(stream)).Replace("-", "");
        }

        internal static void Verify(byte[] message, byte[] signature) {
            var csp = new CspParameters(24) { Flags = CspProviderFlags.CreateEphemeralKey };
            using (var rsa = new RSACryptoServiceProvider(csp)) {
                rsa.FromXmlString(Build.PublicKey);
                if (!rsa.VerifyData(message, "SHA256", signature))
                    throw new InvalidDataException("Invalid Windows release signature.");
            }
        }

        internal static void PlainPath(string path) {
            if ((File.GetAttributes(path) & FileAttributes.ReparsePoint) != 0)
                throw new InvalidDataException("Unexpected file link.");
        }

        // ZIP paths are generated with '/' even on Windows. Reject aliases,
        // alternate streams, rooted paths and duplicate paths before extraction.
        internal static string PayloadPath(string root, string relative) {
            foreach (string part in relative.Split('/')) {
                if (part.Length == 0 || part.Trim() != part || part.EndsWith(".") ||
                    part.IndexOfAny(Path.GetInvalidFileNameChars()) >= 0)
                    throw new InvalidDataException("Invalid file path.");
            }
            return Path.Combine(root, relative.Replace('/', '\\'));
        }

        internal static Dictionary<string, string> ReadManifest(Version version,
                byte[] bytes, byte[] signature) {
            Verify(bytes, signature);
            var lines = new UTF8Encoding(false, true).GetString(bytes).Split('\n');
            if (lines[0] != "MyLifeGraph-Windows-x64 windows-v" + version)
                throw new InvalidDataException("Wrong Windows release.");
            var files = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            foreach (string row in lines.Skip(1)) {
                if (row.Length <= 65 || row[64] != '\t') throw new InvalidDataException();
                string path = row.Substring(65);
                PayloadPath("", path);
                files.Add(path, row.Substring(0, 64));
            }
            foreach (var name in new[] { App, Launcher, "flutter_windows.dll",
                    "data/app.so", "data/icudtl.dat" })
                if (!files.ContainsKey(name)) throw new InvalidDataException("Missing Flutter file.");
            return files;
        }

        static IEnumerable<string> Contents(string dir) {
            PlainPath(dir);
            foreach (var path in Directory.EnumerateFiles(dir)) {
                PlainPath(path);
                yield return path;
            }
            foreach (var sub in Directory.EnumerateDirectories(dir))
                foreach (var path in Contents(sub)) yield return path;
        }

        // Verify the exact installed tree, including native DLLs and Flutter
        // assets, before launching anything. No unsigned extras or linked files.
        internal static void VerifyFolder(string dir, Version version) {
            var paths = Contents(dir).ToArray();
            var files = ReadManifest(version, File.ReadAllBytes(Path.Combine(dir, Manifest)),
                File.ReadAllBytes(Path.Combine(dir, Signature)));
            foreach (string path in paths) {
                string name = path.Substring(dir.Length + 1).Replace('\\', '/');
                if (name == Manifest || name == Signature) continue;
                string hash;
                using (var stream = File.OpenRead(path)) {
                    if (!files.TryGetValue(name, out hash) || Hash(stream) != hash)
                        throw new InvalidDataException("Unexpected or damaged file.");
                }
                files.Remove(name);
            }
            if (files.Count != 0) throw new InvalidDataException("Incomplete installation.");
        }

        internal static Version Current(string root) {
            PlainPath(root);
            var versions = Directory.EnumerateDirectories(root, "app-*")
                .Select(p => VersionOf(Path.GetFileName(p).Substring(4)))
                .Where(v => v != null).OrderByDescending(v => v);
            foreach (var version in versions) {
                try {
                    VerifyFolder(Path.Combine(root, "app-" + version), version);
                    return version;
                } catch (IOException) { }
                  catch (UnauthorizedAccessException) { }
                  catch (CryptographicException) { }
                  catch (InvalidDataException) { }
            }
            return null;
        }

        internal static Process Start(string path, string arguments) {
            return Process.Start(new ProcessStartInfo(path, arguments) {
                WorkingDirectory = Path.GetDirectoryName(path), UseShellExecute = false
            });
        }
    }
}
