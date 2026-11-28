$ErrorActionPreference='Stop'
$source=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'sqlite_bridge.cs'))
Add-Type -TypeDefinition $source -ReferencedAssemblies 'System.Web.Extensions.dll','System.dll','System.Core.dll' -Language CSharp
[InfinitySqlite]::Serve()
