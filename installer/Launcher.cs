using System;
using System.Diagnostics;
using System.IO;
using System.Windows.Forms;

class Launcher {
    [STAThread]
    static int Main(string[] args) {
        string root = AppDomain.CurrentDomain.BaseDirectory;
        var ps = new ProcessStartInfo {
            FileName = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe"),
            Arguments = "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File \"" + Path.Combine(root, "start.ps1") + "\"" +
                (args.Length == 1 && args[0] == "/prepare" ? " -Prepare" : ""),
            WorkingDirectory = root, UseShellExecute = false, CreateNoWindow = true,
            RedirectStandardError = true
        };
        try {
            using (var child = Process.Start(ps)) {
                string errors = child.StandardError.ReadToEnd();
                child.WaitForExit();
                if (child.ExitCode != 0) throw new Exception(errors);
            }
            return 0;
        } catch (Exception e) {
            MessageBox.Show(e.Message, "Adli Delil", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }
}
