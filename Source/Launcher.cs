using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Windows.Forms;

[assembly: AssemblyTitle("WinOpt")]
[assembly: AssemblyDescription("WinOpt Toolbox")]
[assembly: AssemblyProduct("WinOpt")]
[assembly: AssemblyVersion("2026.12.04.0")]
[assembly: AssemblyFileVersion("2026.12.04.0")]

namespace WinOpt
{
    internal static class Launcher
    {
        [STAThread]
        private static void Main(string[] args)
        {
            string baseDir = Path.GetDirectoryName(Assembly.GetExecutingAssembly().Location);
            if (string.IsNullOrEmpty(baseDir)) { baseDir = AppDomain.CurrentDomain.BaseDirectory; }

            string script = Path.Combine(baseDir, @"App\WinOpt.ps1");
            if (!File.Exists(script))
            {
                MessageBox.Show(
                    "WinOpt.ps1 was not found in the App folder next to WinOpt.exe.\r\n\r\nExpected: " + script,
                    "WinOpt Toolbox",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error);
                return;
            }

            string windows = Environment.GetFolderPath(Environment.SpecialFolder.Windows);
            string powershell = Path.Combine(windows, @"System32\WindowsPowerShell\v1.0\powershell.exe");
            if (!File.Exists(powershell)) { powershell = "powershell.exe"; }

            // Windows PowerShell 5.1 reads .ps1 without a BOM as ANSI (GBK on zh-CN),
            // which mangles Chinese literals and breaks parsing. Repair the encoding
            // before launching so an edited script always starts.
            EnsureUtf8Bom(script);
            string appDir = Path.Combine(baseDir, "App");
            if (Directory.Exists(appDir))
            {
                foreach (string appScript in Directory.GetFiles(appDir, "*.ps1"))
                {
                    EnsureUtf8Bom(appScript);
                }
            }
            string modulesDir = Path.Combine(baseDir, "Modules");
            if (Directory.Exists(modulesDir))
            {
                foreach (string module in Directory.GetFiles(modulesDir, "*.psm1"))
                {
                    EnsureUtf8Bom(module);
                }
            }

            // Capture stderr so a failing script is reported instead of silently dying.
            string logDir = Path.Combine(baseDir, "Config", "logs");
            string errFile = Path.Combine(logDir, "launcher-error.log");
            string outFile = Path.Combine(logDir, "launcher-output.log");

            string arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File " + Quote(script);
            if (args != null)
            {
                for (int i = 0; i < args.Length; i++)
                {
                    arguments += " " + Quote(args[i]);
                }
            }

            ProcessStartInfo startInfo = new ProcessStartInfo();
            startInfo.FileName = powershell;
            startInfo.Arguments = arguments;
            startInfo.WorkingDirectory = baseDir;
            startInfo.UseShellExecute = false;
            startInfo.CreateNoWindow = true;
            startInfo.WindowStyle = ProcessWindowStyle.Hidden;
            startInfo.RedirectStandardError = true;
            startInfo.RedirectStandardOutput = true;
            startInfo.StandardErrorEncoding = System.Text.Encoding.UTF8;
            startInfo.StandardOutputEncoding = System.Text.Encoding.UTF8;

            try
            {
                Directory.CreateDirectory(logDir);
            }
            catch
            {
                // Logging is best effort only.
            }

            try
            {
                Process process = new Process();
                process.StartInfo = startInfo;
                process.EnableRaisingEvents = true;

                string stdErr = string.Empty;
                string stdOut = string.Empty;
                process.OutputDataReceived += delegate (object sender, System.Diagnostics.DataReceivedEventArgs e)
                {
                    if (e.Data != null) { stdOut += e.Data + Environment.NewLine; }
                };
                process.ErrorDataReceived += delegate (object sender, System.Diagnostics.DataReceivedEventArgs e)
                {
                    if (e.Data != null) { stdErr += e.Data + Environment.NewLine; }
                };

                process.Start();
                process.BeginOutputReadLine();
                process.BeginErrorReadLine();

                // Give the script a moment; if it dies right away, surface the reason.
                System.Threading.Thread.Sleep(2500);
                if (process.HasExited && stdErr.Length > 0)
                {
                    WriteLog(outFile, stdOut);
                    WriteLog(errFile, stdErr);
                    MessageBox.Show(
                        "WinOpt failed to start.\r\n\r\n" + stdErr.Trim() +
                        "\r\n\r\nDetails: " + errFile,
                        "WinOpt",
                        MessageBoxButtons.OK,
                        MessageBoxIcon.Error);
                    return;
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show(
                    "Failed to start WinOpt Toolbox.\r\n\r\n" + ex.Message,
                    "WinOpt",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error);
            }
        }

        /// <summary>
        /// Adds a UTF-8 BOM to a script that contains non-ASCII characters but has none.
        /// Windows PowerShell 5.1 would otherwise decode it with the system ANSI code page.
        /// </summary>
        private static void EnsureUtf8Bom(string path)
        {
            try
            {
                if (!File.Exists(path)) { return; }

                byte[] bytes = File.ReadAllBytes(path);
                if (bytes.Length >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF)
                {
                    return;
                }

                bool hasNonAscii = false;
                for (int i = 0; i < bytes.Length; i++)
                {
                    if (bytes[i] > 0x7F) { hasNonAscii = true; break; }
                }
                if (!hasNonAscii) { return; }

                string text = new System.Text.UTF8Encoding(false, true).GetString(bytes);
                File.WriteAllText(path, text, new System.Text.UTF8Encoding(true));
            }
            catch
            {
                // Best effort only; a real parse error is reported by the script itself.
            }
        }

        private static void WriteLog(string path, string content)        {
            try
            {
                File.AppendAllText(path, "[" + DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "]\r\n" + content + "\r\n", System.Text.Encoding.UTF8);
            }
            catch
            {
                // Ignore logging failures.
            }
        }

        private static string Quote(string value)
        {
            if (value == null) { return "\"\""; }
            if (value.Length == 0) { return "\"\""; }
            if (value.IndexOfAny(new char[] { ' ', '\t', '"' }) < 0) { return value; }
            return "\"" + value.Replace("\\", "\\\\").Replace("\"", "\\\"") + "\"";
        }
    }
}
