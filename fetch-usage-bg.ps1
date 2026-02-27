Start-Process pwsh -ArgumentList @(
    "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden",
    "-File", "$env:USERPROFILE\.claude\fetch-usage.ps1"
) -WindowStyle Hidden
