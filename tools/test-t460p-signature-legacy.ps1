# Linux host test. Reads optional 2.0 reference metadata and exercises shell receipts.
param([string]$LegacyApi)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$runner = Join-Path $root 'tools/run-t460p-signature-native.ps1'
$bootstrap = Join-Path $root 'lab/t460p-signature-bootstrap.ps1'

function Load-TestFunction($Path, $Name) {
    $tokens = $null
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$tokens, [ref]$errors)
    if ($errors.Count -ne 0) { throw ($errors | Out-String) }
    $node = $ast.Find({ param($x)
        $x -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $x.Name -eq $Name
    }, $true)
    return [scriptblock]::Create($node.Extent.Text)
}

function Get-PublicMethods($AssemblyPath, $Namespace, $TypeName) {
    $stream = [IO.File]::OpenRead($AssemblyPath)
    $pe = [System.Reflection.PortableExecutable.PEReader]::new($stream)
    try {
        $reader = [System.Reflection.Metadata.PEReaderExtensions]::GetMetadataReader($pe)
        foreach ($typeHandle in $reader.TypeDefinitions) {
            $type = $reader.GetTypeDefinition($typeHandle)
            if ($reader.GetString($type.Namespace) -ne $Namespace -or $reader.GetString($type.Name) -ne $TypeName) { continue }
            foreach ($handle in $type.GetMethods()) {
                $m = $reader.GetMethodDefinition($handle)
                if (($m.Attributes -band [System.Reflection.MethodAttributes]::MemberAccessMask) -eq 'Public') {
                    $reader.GetString($m.Name)
                }
            }
            return
        }
        throw "Type missing: $Namespace.$TypeName"
    } finally { $pe.Dispose() }
}

if ($LegacyApi) {
    $core = Join-Path $LegacyApi 'mscorlib.dll'
    $systemAssembly = Join-Path $LegacyApi 'System.dll'
    $hashMethods = @(Get-PublicMethods $core 'System.Security.Cryptography' 'HashAlgorithm')
    if ('Clear' -notin $hashMethods -or 'ComputeHash' -notin $hashMethods -or 'Dispose' -in $hashMethods) {
        throw 'Expected legacy HashAlgorithm surface'
    }
    foreach ($pair in @(
        @($core, 'System.Security.Cryptography', 'SHA256', 'Create'),
        @($core, 'System.IO', 'Stream', 'Close'),
        @($core, 'System.IO', 'File', 'ReadAllLines'),
        @($core, 'System.IO', 'File', 'ReadAllText'),
        @($core, 'System', 'UInt32', 'TryParse'),
        @($systemAssembly, 'System.Security.Cryptography.X509Certificates', 'X509Store', 'Close'),
        @($systemAssembly, 'System.Diagnostics', 'FileVersionInfo', 'GetVersionInfo')
    )) {
        if ($pair[3] -notin @(Get-PublicMethods $pair[0] $pair[1] $pair[2])) { throw "Legacy method not found: $pair" }
    }
    Write-Output 'PASS: CLR 2.0 reference surface, SHA Clear present and public Dispose absent'
}

$fixture = New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) "w76-b31-$([Guid]::NewGuid().ToString('N'))")
try {
    $run = $fixture.FullName
    $toolPath = Join-Path $run 'test image'
    [IO.File]::WriteAllBytes($toolPath, [byte[]]@(97,98,99))
    $toolPin = 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'
    foreach ($file in @($bootstrap, $runner)) {
        . (Load-TestFunction $file 'Get-Sha256')
        if ((Get-Sha256 $toolPath) -ne $toolPin) { throw "Hash mismatch: $file" }
        # Reopening with exclusive sharing detects a leaked stream.
        $stream = [IO.File]::Open($toolPath, 'Open', 'ReadWrite', 'None')
        $stream.Close()
    }
    Write-Output 'PASS: both hash helpers returned known SHA-256 and closed the input'

    foreach ($name in @('Get-StockModuleRejection','Write-ProvenanceRejection','Invoke-Observed')) {
        . (Load-TestFunction $runner $name)
    }
    $providerPins = @{ 'wintrust.dll' = 'a' * 64 }
    $system = Join-Path $run 'System32'
    $providerPath = "$system\wintrust.dll"
    [IO.File]::WriteAllBytes($providerPath, [byte[]]@(97,98,99))
    $env:W76_TEST_PROVIDER = $providerPath
    $observerPath = Join-Path $run 'fake observer'
    $fake = @'
#!/bin/sh
printf 'out' > "$2"
printf 'err' > "$3"
printf 'image\t%s\n' "$4" > "$1"
case "$5" in
  malformed) printf 'child_exit\tnot-a-number\n' >> "$1"; exit 1 ;;
  mismatch) printf 'child_exit\t0\n' >> "$1"; exit 2 ;;
  provider) printf 'load\t%s\nchild_exit\t0\n' "$W76_TEST_PROVIDER" >> "$1"; exit 0 ;;
  missing) rm "$1"; exit 125 ;;
  *) printf 'child_exit\t%s\n' "$5" >> "$1"; exit "$5" ;;
esac
'@
    [IO.File]::WriteAllText($observerPath, $fake + "`n")
    chmod u+x $observerPath
    foreach ($code in @(0,1,2,37)) {
        $id = "exit-$code"
        $result = Invoke-Observed $id @([string]$code) $false
        if (!$result.complete -or $result.exit -ne $code -or
            (Get-Content -LiteralPath (Join-Path $run "$id.exit.txt")) -ne $code -or
            (Get-Content -LiteralPath (Join-Path $run "$id.stdout.txt")) -ne 'out' -or
            (Get-Content -LiteralPath (Join-Path $run "$id.stderr.txt")) -ne 'err') { throw "Exit receipt: $code" }
    }
    foreach ($case in @('malformed','mismatch','missing')) {
        $result = Invoke-Observed $case @($case) $false
        if ($result.complete) { throw "Incomplete receipt admitted: $case" }
    }
    $result = Invoke-Observed 'missing-providers' @('0') $true
    if ($result.complete) { throw 'Required provider observations missing' }
    $result = Invoke-Observed 'wrong-provider-hash' @('provider') $false
    $rejections = @(Import-Csv -LiteralPath (Join-Path $run 'wrong-provider-hash.provenance-rejections.tsv') -Delimiter "`t")
    if ($result.complete -or $result.exit -ne 0 -or $rejections.Count -ne 1 -or
        $rejections[0].module -ne $providerPath -or $rejections[0].expected_sha256 -ne $providerPins['wintrust.dll'] -or
        $rejections[0].actual_sha256 -ne $toolPin -or $rejections[0].reason -ne 'provider-hash-mismatch') {
        throw 'Provider mismatch was admitted or incompletely diagnosed'
    }
    $observerPath = Join-Path $run 'no such executable'
    $result = Invoke-Observed 'missing-exe' @('0') $false
    if ($result.complete -or $null -ne $result.exit) { throw 'Stale child exit reused' }
    Write-Output 'PASS: separate output and exits 0/1/2/37, and six blocked receipt cases including exact mismatch diagnostics'
} finally {
    Remove-Item Env:W76_TEST_PROVIDER -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $fixture.FullName -Recurse
}
