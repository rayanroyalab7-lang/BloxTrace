$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    function Invoke-RojoBuild($project, $destination) {
        & rojo build $project -o $destination
        if ($LASTEXITCODE -ne 0) { throw "Rojo failed on $project" }
    }
    Invoke-RojoBuild default.project.json BloxTrace.rbxm
    Invoke-RojoBuild default.project.json BloxTrace.rbxmx
    Invoke-RojoBuild demo/demo.project.json Demo.rbxlx
    Copy-Item tests/core.spec.luau tests/runner.server.luau -Force
    Invoke-RojoBuild tests/test.project.json Checks.rbxlx
    [xml]$xml = Get-Content BloxTrace.rbxmx -Raw -Encoding UTF8
    $scripts = $xml.SelectNodes('//Item')
    if ($scripts.Count -ne 4) { throw 'Incorrect instance count' }
    foreach ($item in $scripts) {
        $name = $item.SelectSingleNode('Properties/string[@name="Name"]').InnerText
        $file = if ($name -eq "BloxTrace") { 'init.server' } else { $name }
        $source = $item.SelectSingleNode('Properties/string[@name="Source"]').InnerText
        $wanted = Get-Content "src/$file.luau" -Raw -Encoding UTF8
        if ($source.Trim().Replace("`r","") -cne $wanted.Trim().Replace("`r","")) { throw "Source mismatch for $name" }
        Write-Output "Verified $name"
    }
} finally { Pop-Location }
