using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Web.Script.Serialization;

// Windows system SQLite. Only application-owned statements, bound parameters.
public static class InfinitySqlite {
    const string DLL = "winsqlite3.dll";
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_open_v2(byte[] name, out IntPtr db, int flags, IntPtr vfs);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_get_autocommit(IntPtr db);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_close(IntPtr db);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_busy_timeout(IntPtr db,int ms);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern IntPtr sqlite3_errmsg(IntPtr db);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_prepare_v2(IntPtr db,byte[] sql,int n,out IntPtr stmt,IntPtr tail);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_bind_parameter_count(IntPtr stmt);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_bind_null(IntPtr stmt,int i);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_bind_text(IntPtr stmt,int i,byte[] value,int size,IntPtr destructor);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_step(IntPtr stmt);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_finalize(IntPtr stmt);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_column_count(IntPtr stmt);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern IntPtr sqlite3_column_name(IntPtr stmt,int n);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern IntPtr sqlite3_column_text(IntPtr stmt,int n);
    [DllImport(DLL, CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_column_bytes(IntPtr stmt,int n);
    static byte[] U8(string s) { return Encoding.UTF8.GetBytes(s+"\0"); }
    static string Z(IntPtr p) { if(p==IntPtr.Zero)return null; int n=0;while(Marshal.ReadByte(p,n)!=0)n++;byte[] b=new byte[n];Marshal.Copy(p,b,0,n);return Encoding.UTF8.GetString(b); }
    static void Check(int rc,IntPtr db) { if(rc!=0)throw new Exception("SQLite "+rc+": "+(db==IntPtr.Zero?"Cannot open database":Z(sqlite3_errmsg(db)))); }
    static List<Dictionary<string,object>> Query(IntPtr db,string sql,IList args) {
        IntPtr st=IntPtr.Zero;
        Check(sqlite3_prepare_v2(db,U8(sql),-1,out st,IntPtr.Zero),db);
        if(st==IntPtr.Zero)throw new Exception("Empty SQL statement");
        try {
            if(sqlite3_bind_parameter_count(st)!=args.Count)throw new Exception("Incorrect SQL parameter count");
            for(int i=0;i<args.Count;i++) {
                if(args[i]==null)Check(sqlite3_bind_null(st,i+1),db);
                else { string s=Convert.ToString(args[i],CultureInfo.InvariantCulture);byte[] b=U8(s);Check(sqlite3_bind_text(st,i+1,b,b.Length-1,new IntPtr(-1)),db); }
            }
            var rows=new List<Dictionary<string,object>>();int rc;
            while((rc=sqlite3_step(st))==100) {
                var row=new Dictionary<string,object>();
                for(int i=0;i<sqlite3_column_count(st);i++) {
                    IntPtr p=sqlite3_column_text(st,i);string value=null;
                    if(p!=IntPtr.Zero){byte[] b=new byte[sqlite3_column_bytes(st,i)];Marshal.Copy(p,b,0,b.Length);value=Encoding.UTF8.GetString(b);}
                    row[Z(sqlite3_column_name(st,i))]=value;
                }
                rows.Add(row);
            }
            if(rc!=101)Check(rc,db);
            return rows;
        } finally { sqlite3_finalize(st); }
    }
    // Separate handles preserve read-only enforcement. The worker owns all handles.
    const int ConnectionLimit = 8;
    static readonly Dictionary<string,IntPtr> handles = new Dictionary<string,IntPtr>();
    static readonly LinkedList<string> recent = new LinkedList<string>();
    static readonly object[] noArgs = new object[0];

    static void Close(string key) {
        IntPtr db;
        if (handles.TryGetValue(key, out db)) {
            handles.Remove(key);
            recent.Remove(key);
            sqlite3_close(db);
        }
    }

    static IntPtr Connection(string key, string path, bool readOnly) {
        IntPtr db;
        if (handles.TryGetValue(key, out db)) {
            recent.Remove(key);
            recent.AddLast(key);
            return db;
        }
        if (handles.Count >= ConnectionLimit) Close(recent.First.Value);
        try {
            Check(sqlite3_open_v2(U8(path),out db,readOnly?1:6,IntPtr.Zero),db);
            Check(sqlite3_busy_timeout(db,5000),db);
            Query(db,"PRAGMA foreign_keys=ON",noArgs);
        } catch {
            if (db != IntPtr.Zero) sqlite3_close(db);
            throw;
        }
        handles.Add(key,db);
        recent.AddLast(key);
        return db;
    }

    public static void Serve() {
        const int MaxFrameBytes = 128 * 1024 * 1024;
        var input = new BinaryReader(Console.OpenStandardInput());
        var output = new BinaryWriter(Console.OpenStandardOutput());
        try {
            while (true) {
                int size;
                try { size = input.ReadInt32(); }
                catch (EndOfStreamException) { break; }
                if (size <= 0 || size > MaxFrameBytes) break;
                byte[] request = input.ReadBytes(size);
                if (request.Length != size) break;
                byte[] response = Run(Encoding.UTF8.GetString(request));
                output.Write(response.Length);
                output.Write(response);
                output.Flush();
            }
        } finally {
            while (recent.First != null) Close(recent.First.Value);
        }
    }

    static byte[] Run(string json) {
        var serializer = new JavaScriptSerializer { MaxJsonLength=Int32.MaxValue, RecursionLimit=128 };
        var reply = new Dictionary<string,object>();
        IntPtr db = IntPtr.Zero;
        string key = null;
        bool transaction = false;
        var databaseTimer = new Stopwatch();
        try {
            var request = serializer.Deserialize<Dictionary<string,object>>(json);
            bool readOnly = Convert.ToBoolean(request["readonly"]);
            string path = (string)request["database"];
            key = (readOnly?"ro:":"rw:") + path;
            databaseTimer.Start();
            db = Connection(key,path,readOnly);
            // Read batches can explicitly delimit their snapshots or run VACUUM INTO.
            if (!readOnly) {
                Query(db,"BEGIN IMMEDIATE",noArgs);
                transaction = true;
            }
            var results = new List<object>();
            foreach (object raw in (IList)request["statements"]) {
                var command = (Dictionary<string,object>)raw;
                results.Add(Query(db,(string)command["sql"],(IList)command["params"]));
            }
            // Prepare the reply before committing so serialization failures can roll back.
            reply["ok"] = true;
            reply["results"] = results;
            reply["connections"] = handles.Count;
            databaseTimer.Stop();
            reply["database_elapsed_ms"] = databaseTimer.Elapsed.TotalMilliseconds;
            byte[] response = Encoding.UTF8.GetBytes(serializer.Serialize(reply));
            if (response.Length > 128 * 1024 * 1024) throw new Exception("SQLite reply exceeds the transport size limit");
            if (transaction) Query(db,"COMMIT",noArgs);
            if (sqlite3_get_autocommit(db) == 0) throw new Exception("SQLite batch left a transaction open");
            return response;
        } catch (Exception ex) {
            if (db != IntPtr.Zero && sqlite3_get_autocommit(db) == 0) {
                try { Query(db,"ROLLBACK",noArgs); } catch {}
            }
            if (key != null) Close(key);
            reply.Clear();
            reply["ok"] = false;
            reply["error"] = ex.Message;
            reply["connections"] = handles.Count;
            return Encoding.UTF8.GetBytes(serializer.Serialize(reply));
        }
    }
}
