# latex-git-stamp 🔖

> Compile LaTeX documents with automatically injected Git metadata — hash, branch, tag, and a visual dirty-tree warning — without fragile hooks.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows](https://img.shields.io/badge/Windows-PowerShell_5.1%2B-blue?logo=powershell)](scripts/build-tex.ps1)
[![Platform: Linux/macOS](https://img.shields.io/badge/Linux%2FmacOS-Bash-green?logo=gnubash)](scripts/build-tex.sh)
[![Requires: latexmk](https://img.shields.io/badge/Requires-latexmk-orange)](https://ctan.org/pkg/latexmk)

---

## What it is

**latex-git-stamp** is a build system for LaTeX documents that automatically injects Git versioning information into the generated PDF. It is designed for dissertations, theses, technical reports, and scientific papers where document version control matters.

The system provides two visual information layers:

- **Automatic footer** on every page showing branch, abbreviated hash, tag (when present), and the date of the last commit
- **Prominent warning banner** (red) when the document is compiled with uncommitted changes (*dirty working tree*)

No Git hooks are required. Metadata is injected directly at compile time, making the system robust on fresh clones, CI environments, and collaborators' machines.

---

## Demo

### Footer on a clean repository

```
Branch: main @ a3f2c1b • Tag: v2.1 • Date: 2026-05-05
```

### Warning on a dirty working tree

```
┌─────────────────────────────────────────────────────────────────┐
│  [ WARNING: DIRTY WORKING TREE ]                                │
│  This document contains changes not yet committed to Git.       │
│  Its content may differ from the last saved commit.             │
└─────────────────────────────────────────────────────────────────┘
```

> 💡 The warning is rendered as a full-width TikZ overlay at the bottom of every page — impossible to overlook.

---

## Requirements

| Component | Minimum version | Install |
|---|---|---|
| TeX Live or MiKTeX | 2020+ | [tug.org/texlive](https://tug.org/texlive/) |
| latexmk | any | included in TeX Live |
| Git | 2.0+ | [git-scm.com](https://git-scm.com/) |
| PowerShell *(Windows)* | 5.1+ | included in Windows 10/11 |
| Bash *(Linux/macOS)* | 3.2+ | included in the OS |

**Required LaTeX packages** (all included in TeX Live Full):

```
tikz  •  xstring  •  gitinfo2  •  xcolor  •  datetime
```

---

## Installation

### Windows (PowerShell)

**1. Clone the repository:**

```powershell
git clone https://github.com/your-username/latex-git-stamp.git
cd latex-git-stamp
```

**2. Find your PowerShell profile:**

```powershell
# Show the profile path
echo $PROFILE

# Open it in an editor (creates it if it does not exist)
notepad $PROFILE
```

**3. Paste the contents of `scripts/build-tex.ps1` into the profile file and save.**

**4. Reload the profile:**

```powershell
. $PROFILE
```

**5. Verify:**

```powershell
Get-Command build-tex
```

---

### Linux / macOS (Bash)

**1. Clone the repository:**

```bash
git clone https://github.com/your-username/latex-git-stamp.git
cd latex-git-stamp
```

**2. Make the script executable and move it to your PATH:**

```bash
chmod +x scripts/build-tex.sh
sudo cp scripts/build-tex.sh /usr/local/bin/build-tex
```

**Or**, for a user-only installation (no `sudo`):

```bash
mkdir -p ~/.local/bin
cp scripts/build-tex.sh ~/.local/bin/build-tex
chmod +x ~/.local/bin/build-tex

# Make sure ~/.local/bin is in your PATH (add to ~/.bashrc or ~/.zshrc):
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

**3. Verify:**

```bash
which build-tex
build-tex --help
```

---

## LaTeX preamble setup

Copy `latex/gitstamp-preamble.tex` to your project directory and add it to your document preamble:

```latex
\input{gitstamp-preamble.tex}
```

Then add the following immediately after `\begin{document}`:

```latex
\watermarkwarning
```

This activates the visual warning whenever uncommitted changes are present.

> `latex/gitstamp-preamble.tex` contains all required LaTeX code. See the [Customisation](#customisation) section to adjust colours, text, and position.

---

## Usage

### Basic compilation

```powershell
# Windows — compiles main.tex (default)
build-tex

# Windows — compile a specific file
build-tex report

# Linux/macOS
build-tex report.tex
```

The `.tex` extension is optional.

### What happens on each build

```
build-tex report
    │
    ├─ 1. Detect Git repository
    │       ├─ Yes → inject metadata into .git/gitHeadInfo.gin
    │       │         (hash, branch, tag, date, author)
    │       └─ No  → warn in terminal; compile without metadata
    │
    ├─ 2. latexmk compiles the .tex with -shell-escape
    │       │
    │       └─ \write18 runs: git status --porcelain > gitstatus.tmp
    │               ├─ Empty file  → clean tree → no warning
    │               └─ Has content → \gitdirtytrue → red banner
    │
    ├─ 3. gitinfo2 reads .git/gitHeadInfo.gin
    │       └─ Populates footer: Branch @ hash • Tag • Date
    │
    └─ 4. latexmk -c → removes auxiliary files (.aux, .log, .tmp...)
```

### Expected terminal output

```
⚙️  Git metadata synchronised (Atomic).
⚙️  Compiling report.tex...
...
🧹 Cleaning auxiliary files...
✅ Build complete.
```

---

## Repository structure

```
latex-git-stamp/
│
├── README.md                        ← Portuguese documentation (PT-BR)
├── README.en.md                     ← This file (English)
├── LICENSE                          ← MIT
├── CHANGELOG.md
│
├── scripts/
│   ├── build-tex.ps1                ← Build script (Windows / PowerShell)
│   └── build-tex.sh                 ← Build script (Linux / macOS)
│
├── latex/
│   └── gitstamp-preamble.tex        ← LaTeX block to copy into your project
│
└── example/
    ├── main.tex                     ← Minimal working example
    ├── content.tex                  ← Separate content file
    └── figures/
        └── watermark-preview.png    ← Screenshot of the warning in action
```

---

## Running the example

The `example/` directory contains a minimal, fully working LaTeX document. To test it:

```powershell
# Windows
cd example
build-tex main
```

```bash
# Linux/macOS
cd example
build-tex main.tex
```

The generated PDF will show the Git metadata footer. If you have uncommitted changes in the repository, the red warning banner will appear on every page.

> **Important:** always run `build-tex` from inside the directory that contains the `.tex` file, or pass the full path to the file. The script changes the working directory to the file's location before calling `latexmk`, ensuring that relative `\input{}` paths resolve correctly.

---

## Customisation

### Banner colour

In `gitstamp-preamble.tex`, find and change the `CustomColor` colour:

```latex
% Default: institutional red
\definecolor{CustomColor}{HTML}{C1121F}

% Alternatives:
% \definecolor{CustomColor}{HTML}{E65100}  % burnt orange
% \definecolor{CustomColor}{HTML}{1565C0}  % dark blue
% \definecolor{CustomColor}{HTML}{2E7D32}  % dark green
```

### Banner text

Find the `\node[...]` block inside `\watermarkwarning` and edit the text lines:

```latex
\textbf{\textcolor{CustomColor}{[ WARNING: DIRTY WORKING TREE ]}} \\
This document contains changes not yet committed to Git. \\
Its content may differ from the last saved commit.
```

### Vertical position

Adjust the `yshift` parameter:

```latex
yshift=1.5cm   % default — above the bottom margin
yshift=3cm     % higher — useful with thick footers
yshift=0.5cm   % close to the page edge
```

### Footer fields

Find `\renewcommand{\gitMark}` and adjust the displayed fields:

```latex
\renewcommand{\gitMark}{%
    Branch: \textbf{\gitBranch} @ \gitAbbrevHash{} %
    % Remove or reorder fields as needed
    \textbullet{} Date: \gitAuthorDate %
}
```

For more options, see [`docs/personalizacao.md`](docs/personalizacao.md).

---

## Files to exclude from Git

Add to your project's `.gitignore`:

```gitignore
# Generated by latex-git-stamp during compilation
gitstatus.tmp

# LaTeX auxiliary files
*.aux
*.log
*.out
*.toc
*.fls
*.fdb_latexmk
*.synctex.gz
```

> `.git/gitHeadInfo.gin` is written inside the `.git/` directory and never needs to be explicitly ignored — Git never tracks its own `.git/` directory.

---

## FAQ

**Does the system work outside a Git repository?**
Yes. The script detects the absence of a repository and compiles normally, printing a warning in the terminal. The `gitinfo2` footer will be blank or show the package's default values.

**Do I need to install Git hooks?**
No. This is the key advantage of the system: metadata is injected directly at compile time, with no dependency on hooks. It works correctly on fresh clones and in CI/CD environments.

**Why is `-shell-escape` required?**
The LaTeX preamble uses `\write18` to run `git status` at compile time, enabling the dirty-tree detection. This feature requires the `-shell-escape` flag. The build script passes it automatically.

**Can I use this with Overleaf?**
Partially. Overleaf has no native local Git integration and does not support `-shell-escape` by default. The `gitinfo2` footer will not work, but the rest of the document compiles normally. For Overleaf, remove the Git configuration block from the preamble.

**Will the warning appear in the final PDF I submit?**
Only if uncommitted changes are present. To generate a clean submission PDF, commit all changes and compile again — the warning disappears automatically.

---

## Troubleshooting

See [`docs/solucao-problemas.md`](docs/solucao-problemas.md) for common errors, including:

- `Package gitinfo2 Error: gitHeadInfo.gin not found`
- Warning always shown even with no uncommitted changes
- Blank footer after installation
- Compilation errors with `-shell-escape` disabled

---

## Contributing

Contributions are welcome. To report issues or suggest improvements, open an issue. To contribute code:

1. Fork the repository
2. Create a descriptive branch: `git checkout -b feature/lualatex-support`
3. Commit your changes: `git commit -m "feat: add LuaLaTeX support"`
4. Open a Pull Request with a clear description of what changed and why

Please test your changes against the `example/` document before submitting.

---

## License

Distributed under the MIT License. See [`LICENSE`](LICENSE) for the full terms.

---

## Credits

This system uses the following open-source LaTeX packages:

- [**gitinfo2**](https://ctan.org/pkg/gitinfo2) — Brent Longborough — LPPL 1.3
- [**TikZ/PGF**](https://ctan.org/pkg/pgf) — Till Tantau — LPPL / GPL
- [**xstring**](https://ctan.org/pkg/xstring) — Christian Tellechea — LPPL
- [**datetime**](https://ctan.org/pkg/datetime) — Nicola Talbot — LPPL

---

*Built for researchers who take document version control seriously.*