# 각 프로젝트의 tool/release.ps1이 프로젝트 레포에 릴리스를 만든 뒤 호출한다.
#   publish.ps1 -App chvalon -Tag v0.13.0-dev -Apk <apk 경로> -Page <프로젝트의 페이지 html> -Title "..." -Notes "..." [-Prerelease]
# 1) 공개 레포 webpgmlee/download 에 릴리스 "<App>-<Tag>"로 APK를 올린다.
# 2) 페이지의 APK 링크(download 레포 주소), <span data-ver>, <span data-size>를 새 릴리스로 고쳐
#    프로젝트 쪽 파일에 저장하고, 같은 폴더의 파일들을 이 레포의 <App>/ 에 복사해 push한다.
param(
  [Parameter(Mandatory = $true)][string]$App,
  [Parameter(Mandatory = $true)][string]$Tag,
  [Parameter(Mandatory = $true)][string]$Apk,
  [Parameter(Mandatory = $true)][string]$Page,
  [Parameter(Mandatory = $true)][string]$Title,
  [Parameter(Mandatory = $true)][string]$Notes,
  [switch]$Prerelease
)
$ErrorActionPreference = 'Stop'
$repo = 'webpgmlee/download'
$rel = "$App-$Tag"
$Apk = (Resolve-Path $Apk).Path
$Page = (Resolve-Path $Page).Path
$name = Split-Path $Apk -Leaf

git -C $PSScriptRoot pull -q --rebase
if ($LASTEXITCODE -ne 0) { throw 'download 레포 pull 실패' }

$flags = @()
if ($Prerelease) { $flags += '--prerelease' }
gh release create $rel $Apk --repo $repo --title $Title --notes $Notes @flags
if ($LASTEXITCODE -ne 0) { throw 'download 레포 릴리스 실패' }

$mb = [math]::Round((Get-Item $Apk).Length / 1MB)
$html = [IO.File]::ReadAllText($Page)
$html = $html -replace 'github\.com/webpgmlee/download/releases/download/[^"]+\.apk', "github.com/webpgmlee/download/releases/download/$rel/$name"
$html = $html -replace '(<span data-ver>)[^<]*', "`${1}$Tag"
$html = $html -replace '(<span data-size>)[^<]*', "`${1}${mb}MB"
[IO.File]::WriteAllText($Page, $html)

$dir = Join-Path $PSScriptRoot $App
New-Item -ItemType Directory -Force $dir | Out-Null
Get-ChildItem (Split-Path $Page) -File | Copy-Item -Destination $dir -Force

git -C $PSScriptRoot add $App
git -C $PSScriptRoot diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
  git -C $PSScriptRoot commit -q -m "$App $Tag"
  git -C $PSScriptRoot push -q
  if ($LASTEXITCODE -ne 0) { throw 'download 레포 push 실패' }
}
Write-Output "download 배포 완료: https://webpgmlee.github.io/download/$App/"
