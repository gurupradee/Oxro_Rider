$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$folder = Join-Path $root 'assets/images'
New-Item -ItemType Directory -Force -Path $folder | Out-Null
$logos = @{
    'gpay' = 'https://play-lh.googleusercontent.com/Wbik2RoUSGgWEg8ybAhFaMJO2fE7x9gqCXfwbmW0YPjh6TKcjKzecth8GaYkbUBYtLZXhyfVMpqkIuJgTM8p=w240-h480'
    'phonepe' = 'https://play-lh.googleusercontent.com/ARGoCZk-5QCKPpyTsGhn1WahhPbVMa95T1U7clwnI8gjtW-YNY96rAANqFkuENbU35IbYF2Gjg2UjZXA495x0A=w240-h480'
    'paytm' = 'https://play-lh.googleusercontent.com/WDGsMRuVENnZPEpV4DEaXw12qtMY3em85xpmZqcXzeh0iT_eXFtAU9VUj-Z7xNQQd5DMqrkKSs9D0qbI1rlt=w240-h480'
}
foreach ($name in $logos.Keys) {
    $file = Join-Path $folder "oxro_pay_$name.png"
    $temp = "$file.tmp"
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $logos[$name] -OutFile $temp
        $bytes = [System.IO.File]::ReadAllBytes($temp)
        if ($bytes.Length -lt 8 -or $bytes[0] -ne 137 -or $bytes[1] -ne 80 -or $bytes[2] -ne 78 -or $bytes[3] -ne 71) { throw 'Expected PNG icon; response was not PNG.' }
        Move-Item -Force $temp $file
        Write-Host "Saved $file"
    } catch { Write-Warning "Could not download $name : $_"; Remove-Item $temp -ErrorAction SilentlyContinue }
}
