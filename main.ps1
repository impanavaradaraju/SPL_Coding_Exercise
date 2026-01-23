$baseUrl = "https://data.seattle.gov/resource/tmmm-ytt6.json"

#building query parameters
$query = @{
    '$where' = "(checkoutyear > 2018 OR (checkoutyear = 2018 AND checkoutmonth >= 1)) AND (checkoutyear < 2022 OR (checkoutyear = 2022 AND checkoutmonth <= 12))"
    '$select' = "usageClass, checkouttype, materialtype, checkoutyear, checkoutmonth, checkouts, title, creator, subjects, publisher, publicationyear"
    '$limit' = 500 #can change this as per requirement 
}

#converting into a URL query string
$queryString = ($query.GetEnumerator() | ForEach-Object {
    "{0}={1}" -f $_.Key, [uri]::EscapeDataString([string]$_.Value)
}) -join "&"

$fullUrl = "{0}?{1}" -f $baseUrl, $queryString
Write-Host "Getting data from SPL Checkouts 2018 - 2022..."

#call using the Socrata API
try {
$rawData = Invoke-RestMethod -Uri $fullUrl -Method Get -ErrorAction Stop
}
catch {
Write-Error "Failed to retrieve data from Socrata API: $_"
exit 1
}
Write-Host "Records retrieved from database: $($rawData.Count)" #sanity check 

#normalizing and cleaning data for downstream 

$cleanData = foreach ($row in $rawData) {
    if (-not $row.CheckoutYear -or -not $row.CheckoutMonth -or -not $row.Title -or -not $row.Checkouts) {
        continue
    }

    $year = 0
    $month = 0
    $checkoutsInt = 0

    if (-not [int]::TryParse($row.CheckoutYear.ToString(), [ref]$year)) { continue }
    if (-not [int]::TryParse($row.CheckoutMonth.ToString(), [ref]$month)) { continue }
    if (-not [int]::TryParse($row.Checkouts.ToString(), [ref]$checkoutsInt)) { continue }

    #keeping only years we need
    if ($year -lt 2018 -or $year -gt 2022) { continue}
    if ($month -lt 1 -or $month -gt 12) { continue}

    #normalizing date to get year and month for downstrema analysis 
    try{
        $checkout = Get-Date -Year $year -Month $month -Day 1
    }
    catch {
        continue
    }

    #more normalization of fields in the database
    $normalizedTitle = $row.Title.Trim()
    $materialType = if($row.MaterialType) { $row.MaterialType.Trim() } else { "Unknown" }
    $usageClass = if($row.UsageClass) { $row.UsageClass.Trim() } else { "Unknown" }

    #the years in our dataset have [] in some rows, we are going to remove that []
    $publicationYear = $null
    if ($row.PublicationYear) {
        $normalizedpublicationYear = ($row.PublicationYear.ToString().Trim() -replace '\[(\d{4})\]', '$1')
    }


    [PSCustomObject]@{
        CheckoutDate     = $checkout
        Title            = $normalizedTitle
        MaterialType     = $materialType
        UsageClass       = $usageClass
        Checkouts       = $checkoutsInt
        ISBN             = if($row.ISBN) { $row.ISBN.Trim() } else { $null }
        Creator          = if($row.Creator) { $row.Creator.Trim() } else { $null }
        Subjects         = if($row.Subjects) { $row.Subjects.Trim() } else { $null }
        Publisher        = if($row.Publisher) { $row.Publisher.Trim() } else { $null }
        PublicationYear  = $normalizedpublicationYear
    }
}
Write-Host "Records after cleaning: $($cleanData.count)"

#Printing first 5 rows for a preview
Write-Host "'Printing first 5 rows :" -ForegroundColor Cyan
$cleanData | Select-Object -First 5 | Format-Table -AutoSize 


#write the data to a CSV for downstream analysis

$outputPath = "Library_Checkouts_2018-2022.csv"
try{
    $cleanData | Export-Csv -Path $outputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Cleaned data is written to $outputPath" -ForegroundColor Green
}
catch {
    Write-Error "Failed to write cleaned data to CSV file: $_"
    exit 1
}

###        I would upload the output file to sharepoint directly instead of storing it locally and this is how I would do it        ###
# PnP’s Add-PnPFile can upload a local file or even upload CSV content directly
# $sharePointSiteUrl = "https://sharepoint.com/sites/<SiteName>"
# $targetFolder = "Shared Documents/CheckoutReports"
# $fileNameToUpload = "Library_Checkouts_2018-2022.csv"
# Connect-PnPOnline -Url $sharePointSiteUrl -Interactive
# $csvText = $cleanData | ConvertTo-Csv -NoTypeInformation | Out-String

# try {
#     Add-PnPFile `
#         -Folder $targetFolder `
#         -FileName $fileNameToUpload `
#         -Content $csvText

#     Write-Host "Uploaded to SharePoint: $targetFolder/$fileNameToUpload" -ForegroundColor Green
# }
# catch {
#     Write-Error "Failed to upload to SharePoint: $_"
#     exit 1
# }
