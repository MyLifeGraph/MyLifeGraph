using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Windows.Forms;

[assembly: AssemblyTitle("MyLifeGraph for Windows")]
[assembly: AssemblyProduct("MyLifeGraph")]
[assembly: AssemblyVersion("0.1.56.1")]

namespace MyLifeGraph {
    // No installation or privileged writes. A launch never reuses executable
    // files from a previous run. Device plans and WebView profiles live outside.
    internal static class Launcher {
        [STAThread] static int Main(string[] args) {
            var files=new List<string>();
            var directories=new List<string>();
            var root=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "MyLifeGraph","Windows","Run",Guid.NewGuid().ToString("N"));
            string option=args.Length==1?args[0]:"";
            if(option!="--smoke" && option!="--smoke-account" && option!="--smoke-auth" &&
               option!="--smoke-blocking")option="";
            try {
                Directory.CreateDirectory(root);
                directories.Add(root);
                using(var data=Assembly.GetExecutingAssembly().GetManifestResourceStream("MyLifeGraph.payload"))
                using(var archive=new ZipArchive(data,ZipArchiveMode.Read)) {
                    foreach(var entry in archive.Entries) {
                        var parts=entry.FullName.Split('/');
                        var folder=root;
                        for(int i=0;i<parts.Length;i++) {
                            var part=parts[i];
                            if(part=="" || part=="." || part==".." || part.Trim()!=part ||
                                part.IndexOfAny(Path.GetInvalidFileNameChars())!=-1)
                                throw new InvalidDataException();
                            folder=Path.Combine(folder,part);
                            if(i==parts.Length-1)break;
                            if(!Directory.Exists(folder)) {
                                Directory.CreateDirectory(folder);
                                directories.Add(folder);
                            }
                            if((File.GetAttributes(folder)&FileAttributes.ReparsePoint)!=0)
                                throw new InvalidDataException();
                        }
                        using(var source=entry.Open())
                        using(var output=new FileStream(folder,FileMode.CreateNew,FileAccess.Write,FileShare.None)) {
                            files.Add(folder);
                            source.CopyTo(output);
                        }
                    }
                }
                var launch=new ProcessStartInfo(Path.Combine(root,"MyLifeGraph.exe"),option) {
                    UseShellExecute=false, WorkingDirectory=option==""?root:Environment.CurrentDirectory
                };
                using(var app=Process.Start(launch)) {
                    app.WaitForExit();
                    return app.ExitCode;
                }
            } catch(Exception) {
                if(option=="")MessageBox.Show("Could not start MyLifeGraph. Check disk space and download the file again.","MyLifeGraph");
                return 1;
            } finally {
                foreach(string file in files)try {File.Delete(file);}catch(IOException){}catch(UnauthorizedAccessException){}
                directories.Reverse();
                foreach(string dir in directories)try {Directory.Delete(dir,false);}catch(IOException){}catch(UnauthorizedAccessException){}
            }
        }
    }
}
