#!/usr/bin/env bash
# =============================================================================
# build-tex.sh
# Compiles a LaTeX document with automatic Git metadata injection.
#
# SYNOPSIS
#   build-tex [FILE]
#
# DESCRIPTION
#   Injects Git versioning metadata (branch, hash, tag, author, date)
#   directly into .git/gitHeadInfo.gin before compilation, bypassing fragile
#   Git hooks. The metadata is consumed by the gitinfo2 LaTeX package to
#   render a version stamp in the document footer.
#
#   The working directory is changed to the .tex file's directory before
#   calling latexmk, so that relative \input{} paths inside the document
#   resolve correctly regardless of where build-tex was invoked from.
#
#   After a successful build, auxiliary files are cleaned automatically
#   via latexmk -c, leaving only the final PDF.
#
# PARAMETERS
#   FILE   Path to the .tex file. Defaults to main.tex in the current
#          directory. The .tex extension is optional.
#
# EXAMPLES
#   build-tex
#   build-tex relatorio
#   build-tex /home/user/thesis/main.tex
#
# REQUIREMENTS
#   - latexmk (included in TeX Live)
#   - Git 2.0+
#   - LaTeX packages: gitinfo2, tikz, xstring, xcolor, datetime
#
# INSTALLATION
#   chmod +x build-tex.sh
#   sudo cp build-tex.sh /usr/local/bin/build-tex
#   # or, without sudo:
#   cp build-tex.sh ~/.local/bin/build-tex
#
# NOTES
#   The LaTeX source must load gitstamp-preamble.tex, which requires
#   -shell-escape for the \write18 dirty-tree detection call.
#   This script passes -shell-escape to latexmk automatically.
#
#   Git metadata is written to .git/gitHeadInfo.gin inside the repository
#   root. This file lives inside .git/ and is never tracked by Git.
# =============================================================================

set -euo pipefail

# -----------------------------------------------------------------------------
# Colour helpers
# -----------------------------------------------------------------------------
_cyan()    { printf '\033[0;36m%s\033[0m\n' "$*"; }
_yellow()  { printf '\033[0;33m%s\033[0m\n' "$*"; }
_green()   { printf '\033[0;32m%s\033[0m\n' "$*"; }
_warning() { printf '\033[0;33mWARNING: %s\033[0m\n' "$*" >&2; }
_error()   { printf '\033[0;31mERROR: %s\033[0m\n'   "$*" >&2; }

# -----------------------------------------------------------------------------
# 1. Input validation
# -----------------------------------------------------------------------------
FILE="${1:-main.tex}"

# Normalise extension
if [[ "$FILE" != *.tex && "$FILE" != *.TEX ]]; then
    FILE="${FILE}.tex"
fi

if [[ ! -f "$FILE" ]]; then
    _error "File '$FILE' not found."
    exit 1
fi

# Resolve absolute path so it stays valid after cd
FILE="$(cd "$(dirname "$FILE")" && pwd)/$(basename "$FILE")"
TEX_DIR="$(dirname "$FILE")"
TEX_FILE="$(basename "$FILE")"

# -----------------------------------------------------------------------------
# 2. Git metadata injection (Atomic Extraction Architecture)
#
# Each field is extracted with a dedicated git call, producing clean scalar
# values. This prevents raw Git syntax (e.g. "HEAD -> main") from breaking
# LaTeX macro expansion or introducing encoding artifacts in the TeX engine.
#
# The resulting file reproduces the \renewcommand definitions that gitinfo2
# would normally generate via its own hook scripts.
# -----------------------------------------------------------------------------
GIT_DIR="$(git rev-parse --git-dir 2>/dev/null || true)"

if [[ -n "$GIT_DIR" ]]; then
    GIN_FILE="${GIT_DIR}/gitHeadInfo.gin"

    # Atomic field extraction
    # Field reference:
    #   %ai  — author date, ISO 8601  (e.g. 2026-05-05 14:32:00 -0300)
    #   %ad  — author date, short     (e.g. 2026-05-05)
    #   %h   — abbreviated hash       (e.g. a3f2c1b)
    #   %an  — author name
    BRANCH="$(git rev-parse --abbrev-ref HEAD)"
    HASH="$(git rev-parse --short HEAD)"
    DATE="$(git log -1 --format='%ad' --date=short)"
    ISO_DATE="$(git log -1 --format='%ai')"
    AUTHOR="$(git log -1 --format='%an')"

    # Tag disambiguation: use exact tag if present, fall back to hash.
    # This guarantees \gitReln receives a clean value — no "(HEAD -> ...)"
    # syntax that would break LaTeX string comparisons in gitstamp-preamble.
    TAG="$(git describe --tags --exact-match 2>/dev/null || echo "$HASH")"

    # Build the .gin payload with clean variables
    # UTF-8 output — imperative to avoid BOM / encoding failures in the TeX parser
    {
        printf '\\usepackage[yyyymmdd]{datetime}\n'
        printf '\\renewcommand{\\gitMarkPref}{}\n'
        printf '\\renewcommand{\\gitReln}{%s}\n'         "$TAG"
        printf '\\renewcommand{\\gitAuthorIsoDate}{%s}\n' "$ISO_DATE"
        printf '\\renewcommand{\\gitAbbrevHash}{%s}\n'   "$HASH"
        printf '\\renewcommand{\\gitBranch}{%s}\n'       "$BRANCH"
        printf '\\renewcommand{\\gitAuthorDate}{%s}\n'   "$DATE"
        printf '\\renewcommand{\\gitAuthorName}{%s}\n'   "$AUTHOR"
    } > "$GIN_FILE"

    _cyan "⚙️  Git metadata synchronised (Atomic)."
else
    _warning "Not a Git repository. The PDF will be generated without version metadata."
fi

# -----------------------------------------------------------------------------
# 3. Compilation
#
# Flags used:
#   -pdf              — produce PDF output via pdflatex
#   -shell-escape     — required for \write18 (git status call inside LaTeX)
#   -interaction=nonstopmode  — do not pause on errors; log them instead
#   -halt-on-error    — exit with non-zero code on the first error
#
# The working directory is changed to the .tex file's location so that
# relative \input{} paths inside the document resolve correctly,
# regardless of where build-tex was invoked from.
# -----------------------------------------------------------------------------
_cyan "⚙️  Compiling ${TEX_FILE}..."

pushd "$TEX_DIR" > /dev/null
latexmk -pdf -shell-escape -interaction=nonstopmode -halt-on-error "$TEX_FILE"
BUILD_RESULT=$?
popd > /dev/null

# -----------------------------------------------------------------------------
# 4. Post-build cleanup
# -----------------------------------------------------------------------------
if [[ $BUILD_RESULT -eq 0 ]]; then
    _yellow "🧹 Cleaning auxiliary files..."
    pushd "$TEX_DIR" > /dev/null
    latexmk -c "$TEX_FILE" > /dev/null
    popd > /dev/null
    _green "✅ Build complete."
else
    _error "LaTeX compilation failed. Review the log file for details."
    exit 1
fi