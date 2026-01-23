# Reporting script example for getting titles with highest checkout, we are taking top 5 for this example

$topTitles = $cleanData | 
    Group-Object -Title | 
    ForEach-Object {[PSCustomObject]@{ 
        Title = $_.Name;
        TotalCheckouts = ($_.Group | Measure-Object -Checkouts -Sum).Sum}} | 
    Sort-Object TotalCheckouts -Descending | 
    Select-Object -First 5

Write-Host"Top titles by highest total checkouts:" - ForegroundColor Green
$topTitles | Format-Table -AutoSize
