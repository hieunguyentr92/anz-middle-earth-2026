param(
  [string]$MarkdownPath = (Join-Path $PSScriptRoot 'itinerary-details.md'),
  [string]$HtmlPath = (Join-Path $PSScriptRoot 'details.html')
)

$markdown = [System.IO.File]::ReadAllText($MarkdownPath, [System.Text.Encoding]::UTF8)
$encoded = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($markdown))
$html = [System.IO.File]::ReadAllText($HtmlPath, [System.Text.Encoding]::UTF8)
$pattern = '(?s)(<!-- ITINERARY_BASE64_START -->\s*).*?(\s*<!-- ITINERARY_BASE64_END -->)'
$updated = [System.Text.RegularExpressions.Regex]::Replace(
  $html,
  $pattern,
  { param($match) $match.Groups[1].Value + $encoded + $match.Groups[2].Value },
  1
)

# Keep the embedded-source decoder independent of the generated base64 payload.
# This also repairs stale merge markers or payload-specific replace calls from
# older generated copies of details.html.
$decoderPattern = '(?s)const encoded = embeddedSource\.textContent.*?\.trim\(\);'
$decoderReplacement = @'
const encoded = embeddedSource.textContent.trim();
'@
$updated = [System.Text.RegularExpressions.Regex]::Replace(
  $updated,
  $decoderPattern,
  $decoderReplacement.Trim(),
  1
)

if ($updated -eq $html -and $html -notmatch [System.Text.RegularExpressions.Regex]::Escape($encoded)) {
  throw 'The embedded Markdown markers were not found in details.html.'
}

$utf8WithoutBom = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText($HtmlPath, $updated, $utf8WithoutBom)
Write-Output "Updated $HtmlPath from $MarkdownPath"
