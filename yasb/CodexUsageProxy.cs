using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Text;
using System.Threading.Tasks;
using System.Web.Script.Serialization;

// YASB 2.0.7 accepts numeric credit balances. Codex sends decimal strings.
internal static class CodexUsageProxy
{
    private static readonly JavaScriptSerializer Json = new JavaScriptSerializer();

    private static int Main(string[] args)
    {
        if (args.Length != 2 || args[0] != "app-server" || args[1] != "--stdio")
        {
            Console.Error.WriteLine("Expected app-server --stdio.");
            return 2;
        }

        try
        {
            var utf8 = new UTF8Encoding(false);
            Console.InputEncoding = utf8;
            Console.OutputEncoding = utf8;
            string pathFile = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "codex-cli.path");
            string codex = File.ReadAllText(pathFile).Trim();
            var startInfo = new ProcessStartInfo(codex, "app-server --stdio")
            {
                UseShellExecute = false,
                CreateNoWindow = true,
                RedirectStandardInput = true,
                RedirectStandardOutput = true,
                StandardOutputEncoding = utf8
            };

            using (Process server = Process.Start(startInfo))
            using (var input = new StreamReader(Console.OpenStandardInput(), utf8))
            {
                // JSON-RPC sends requests and responses independently on the two pipes.
                Task.Run(() => ForwardRequests(input, server));
                try
                {
                    string line;
                    while ((line = server.StandardOutput.ReadLine()) != null)
                    {
                        Console.WriteLine(NormalizeResponse(line));
                        Console.Out.Flush();
                    }

                    server.WaitForExit();
                    return server.ExitCode;
                }
                finally
                {
                    if (!server.HasExited)
                        server.Kill();
                }
            }
        }
        catch (Exception error)
        {
            Console.Error.WriteLine(error.Message);
            return 1;
        }
    }

    private static void ForwardRequests(StreamReader input, Process server)
    {
        try
        {
            string line;
            while ((line = input.ReadLine()) != null)
            {
                server.StandardInput.WriteLine(line);
                server.StandardInput.Flush();
            }

            server.StandardInput.Close();
            if (!server.WaitForExit(500))
                server.Kill();
        }
        catch (IOException)
        {
            // Codex closed its side of the pipe.
        }
        catch (InvalidOperationException)
        {
            // The process can exit while the input pipe is being closed.
        }
    }

    private static string NormalizeResponse(string line)
    {
        if (line.IndexOf("\"rateLimits\"", StringComparison.Ordinal) < 0)
            return line;

        try
        {
            var message = Json.DeserializeObject(line) as Dictionary<string, object>;
            var result = ReadObject(message, "result");
            bool changed = NormalizeBalance(ReadObject(result, "rateLimits"));
            var buckets = ReadObject(result, "rateLimitsByLimitId");
            if (buckets != null)
            {
                foreach (object bucket in buckets.Values)
                    changed |= NormalizeBalance(bucket as Dictionary<string, object>);
            }

            return changed ? Json.Serialize(message) : line;
        }
        catch (ArgumentException)
        {
            return line;
        }
    }

    private static Dictionary<string, object> ReadObject(Dictionary<string, object> parent, string key)
    {
        object value;
        return parent != null && parent.TryGetValue(key, out value)
            ? value as Dictionary<string, object>
            : null;
    }

    private static bool NormalizeBalance(Dictionary<string, object> limit)
    {
        var credits = ReadObject(limit, "credits");
        object value;
        decimal balance;
        if (credits == null || !credits.TryGetValue("balance", out value) ||
            !decimal.TryParse(value as string, NumberStyles.Float, CultureInfo.InvariantCulture, out balance))
            return false;

        balance = Math.Round(balance, 2, MidpointRounding.AwayFromZero);
        credits["balance"] = balance == decimal.Truncate(balance) ? decimal.Truncate(balance) : balance;
        return true;
    }
}
