param([string]$Mode = 'xref', [string]$Targets = '', [string]$Patterns = '')
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
Add-Type -Path (Join-Path $here 'scan.cs')
[Scan]::Run('C:\Program Files (x86)\Steam\steamapps\common\Rob Run\GameAssembly.dll', 'C:\Users\ABC\Desktop\Cheats\2\RRTool_Public_NoKey\_dump\2026-12-02\dump.cs', $Mode, $Targets, $Patterns)