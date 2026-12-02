param(
    [Parameter(Mandatory = $true)]
    [DateTimeOffset]$Since
)

# Azure VM Run Command returns only the last 4 KB of output.
foreach ($log in 'System', 'Application', 'OpenSSH/Operational') {
    Write-Output "$log events since $($Since.UtcDateTime.ToString('o')):"
    $filter = @{ LogName = $log; StartTime = $Since.UtcDateTime }
    if ($log -ne 'OpenSSH/Operational') {
        $filter.Level = 1, 2, 3 # Critical, Error, Warning
    }
    try {
        $events = Get-WinEvent -FilterHashtable $filter -MaxEvents 3 -ErrorAction Stop
        foreach ($event in $events) {
            $message = $event.Message -replace '\s+', ' '
            '{0:u} {1} {2} {3}: {4}' -f $event.TimeCreated.ToUniversalTime(), $event.ProviderName,
                $event.Id, $event.LevelDisplayName, $message.Substring(0, [Math]::Min(160, $message.Length))
        }
    } catch {
        if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') {
            Write-Output 'No matching events'
        } else {
            Write-Warning "Could not read ${log}: $_"
        }
    }
}

$marker = "$env:ProgramData\minikube-ci-test-started.txt"
if (Test-Path -LiteralPath $marker -ErrorAction Stop) {
    Get-Content -LiteralPath $marker -ErrorAction Stop
} else {
    Write-Output "Test startup marker not found: $marker"
}
