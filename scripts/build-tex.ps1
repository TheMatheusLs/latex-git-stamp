#Requires -Version 5.1
<#
.SYNOPSIS
    Compiles a LaTeX document with automatic Git metadata injection.

.DESCRIPTION
    build-tex injects Git versioning metadata (branch, hash, tag, author, date)
    directly into the Git object store before compilation, bypassing fragile
    Git hooks. The metadata is consumed by the gitinfo2 LaTeX package to render
    a version stamp in the document footer.

    After a successful build, auxiliary files are cleaned automatically via
    latexmk -c, leaving only the final PDF.

.PARAMETER File
    Path to the .tex file to compile. Defaults to "main.tex" in the current
    directory. The .tex extension is optional.

.EXAMPLE
    build-tex
    Compiles main.tex in the current directory.

.EXAMPLE
    build-tex relatorio
    Compiles relatorio.tex in the current directory.

.EXAMPLE
    build-tex C:\projects\thesis\main.tex
    Compiles the specified file using its full path.

.NOTES
    Requirements:
        - latexmk (included in TeX Live / MiKTeX)
        - Git 2.0+
        - LaTeX packages: gitinfo2, tikz, xstring, xcolor, datetime

    The LaTeX source must use -shell-escape to allow \write18 calls.
    This script passes -shell-escape automatically to latexmk.

    Git metadata is written to .git/gitHeadInfo.gin, which is the file
    gitinfo2 expects. This file lives inside .git/ and is never tracked.

    Add to your PowerShell profile ($PROFILE) to use from any directory.
#>
function build-tex {
    [CmdletBinding()]
    param (
        [Parameter(Position = 0, HelpMessage = "Path to the .tex file. Defaults to main.tex.")]
        [string]$File = "main.tex"
    )

    # -------------------------------------------------------------------------
    # 1. Input validation
    # -------------------------------------------------------------------------

    # Normalise extension
    if (-not $File.EndsWith(".tex", [System.StringComparison]::OrdinalIgnoreCase)) {
        $File += ".tex"
    }

    if (-not (Test-Path $File)) {
        Write-Error "File '$File' not found in the current working directory."
        return
    }

    # -------------------------------------------------------------------------
    # 2. Git metadata injection
    #
    # Instead of relying on Git hooks (which break on fresh clones and in CI),
    # we query git log directly and write the result to .git/gitHeadInfo.gin —
    # the exact file that gitinfo2 reads at compile time.
    #
    # The format string reproduces the \renewcommand definitions that gitinfo2
    # would normally generate via its own hook scripts.
    # -------------------------------------------------------------------------

    $gitDir = git rev-parse --git-dir 2>$null

    if ($LASTEXITCODE -eq 0) {
        $ginFilePath = Join-Path $gitDir "gitHeadInfo.gin"

        # Extração atômica
        $branch  = git rev-parse --abbrev-ref HEAD
        $hash    = git rev-parse --short HEAD
        $date    = git log -1 --format="%ad" --date=short
        $isoDate = git log -1 --format="%ai"
        $author  = git log -1 --format="%an"
        
        # Desambiguação de Tag: Garante que o LaTeX receba um valor operável
        $tag = git describe --tags --exact-match 2>$null
        if ([string]::IsNullOrWhiteSpace($tag)) { $tag = $hash }

        # Constrói o payload com as variáveis limpas
        $gitFormat = (
            "\usepackage[yyyymmdd]{datetime}`n" +
            "\renewcommand{\gitMarkPref}{}`n" +
            "\renewcommand{\gitReln}{$tag}`n" +
            "\renewcommand{\gitAuthorIsoDate}{$isoDate}`n" +
            "\renewcommand{\gitAbbrevHash}{$hash}`n" +
            "\renewcommand{\gitBranch}{$branch}`n" +
            "\renewcommand{\gitAuthorDate}{$date}`n" +
            "\renewcommand{\gitAuthorName}{$author}"
        )

        [System.IO.File]::WriteAllText(
            $ginFilePath,
            $gitFormat,
            # UTF-8 sem BOM é imperativo para evitar falha no parser do TeX
            [System.Text.Encoding]::UTF8
        )

        Write-Host "⚙️  Git metadata synchronised (Atomic)." -ForegroundColor Cyan
    }
    else {
        Write-Warning "Not a Git repository. The PDF will be generated without version metadata."
    }

    # -------------------------------------------------------------------------
    # 3. Compilation
    # -------------------------------------------------------------------------

    Write-Host "⚙️  Compiling $File..." -ForegroundColor Cyan

    # Change to the .tex file's directory so that relative \input{} paths
    # inside the document resolve correctly regardless of where build-tex
    # was invoked from.
    $texDir  = Split-Path -Parent (Resolve-Path $File)
    $texFile = Split-Path -Leaf $File

    Push-Location $texDir
    latexmk -pdf -shell-escape -interaction=nonstopmode -halt-on-error $texFile
    $buildResult = $LASTEXITCODE
    Pop-Location

    # -------------------------------------------------------------------------
    # 4. Post-build cleanup
    # -------------------------------------------------------------------------

    if ($buildResult -eq 0) {
        Write-Host "🧹 Cleaning auxiliary files..." -ForegroundColor Yellow
        Push-Location $texDir
        latexmk -c $texFile | Out-Null
        Pop-Location
        Write-Host "✅ Build complete." -ForegroundColor Green
    }
    else {
        Write-Error "LaTeX compilation failed. Review the log file for details."
    }

    # -------------------------------------------------------------------------
    # 4. Post-build cleanup
    # -------------------------------------------------------------------------

    if ($LASTEXITCODE -eq 0) {
        Write-Host "🧹 Cleaning auxiliary files..." -ForegroundColor Yellow
        latexmk -c $File | Out-Null
        Write-Host "✅ Build complete." -ForegroundColor Green
    }
    else {
        Write-Error "LaTeX compilation failed. Review the log file for details."
    }
}