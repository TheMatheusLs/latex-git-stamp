# latex-git-stamp 🔖

> Compile documentos LaTeX com metadados Git injetados automaticamente — hash, branch, tag e aviso visual de *working tree suja* — sem hooks frágeis.

[![Licença: MIT](https://img.shields.io/badge/Licença-MIT-blue.svg)](LICENSE)
[![Plataforma: Windows](https://img.shields.io/badge/Windows-PowerShell_5.1%2B-blue?logo=powershell)](scripts/build-tex.ps1)
[![Plataforma: Linux/macOS](https://img.shields.io/badge/Linux%2FmacOS-Bash-green?logo=gnubash)](scripts/build-tex.sh)
[![Requer: latexmk](https://img.shields.io/badge/Requer-latexmk-orange)](https://ctan.org/pkg/latexmk)

---

## O que é

**latex-git-stamp** é um sistema de compilação para documentos LaTeX que injeta automaticamente informações de versionamento Git no PDF gerado. Ideal para dissertações, teses, relatórios técnicos e artigos científicos onde o controle de versão do documento é essencial.

O sistema oferece duas camadas de informação visual:

- **Rodapé automático** em todas as páginas com branch, hash abreviado, tag (se existir) e data do último commit
- **Aviso de destaque** (*banner* vermelho) quando o documento é compilado com modificações não consolidadas no Git (*dirty working tree*)

Nenhum hook Git é necessário. A injeção dos metadados ocorre diretamente no momento da compilação, tornando o sistema robusto em clones frescos, ambientes de CI e máquinas de colaboradores.

---

## Demonstração

### Rodapé em repositório limpo

```
Branch: main @ a3f2c1b • Tag: v2.1 • Data: 2026-05-05
```

### Aviso em working tree suja

```
┌─────────────────────────────────────────────────────────────────┐
│  [ ATENÇÃO: WORKING TREE SUJA ]                                 │
│  Este documento contém modificações não consolidadas no Git.    │
│  Os textos e resultados aqui presentes divergem do último       │
│  commit salvo.                                                  │
└─────────────────────────────────────────────────────────────────┘
```

> 💡 O aviso aparece como um *banner* visual na parte inferior da primeira página, gerado com TikZ — impossível de ignorar.

---

## Pré-requisitos

| Componente | Versão mínima | Instalação |
|---|---|---|
| TeX Live ou MiKTeX | 2020+ | [tug.org/texlive](https://tug.org/texlive/) |
| latexmk | qualquer | incluso no TeX Live |
| Git | 2.0+ | [git-scm.com](https://git-scm.com/) |
| PowerShell *(Windows)* | 5.1+ | incluso no Windows 10/11 |
| Bash *(Linux/macOS)* | 3.2+ | incluso no sistema |

**Pacotes LaTeX necessários** (todos incluídos no TeX Live Full):

```
tikz  •  xstring  •  gitinfo2  •  xcolor  •  datetime
```

---

## Instalação

### Windows (PowerShell)

**1. Clone o repositório:**

```powershell
git clone https://github.com/TheMatheusLs/latex-git-stamp.git
cd latex-git-stamp
```

**2. Adicione a função ao seu perfil do PowerShell:**

```powershell
# Descobre onde fica o seu $PROFILE
echo $PROFILE

# Abre o perfil no editor (cria se não existir)
notepad $PROFILE
```

**3. Cole o conteúdo de `scripts/build-tex.ps1` no arquivo de perfil e salve.**

**4. Recarregue o perfil:**

```powershell
. $PROFILE
```

**5. Verifique:**

```powershell
Get-Command build-tex
```

---

### Linux / macOS (Bash)

**1. Clone o repositório:**

```bash
git clone https://github.com/TheMatheusLs/latex-git-stamp.git
cd latex-git-stamp
```

**2. Torne o script executável e mova para o PATH:**

```bash
chmod +x scripts/build-tex.sh
sudo cp scripts/build-tex.sh /usr/local/bin/build-tex
```

**Ou**, para instalação apenas para o usuário atual (sem `sudo`):

```bash
mkdir -p ~/.local/bin
cp scripts/build-tex.sh ~/.local/bin/build-tex
chmod +x ~/.local/bin/build-tex

# Garanta que ~/.local/bin está no PATH (adicione ao ~/.bashrc ou ~/.zshrc):
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

**3. Verifique:**

```bash
which build-tex
build-tex --help
```

---

## Configuração do preâmbulo LaTeX

Copie o arquivo `latex/gitstamp-preamble.tex` para o diretório do seu projeto e adicione ao preâmbulo do seu `.tex`:

```latex
\input{gitstamp-preamble.tex}
```

No corpo do documento, logo após `\begin{document}`, adicione:

```latex
\watermarkwarning
```

Isso ativará o aviso visual sempre que houver modificações não consolidadas.

> O arquivo `latex/gitstamp-preamble.tex` contém todo o código LaTeX necessário. Consulte a seção [Personalização](#personalização) para ajustar cores, textos e posição.

---

## Uso

### Compilação básica

```powershell
# Windows — compila main.tex (padrão)
build-tex

# Windows — compila um arquivo específico
build-tex relatorio

# Linux/macOS
build-tex relatorio.tex
```

A extensão `.tex` é opcional.

### O que acontece em cada compilação

```
build-tex relatorio
    │
    ├─ 1. Detecta repositório Git
    │       ├─ Sim → injeta metadados em .git/gitHeadInfo.gin
    │       │         (hash, branch, tag, data, autor)
    │       └─ Não → avisa no terminal; compila sem metadados
    │
    ├─ 2. latexmk compila o .tex com -shell-escape
    │       │
    │       └─ \write18 executa: git status --porcelain > gitstatus.tmp
    │               ├─ Arquivo vazio  → repositório limpo → sem aviso
    │               └─ Arquivo com dados → \gitdirtytrue → banner vermelho
    │
    ├─ 3. gitinfo2 lê .git/gitHeadInfo.gin
    │       └─ Popula rodapé: Branch @ hash • Tag • Data
    │
    └─ 4. latexmk -c → remove artefatos auxiliares (.aux, .log, .tmp...)
```

### Saída esperada no terminal

```
⚙️ Metadados Git sincronizados.
⚙️ Compilando relatorio.tex...
...
🧹 Limpando artefatos...
✅ Build concluído.
```

---

## Estrutura do repositório

```
latex-git-stamp/
│
├── README.md                        ← Este arquivo (PT-BR)
├── README.en.md                     ← English version
├── LICENSE                          ← MIT
├── CHANGELOG.md
│
├── scripts/
│   ├── build-tex.ps1                ← Script de compilação (Windows/PowerShell)
│   └── build-tex.sh                 ← Script de compilação (Linux/macOS)
│
├── latex/
│   └── gitstamp-preamble.tex        ← Bloco LaTeX para copiar ao seu projeto
│
└── example/
    ├── main.tex                     ← Documento de exemplo funcional
    ├── content.tex                  ← Conteúdo de exemplo separado
    └── figures/
        └── watermark-preview.png    ← Screenshot do aviso em ação
```

---

## Exemplo completo

O diretório `example/` contém um documento LaTeX mínimo e funcional. Para testá-lo:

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

O PDF gerado demonstrará o rodapé com metadados Git e, se você tiver modificações não consolidadas no repositório, o aviso vermelho será exibido.

---

## Personalização

### Cor do aviso

No arquivo `gitstamp-preamble.tex`, localize e altere a cor `BadgerColor`:

```latex
% Cor padrão: vermelho institucional
\definecolor{BadgerColor}{HTML}{C1121F}

% Exemplos alternativos:
% \definecolor{BadgerColor}{HTML}{E65100}  % laranja escuro
% \definecolor{BadgerColor}{HTML}{1565C0}  % azul escuro
```

### Texto do aviso

Localize o bloco `\node[...]` dentro de `\watermarkwarning` e edite as linhas de texto:

```latex
\textbf{\textcolor{BadgerColor}{[ ATENÇÃO: WORKING TREE SUJA ]}} \\
Este documento contém modificações não consolidadas no Git. \\
Os textos e resultados aqui presentes divergem do último \textit{commit} salvo.
```

### Posição vertical do aviso

Ajuste o parâmetro `yshift`:

```latex
yshift=1.5cm   % padrão — acima da margem inferior
yshift=3cm     % mais alto
yshift=0.5cm   % próximo à borda
```

### Formato do rodapé

Localize `\renewcommand{\gitMark}` e ajuste os campos exibidos:

```latex
\renewcommand{\gitMark}{%
    Branch: \textbf{\gitBranch} @ \gitAbbrevHash{} %
    % Remova ou reordene os campos conforme necessário
    \textbullet{} Data: \gitAuthorDate %
}
```

Para mais opções, consulte [`docs/personalizacao.md`](docs/personalizacao.md).

---

## Arquivos a ignorar no Git

Adicione ao `.gitignore` do seu projeto:

```gitignore
# Gerados pelo latex-git-stamp durante a compilação
gitstatus.tmp

# Artefatos auxiliares do LaTeX
*.aux
*.log
*.out
*.toc
*.fls
*.fdb_latexmk
*.synctex.gz
```

> O arquivo `.git/gitHeadInfo.gin` é gerado dentro do diretório `.git/` e não precisa ser ignorado explicitamente — o Git nunca rastreia o próprio diretório `.git/`.

---

## Perguntas frequentes

**O sistema funciona fora de um repositório Git?**
Sim. O script detecta a ausência de um repositório e compila normalmente, exibindo um aviso no terminal. O rodapé do `gitinfo2` ficará em branco ou exibirá valores padrão do pacote.

**Preciso instalar hooks Git?**
Não. Esta é a principal vantagem do sistema: os metadados são injetados diretamente no momento da compilação, sem dependência de hooks. Funciona corretamente em clones frescos e em ambientes de CI/CD.

**Por que é necessário `-shell-escape`?**
O bloco LaTeX usa `\write18` para executar `git status` em tempo de compilação, o que detecta modificações não consolidadas. Esse recurso exige a flag `-shell-escape` do LaTeX. O script de compilação já a inclui automaticamente.

**Posso usar com Overleaf?**
Parcialmente. O Overleaf não possui integração nativa com Git local nem suporta `-shell-escape` por padrão. O rodapé do `gitinfo2` não funcionará, mas o restante do documento compila normalmente. Para uso com Overleaf, remova o bloco de configuração Git do preâmbulo.

**O aviso aparece no PDF final que vou submeter?**
O aviso só aparece quando há modificações não consolidadas. Para gerar o PDF de submissão, faça o commit de todas as alterações e compile novamente — o aviso desaparecerá automaticamente.

---

## Solução de problemas

Consulte [`docs/solucao-problemas.md`](docs/solucao-problemas.md) para erros comuns, incluindo:

- `Package gitinfo2 Error: gitHeadInfo.gin not found`
- Aviso sempre exibido mesmo sem modificações
- Rodapé em branco após instalação
- Erros de compilação com `-shell-escape` desativado

---

## Contribuindo

Contribuições são bem-vindas! Para reportar problemas ou sugerir melhorias, abra uma *issue*. Para contribuir com código:

1. Faça um *fork* do repositório
2. Crie uma branch descritiva: `git checkout -b melhoria/suporte-lualatex`
3. Commit suas alterações: `git commit -m "feat: adiciona suporte a LuaLaTeX"`
4. Abra um *Pull Request* com descrição clara do que foi alterado e por quê

Por favor, teste seu código no `example/` antes de submeter.

---

## Licença

Distribuído sob a licença MIT. Consulte o arquivo [`LICENSE`](LICENSE) para os termos completos.

---

## Créditos

Este sistema utiliza os seguintes pacotes LaTeX de código aberto:

- [**gitinfo2**](https://ctan.org/pkg/gitinfo2) — Brent Longborough — LPPL 1.3
- [**TikZ/PGF**](https://ctan.org/pkg/pgf) — Till Tantau — LPPL / GPL
- [**xstring**](https://ctan.org/pkg/xstring) — Christian Tellechea — LPPL
- [**datetime**](https://ctan.org/pkg/datetime) — Nicola Talbot — LPPL

---

*Feito para pesquisadores que levam o versionamento de documentos a sério.*