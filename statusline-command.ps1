[Console]::InputEncoding  = [Text.Encoding]::UTF8
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$inputData = [Console]::In.ReadToEnd()
if (-not $inputData.Trim()) { exit 0 }
$json = $inputData | ConvertFrom-Json

# Model
$model = $json.model.display_name

# Folder + git branch
$dir    = if ($json.workspace.current_dir) { $json.workspace.current_dir } elseif ($json.cwd) { $json.cwd } else { "" }
$folder = if ($dir) { Split-Path -Leaf $dir } else { "" }
$branch = ""
if ($dir) {
    $branch = git -C $dir symbolic-ref --short HEAD 2>$null
    if (-not $branch) { $branch = git -C $dir rev-parse --short HEAD 2>$null }
}

# Usage cache
$cacheFile = Join-Path $env:TEMP ".claude_usage_cache"
$fiveH = $sevenD = $fiveHReset = $sevenDReset = ""
if (Test-Path $cacheFile) {
    $lines = Get-Content $cacheFile
    if ($lines.Count -ge 4) {
        $fiveH = $lines[0].Trim(); $sevenD = $lines[1].Trim()
        $fiveHReset = $lines[2].Trim(); $sevenDReset = $lines[3].Trim()
    }
} else {
    Start-Process pwsh -ArgumentList @("-NoProfile","-NonInteractive","-WindowStyle","Hidden","-File","$env:USERPROFILE\.claude\fetch-usage.ps1") -WindowStyle Hidden
}

# Time delta helper
function Get-Delta([string]$iso) {
    if (-not $iso) { return "" }
    try {
        $diff = [DateTimeOffset]::Parse($iso).UtcDateTime - [DateTime]::UtcNow
        if ($diff.TotalSeconds -le 0) { return "now" }
        if ($diff.TotalDays -ge 1)    { return "$([int]$diff.TotalDays)d $($diff.Hours)h" }
        if ($diff.TotalHours -ge 1)   { return "$($diff.Hours)h $($diff.Minutes)m" }
        return "$($diff.Minutes)m"
    } catch { return "" }
}

# Context window
$ctxStr = $ctxTokensStr = ""
if ($json.context_window.used_percentage) {
    $pct = [math]::Round([double]$json.context_window.used_percentage)
    $ctxStr = "${pct}%"
    $cu = $json.context_window.current_usage
    if ($cu -and $json.context_window.context_window_size) {
        $used  = [long]$cu.cache_read_input_tokens + [long]$cu.cache_creation_input_tokens + [long]$cu.input_tokens + [long]$cu.output_tokens
        $total = [long]$json.context_window.context_window_size
        $ctxTokensStr = "$([int]($used/1000))k/$([int]($total/1000))k"
    }
}

# ANSI
$E    = [char]27
$RST  = "$E[0m"
$BOLD = "$E[1m"; $NBLD = "$E[22m"
$DIM  = "$E[2m"
$GRY  = "$E[38;2;156;162;175m"
$DGRY = "$E[90m"
$ORG  = "$E[38;5;208m"
$CYN  = "$E[38;2;76;208;222m"
$PRP  = "$E[38;2;192;103;222m"
$SEP  = "${DGRY} • ${RST}"
$PIPE = "${DGRY} | ${RST}"

# Build output (single line)
$out  = "${ORG}${BOLD}${model}${NBLD}${RST}"
$out += "${PIPE}${BOLD}${CYN}${folder}${NBLD}${RST}"
if ($branch) { $out += "${SEP}${BOLD}${PRP}${branch}${NBLD}${RST}" }

$first = $true
if ($fiveH) {
    $out += "${PIPE}${GRY}5h ${fiveH}%${RST}"
    $d = Get-Delta $fiveHReset; if ($d) { $out += " ${DIM}${GRY}(${d})${RST}" }
    $first = $false
}
if ($sevenD) {
    if (-not $first) { $out += $SEP }
    $out += "${GRY}7d ${sevenD}%${RST}"
    $d = Get-Delta $sevenDReset; if ($d) { $out += " ${DIM}${GRY}(${d})${RST}" }
}
if ($ctxStr) {
    $out += "${PIPE}${GRY}ctx ${ctxStr}${RST}"
    if ($ctxTokensStr) { $out += " ${DIM}${GRY}(${ctxTokensStr})${RST}" }
}

[Console]::Write($out + "`n")
