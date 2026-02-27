$cacheFile = Join-Path $env:TEMP ".claude_usage_cache"
try {
    $creds = Get-Content "$env:USERPROFILE\.claude\.credentials.json" -Raw | ConvertFrom-Json
    $token = $creds.claudeAiOauth.accessToken
    if (-not $token) { exit 0 }
} catch { exit 0 }

try {
    $headers = @{
        "accept"         = "application/json"
        "anthropic-beta" = "oauth-2025-04-20"
        "authorization"  = "Bearer $token"
        "user-agent"     = "claude-code/2.1.11"
    }
    $r = Invoke-RestMethod "https://api.anthropic.com/oauth/usage" -Headers $headers -TimeoutSec 10
} catch { exit 0 }

if ($null -eq $r.five_hour.utilization -or $null -eq $r.seven_day.utilization) { exit 0 }

@(
    [math]::Round([double]$r.five_hour.utilization),
    [math]::Round([double]$r.seven_day.utilization),
    $r.five_hour.resets_at,
    $r.seven_day.resets_at
) | Set-Content $cacheFile -Encoding UTF8
