param(
    [string] $CommitMessage,
    [string] $Owner        = 'DorMagen86',
    [string] $Repo         = 'AnimalHome',
    [string] $Branch       = 'main',
    [string] $Remote       = 'origin',

    [string] $WorkflowFile,
    [switch] $WaitForWorkflow,
    [int] $TimeoutMin = 15,
    [int] $PollSec    = 10,

    [switch] $CheckPages,
    [string] $PagesBase = ''
)

$ErrorActionPreference = 'Stop'
function Say([string]$msg, [string]$color='Gray') { Write-Host -ForegroundColor $color $msg }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Ensure Git repo
try { git rev-parse --is-inside-work-tree *>$null } catch {
    Say '[gitpub] Current directory is not a Git repo. Run: git init' 'Red'; exit 1
}

# Ensure remote
$hasRemote = $false
try { $hasRemote = ((git remote) -split "\r?\n") -contains $Remote } catch {}
if (-not $hasRemote) {
    $httpsUrl = "https://github.com/$Owner/$Repo.git"
    Say ("[gitpub] No remote named {0}. Add it: git remote add {0} {1}" -f $Remote, $httpsUrl) 'Yellow'
    exit 1
}

# Commit if needed
$hasChanges = ((git status --porcelain) | Measure-Object).Count -gt 0
if (-not $CommitMessage -or $CommitMessage.Trim().Length -eq 0) {
    $CommitMessage = 'Auto update ' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss')
}
if ($hasChanges) {
    Say ("[gitpub] Committing: {0}" -f $CommitMessage) 'Cyan'
    git add -A
    git commit -m "$CommitMessage" | Out-Null
} else {
    Say '[gitpub] No local changes.' 'Yellow'
}

# Pull & Push
Say ("[gitpub] Pull --rebase {0}/{1}" -f $Remote, $Branch) 'Gray'
git pull --rebase $Remote $Branch | Out-Null

Say ("[gitpub] Push {0}/{1}" -f $Remote, $Branch) 'Gray'
git push $Remote $Branch | Out-Null

$HeadSha = (git rev-parse HEAD).Trim()
Say ("[gitpub] Pushed commit: {0}" -f $HeadSha) 'DarkGray'

# Wait for GitHub Actions
if ($WaitForWorkflow -and $WorkflowFile) {
    $apiBase = "https://api.github.com/repos/$Owner/$Repo/actions/workflows/$WorkflowFile/runs"
    $ub = [System.UriBuilder]::new($apiBase)
    $ub.Query = "branch=$Branch" + "&per_page=20"
    $api = $ub.Uri.AbsoluteUri
    Say ("[gitpub] Actions API = {0}" -f $api) 'DarkGray'

    $headers = @{ 'User-Agent' = 'gitpub-script' }
    if ($env:GH_TOKEN) { $headers['Authorization'] = "Bearer $env:GH_TOKEN" }
    elseif ($env:GITHUB_TOKEN) { $headers['Authorization'] = "Bearer $env:GITHUB_TOKEN" }

    Say '[gitpub] Waiting for GitHub Actions run...' 'Gray'
    $deadline = (Get-Date).AddMinutes($TimeoutMin)
    while ($true) {
        try {
            $resp = Invoke-RestMethod -Uri $api -Headers $headers -Method GET -ErrorAction Stop
            $run  = $resp.workflow_runs | Where-Object { $_.head_sha -eq $HeadSha } | Select-Object -First 1
            if ($run -and $run.status -eq 'completed') {
                if ($run.conclusion -eq 'success') { Say '[gitpub] Actions completed successfully.' 'Green'; break }
                else { Say ("[gitpub] Actions failed. Logs: {0}" -f $run.html_url) 'Red'; exit 1 }
            }
        } catch { Say ("[gitpub] API error: {0}" -f $_.Exception.Message) 'Yellow' }

        if ((Get-Date) -gt $deadline) { Say ("[gitpub] Timeout after {0} minutes." -f $TimeoutMin) 'Yellow'; exit 2 }
        Start-Sleep -Seconds $PollSec
    }
}

# Check GitHub Pages
if ($CheckPages) {
    if (-not $PagesBase) { $PagesBase = $Repo }
    $pagesUrl = "https://$Owner.github.io/$PagesBase/"
    try {
        $r = Invoke-WebRequest -Uri $pagesUrl -UseBasicParsing -TimeoutSec 15
        if ($r.StatusCode -eq 200) {
            Say ("[gitpub] Pages is live: {0}" -f $pagesUrl) 'Cyan'
            [console]::Beep(800,300); [console]::Beep(1000,300); [console]::Beep(1200,400)
        } else {
            Say ("[gitpub] Pages responded with status {0}" -f $r.StatusCode) 'Yellow'
        }
    } catch {
        Say '[gitpub] Could not reach Pages site.' 'Red'
        [console]::Beep(400,500); [console]::Beep(300,500)
    }
}
