param(
    [string]$OutputPath = "C:\Scripts\MailboxStorageUsage.csv",
    [switch]$IncludeRoomAndEquipment = $true,
    [switch]$IncludeShared = $true,
    [switch]$IncludeUser = $true,
    [switch]$IncludeArchive = $true,
    [string[]]$DomainsFilter
)

function Ensure-Module {
    param([string]$ModuleName)
    if (-not (Get-Module -ListAvailable -Name $ModuleName)) {
        Install-Module $ModuleName -Scope CurrentUser -Force
    }
    Import-Module $ModuleName -ErrorAction Stop
}

function To-GB {
    param([double]$Bytes)
    if ($Bytes -le 0) { return 0 }
    return [Math]::Round(($Bytes / 1GB), 3)
}

function Parse-ExoSizeStringToBytes {
    param([string]$SizeString)
    if ([string]::IsNullOrWhiteSpace($SizeString)) { return 0 }

    $m = [regex]::Match($SizeString, "\((?<bytes>[\d\.,]+)\s*bytes?\)", 'IgnoreCase')
    if ($m.Success) {
        $bytesClean = ($m.Groups['bytes'].Value -replace '[^\d]')
        $bytes = 0
        if ([long]::TryParse($bytesClean, [ref]$bytes)) { return $bytes }
    }

    $clean = $SizeString -replace ',', '.'
    $parts = $clean -split '\s+'
    if ($parts.Count -lt 2) { return 0 }

    $value = 0.0
    if (-not [double]::TryParse($parts[0], [ref]$value)) { return 0 }
    $unit = $parts[1].ToUpper()

    switch ($unit) {
        "B"  { return [long]$value }
        "KB" { return [long]($value * 1KB) }
        "MB" { return [long]($value * 1MB) }
        "GB" { return [long]($value * 1GB) }
        "TB" { return [long]($value * 1TB) }
        default { return 0 }
    }
}

Ensure-Module -ModuleName ExchangeOnlineManagement

Connect-ExchangeOnline -ShowBanner:$false

$recipientTypes = @()
if ($IncludeUser)               { $recipientTypes += 'UserMailbox' }
if ($IncludeShared)             { $recipientTypes += 'SharedMailbox' }
if ($IncludeRoomAndEquipment)   { $recipientTypes += 'RoomMailbox','EquipmentMailbox' }

if ($recipientTypes.Count -eq 0) { $recipientTypes = @('UserMailbox') }

$allMailboxes = Get-EXOMailbox -ResultSize Unlimited -RecipientTypeDetails $recipientTypes `
    -Properties ArchiveStatus,ArchiveName,IsInactiveMailbox,WhenCreatedUTC

if ($DomainsFilter -and $DomainsFilter.Count -gt 0) {
    $allMailboxes = $allMailboxes | Where-Object {
        $upnDomain = ($_.UserPrincipalName -split '@')[-1]
        $smtpDomain = ($_.PrimarySmtpAddress.ToString() -split '@')[-1]
        $DomainsFilter -contains $upnDomain -or $DomainsFilter -contains $smtpDomain
    }
}

if (-not $allMailboxes -or $allMailboxes.Count -eq 0) {
    Disconnect-ExchangeOnline -Confirm:$false
    exit 0
}

$results = New-Object System.Collections.Generic.List[object]
$total = $allMailboxes.Count
$index = 0

foreach ($mbx in $allMailboxes) {
    $index++
    Write-Progress -Activity "Coletando estatísticas" -Status "$index de $total" -PercentComplete ([int](($index / $total) * 100))

    $id = $mbx.UserPrincipalName

    try {
        $stat = Get-EXOMailboxStatistics -Identity $id -ErrorAction Stop
    } catch { continue }

    $totalBytes       = Parse-ExoSizeStringToBytes ($stat.TotalItemSize.ToString())
    $deletedBytes     = Parse-ExoSizeStringToBytes ($stat.TotalDeletedItemSize.ToString())
    $recoverableBytes = Parse-ExoSizeStringToBytes ($stat.DumpsterStatistics.TotalDumpsterSize.ToString())

    $archiveBytes = 0
    $archiveItemCount = 0

    if ($IncludeArchive -and $mbx.ArchiveStatus -and $mbx.ArchiveStatus -ne "None") {
        try {
            $archiveStat = Get-EXOMailboxStatistics -Identity $id -Archive -ErrorAction Stop
            $archiveBytes = Parse-ExoSizeStringToBytes ($archiveStat.TotalItemSize.ToString())
            $archiveItemCount = $archiveStat.ItemCount
        } catch {}
    }

    $combined = $totalBytes + $archiveBytes

    $obj = [pscustomobject]@{
        DisplayName                 = $mbx.DisplayName
        PrimarySmtpAddress          = $mbx.PrimarySmtpAddress.ToString()
        UserPrincipalName           = $id
        RecipientTypeDetails        = $mbx.RecipientTypeDetails
        IsInactiveMailbox           = $mbx.IsInactiveMailbox
        WhenCreatedUTC              = $mbx.WhenCreatedUTC

        Mailbox_ItemCount           = $stat.ItemCount
        Mailbox_TotalItemSize_Bytes = $totalBytes
        Mailbox_TotalItemSize_GB    = To-GB $totalBytes
        Mailbox_DeletedSize_Bytes   = $deletedBytes
        Mailbox_DeletedSize_GB      = To-GB $deletedBytes
        Mailbox_Recoverable_Bytes   = $recoverableBytes
        Mailbox_Recoverable_GB      = To-GB $recoverableBytes

        Archive_Status              = $mbx.ArchiveStatus
        Archive_ItemCount           = $archiveItemCount
        Archive_TotalItemSize_Bytes = $archiveBytes
        Archive_TotalItemSize_GB    = To-GB $archiveBytes

        Total_Combined_Bytes        = $combined
        Total_Combined_GB           = To-GB $combined
    }

    $results.Add($obj) | Out-Null
}

$results | Sort-Object Total_Combined_Bytes -Descending |
    Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8

Disconnect-ExchangeOnline -Confirm:$false

