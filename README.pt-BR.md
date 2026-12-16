# Tacrescendo

**Idiomas:** **Português (Brasil)** · [English](README.en.md) · [Español](README.es.md) · [Italiano](README.it.md) · [Français](README.fr.md) · [Deutsch](README.de.md)

Acompanhamento do crescimento infantil de **0 a 60 meses (0 a 5 anos)** com as
curvas de referência da **OMS (WHO Child Growth Standards, 2006)** — as mesmas
adotadas pela **Sociedade Brasileira de Pediatria (SBP)** e pelo **Ministério da
Saúde** na Caderneta da Criança.

O app roda **100% no navegador do usuário** graças ao **Shinylive/WebR
(WebAssembly)**: nenhuma medição, data de nascimento ou dado pessoal é enviada
para servidor. A hospedagem é estática e gratuita no **GitHub Pages**.

> **Aviso importante:** o gráfico oferece apenas uma visão geral de
> acompanhamento. Toda interpretação diagnóstica deve ser feita pelo
> **pediatra**. Uma medição isolada raramente diz algo por si só: o que mais
> importa é a tendência ao longo do tempo.

---

## Sumário

- [O que o app faz](#o-que-o-app-faz)
- [Idiomas](#idiomas)
- [Privacidade e arquitetura](#privacidade-e-arquitetura)
- [Como usar](#como-usar)
- [Como rodar localmente](#como-rodar-localmente)
- [Testes](#testes)
- [Build Shinylive e publicação no GitHub Pages](#build-shinylive-e-publicação-no-github-pages)
- [Dados oficiais, método LMS e validação](#dados-oficiais-método-lms-e-validação)
- [Atualizando os dados](#atualizando-os-dados)
- [Estrutura do repositório](#estrutura-do-repositório)
- [Licenciamento](#licenciamento)
- [Limitações e escopo clínico](#limitações-e-escopo-clínico)
- [Referências](#referências)

---

## O que o app faz

- **Métricas suportadas:** Peso (kg), Comprimento/Altura (cm) e IMC (kg/m²), de
  0 a 60 meses, para meninos e meninas.
- **Curvas de referência:** faixas P3–P15, P15–P85 (central) e P85–P97, linha
  mediana P50 e transição explícita de comprimento deitado para altura em pé
  aos 24 meses.
- **Cálculo exato:** escore-Z e percentil estimado pelo método LMS usando os
  parâmetros públicos $L$, $M$, $S$ das planilhas oficiais da OMS, por dia de
  idade (0 a 1856 dias).
- **IMC automático:** calculado quando peso e comprimento/altura são informados
  na mesma linha/medição.
- **Fluxo guiado em etapas:**
  1. Perfil básico (sexo biológico da curva e data de nascimento opcional —
     sem ela, a idade pode ser informada em dias, meses ou anos em cada linha);
  2. Escolha da curva (métrica) e da janela etária (0–2 anos ou 0–5 anos);
  3. Tabela reativa de medições (adicionar/remover linhas; preencha só peso, só
     altura ou os dois);
  4. Gráfico com os pontos da criança, linha de tendência, rótulos legíveis e
     download em PNG de alta resolução;
  5. Conteúdo educativo: guia de medição doméstica recolhível, explicação de
     percentis/escore-Z e nota sobre o perímetro encefálico.
- **Validação acolhedora e não alarmista:** bloqueia valores negativos/zero e
  unidades trocadas (ex.: peso em gramas como `3500`, altura em metros como
  `0.65`); avisa sobre limites biológicos de escore-Z da OMS, datas incoerentes,
  medições duplicadas e redução brusca de estatura. **Nada é apagado
  silenciosamente**: valores suspeitos ficam visíveis para revisão.
- **Multi-idioma:** interface completa em português (Brasil, padrão), inglês
  (EUA), espanhol, italiano, francês e alemão, com seletor no topo da página.
- **Rascunho local opcional:** baixar/carregar CSV e salvar/restaurar no
  `localStorage` do próprio navegador, sem backend.
- **Perímetro encefálico deliberadamente fora do escopo:** a medida exige fita
  inextensível padronizada e pontos anatômicos específicos; pequenos desvios
  técnicos alteram significativamente a interpretação clínica e ela deve ser
  feita na consulta pediátrica.

O gráfico exportado em PNG inclui automaticamente o rodapé com a fonte OMS e o
aviso de que a interpretação diagnóstica é exclusiva do pediatra.

---

## Idiomas

O app pode ser usado em **seis idiomas**, selecionáveis no canto superior
direito da página:

| Idioma | Código | README |
| --- | --- | --- |
| Português (Brasil) — padrão | `pt-BR` | `README.md` / `README.pt-BR.md` |
| English (US) | `en-US` | [`README.en.md`](README.en.md) |
| Español | `es` | [`README.es.md`](README.es.md) |
| Italiano | `it` | [`README.it.md`](README.it.md) |
| Français | `fr` | [`README.fr.md`](README.fr.md) |
| Deutsch | `de` | [`README.de.md`](README.de.md) |

- Todos os textos da interface, mensagens de validação, resumos, rótulos do
  gráfico, rodapé clínico, guia de medição e notificações são traduzidos.
- Os dicionários ficam em `inst/translations/<código>.json` (um JSON por idioma,
  com as mesmas chaves), resolvidos por `R/i18n.R` (`tr()`, `normalize_lang()`,
  `supported_languages()`), com fallback automático para `pt-BR`.
- Números, datas e idades seguem o idioma: `en-US` usa ponto decimal e
  `mm/dd/aaaa`; os demais usam vírgula decimal e `dd/mm/aaaa`.
- A troca de idioma preserva os dados já preenchidos, o gráfico e o rascunho.
- Os READMEs localizados seguem a convenção de código de idioma no nome do
  arquivo (`README.<código>.md`), com seletor de idiomas no topo de cada um.

---

## Privacidade e arquitetura

- **Execução 100% client-side (WebAssembly):** o app é exportado com
  `shinylive::export()` e roda inteiramente no navegador via WebR. Não existe
  servidor de aplicação, banco de dados ou telemetria.
- **Hospedagem estática:** a pasta gerada (`docs/`) contém apenas HTML, JS,
  WebAssembly e os dados embutidos, podendo ser publicada no GitHub Pages (ou
  qualquer hospedagem estática).
- **Dados embutidos:** as curvas pré-processadas ficam em
  `inst/extdata/who_curves_0_60m.rds` (~146 KB) e são lidas pelo app sem
  qualquer acesso à internet durante o uso.
- **Front-end:** Shiny + `bslib` + `ggplot2` + `dplyr` + `jsonlite` — pacotes
  leves e disponíveis no repositório WebR. Não há dependência de `rhandsontable`,
  `DT` ou outros widgets pesados; a tabela de medições é nativa e reativa.
- **Organização em módulos Shiny:** `app.R` é apenas o orquestrador (carrega
  `R/`, monta os cartões das etapas e conecta os módulos). Cada etapa tem seu
  próprio arquivo com UI e server encapsulados:
  - `R/i18n.R` — resolução de idioma, leitura dos dicionários JSON e `tr()`;
  - `R/mod_profile.R` — perfil (sexo, data de nascimento opcional);
  - `R/mod_curve.R` — métrica, janela etária e textos de apoio;
  - `R/mod_measurements.R` — linhas dinâmicas, resumo com Z/percentil e
    validações;
  - `R/mod_draft.R` — rascunho local (CSV e `localStorage`);
  - `R/mod_plot.R` — resumo da última medição, gráfico e PNG.

  Os módulos se comunicam por reativos e listas de retorno (`values`,
  `prepared`, `collect_rows()`, `replace_rows()`, `set_profile()`,
  `set_curve()`), mantendo a lógica pura (`age_utils`, `growth_math`,
  `validate_inputs`, `plot_growth`, `draft_utils`) independente do Shiny e
  testável sem navegador.

---

## Como usar

1. **Perfil:** escolha menino ou menina (sexo biológico usado como referência da
   curva). Se souber a data de nascimento, informe-a para que a idade seja
   calculada automaticamente; caso contrário, marque “Não sei a data de
   nascimento” e informe a idade em cada medição.
2. **Curva:** escolha o que acompanhar (Peso, Comprimento/Altura ou IMC) e a
   janela etária do gráfico (0–2 ou 0–5 anos).
3. **Medições:** clique em “+ Adicionar medição” e preencha apenas o que você
   tem em cada linha. O resumo mostra idade, valor, escore-Z, percentil e
   situação; mensagens de revisão aparecem logo abaixo, sem apagar os valores.
4. **Gráfico:** a curva é atualizada a cada digitação. Use “Baixar gráfico (PNG)”
   para exportar uma imagem de 1440 × 1056 px pronta para levar à consulta.
5. **Rascunho:** “Baixar rascunho (CSV)”, “Carregar CSV”, “Salvar neste
   navegador” e “Restaurar do navegador” guardam perfil e medições apenas no seu
   dispositivo.

Dica: o painel “Para entender e medir melhor” traz orientações práticas para
pesar e medir em casa com mais precisão.

---

## Como rodar localmente

Pré-requisitos: R (testado com R 4.6), pacotes `shiny`, `bslib`, `ggplot2`,
`dplyr` e `jsonlite`. Para os testes: `testthat`, `shinytest2`, `pkgload`. Para
exportar: `shinylive`. Para regenerar dados: `readxl`, `yaml`, `digest`.

```r
# 1. (Opcional) regenerar os dados a partir das planilhas públicas da OMS
#    O arquivo inst/extdata/who_curves_0_60m.rds já está versionado no repositório.
Rscript data-raw/build_who_lms.R

# 2. Rodar o app localmente
Rscript -e 'shiny::runApp(".")'
```

O app também pode ser servido como pacote em desenvolvimento:

```r
pkgload::load_all()
shiny::runApp(".")
```

### Gerar o site estático do Shinylive

```r
Rscript scripts/export_shinylive.R
# Sirva via HTTP (o service worker/WebAssembly não funciona em file://)
Rscript -e 'httpuv::runStaticServer("docs")'
# abra http://127.0.0.1:8080
```

O script faz um *staging* mínimo (`app.R`, `R/`, `inst/extdata/`,
`inst/translations/`) antes de chamar `shinylive::export()`. Isso evita
empacotar `tests/`, `data-raw/` e
`scripts/` no bundle WebAssembly e impede que dependências de desenvolvimento
(`shinytest2`, `readxl`, `yaml`) sejam incluídas por engano.

---

## Testes

Os testes mapeiam os pontos relevantes — não são exaustivos, mas cobrem o
núcleo matemático, as regras de validação e o fluxo principal da interface.

```r
# Todos os testes (unitários + shinytest2)
testthat::test_local()

# Apenas o núcleo (rápido, sem navegador)
testthat::test_local(filter = "age_utils|growth_math|validate_inputs|data")
```

- `tests/testthat/test-age_utils.R`: conversão datas ↔ dias, meses/anos,
  transição de 24 meses (dia 731), formatação de idade.
- `tests/testthat/test-growth_math.R`: fórmula LMS (comparada aos valores
  oficiais da OMS), IMC, Z/percentil, inverso, classificação descritiva,
  resumo da última medição, dados do gráfico, rótulos e geração de PNG.
- `tests/testthat/test-validate_inputs.R`: unidades trocadas (gramas/metros),
  negativos, limites biológicos de Z, idades fora de 0–60 meses, datas futuras
  ou anteriores ao nascimento, duplicidade, queda de estatura e garantia de que
  avisos não apagam dados.
- `tests/testthat/test-data.R`: integridade do conjunto consolidado (6 curvas ×
  1857 dias), percentis em ordem, `measure_type` na transição e valores de
  referência ao nascer/aos 5 anos.
- `tests/testthat/test-draft_utils.R`: normalização de linhas, ida e volta
  CSV, padrões seguros e rejeição de arquivo inválido.
- `tests/testthat/test-i18n.R`: completude e paridade das chaves entre os seis
  idiomas, marcadores de formatação, normalização de códigos de idioma,
  traduções de idade/números/datas, validações, resumo e gráfico em cada idioma.
- `tests/testthat/test-app-i18n.R` (**shinytest2**): troca de idioma em tempo
  real (en-US, de, es, it, fr), preservação dos dados preenchidos, handlers
  dinâmicos (rascunho e PNG) após a troca e ausência de erros de JS.
- `tests/testthat/test-app.R` (**shinytest2**): avisos permanentes e nota do
  perímetro encefálico; fluxo em etapas (com os IDs dos módulos `profile-*`,
  `curve-*`, `measurements-*`, `draft-*`, `plot-*`); entrada reativa e linha
  dinâmica; resumo com Z/percentil/IMC; validações visuais; download de PNG
  (assinatura e dimensões); modo datas; download/reimportação de CSV; rascunho
  no `localStorage`; remoção de linha.
- O export Shinylive também foi validado manualmente em Chromium headless
  (WebAssembly): cálculo de Z/percentil, gráfico renderizado, validação de
  unidades e download de PNG 1440 × 1056 gerado pelo Cairo do WebR.

Os testes de interface exigem um navegador Chromium/Chrome. Defina
`CHROMOTE_CHROME=/caminho/do/chromium` se necessário; sem navegador eles são
ignorados com `skip()`.

---

## Build Shinylive e publicação no GitHub Pages

### `.github/workflows/deploy-shinylive.yml`

A cada push na branch `main` (ou execução manual):

1. instala apenas os pacotes leves necessários (`shiny`, `bslib`, `ggplot2`,
   `dplyr`, `jsonlite`, `testthat`, `shinytest2`, `pkgload`, `shinylive`);
2. roda `testthat::test_local()` (unitários + shinytest2);
3. executa `Rscript scripts/export_shinylive.R`, que chama
   `shinylive::export()` para gerar `docs/`;
4. publica `docs/` no GitHub Pages com `actions/configure-pages`,
   `actions/upload-pages-artifact` e `actions/deploy-pages`.

Para ativar: no GitHub, acesse **Settings → Pages → Build and deployment** e
escolha **Source: GitHub Actions**. O endereço fica
`https://<usuario>.github.io/<repositorio>/`.

### `.github/workflows/update-data.yml`

Executa mensalmente, sob demanda e em mudanças em `data-raw/`:

1. baixa as planilhas públicas da OMS e valida checksums SHA-256 versionados em
   `data-raw/sources.yml`;
2. regenera `inst/extdata/who_curves_0_60m.rds` de forma determinística (o
   mesmo conjunto de planilhas produz sempre o mesmo arquivo);
3. roda os testes de dados/matemática/validação;
4. faz commit e push automático dos artefatos somente se eles mudarem —
   o que dispara o deploy do site atualizado.

---

## Dados oficiais, método LMS e validação

### Fontes

- Portal dos padrões: <https://www.who.int/tools/child-growth-standards>
- Catálogo de indicadores (0–5 anos): <https://www.who.int/tools/child-growth-standards/standards>
- Peso por idade: <https://www.who.int/tools/child-growth-standards/standards/weight-for-age>
- Comprimento/Estatura por idade: <https://www.who.int/tools/child-growth-standards/standards/length-height-for-age>
- IMC por idade: <https://www.who.int/toolkits/child-growth-standards/standards/body-mass-index-for-age-bmi-for-age>
- Métodos e desenvolvimento (OMS 2006): <https://www.who.int/publications/i/item/924154693X>
- Especificação SAS / critérios de limpeza (`igrowup`): <https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/software/readme-sas.pdf?sfvrsn=5308a21e_2>

São usadas as **planilhas expandidas por dia** (0 a 1856 dias), na versão
z-score (parâmetros $L, M, S$) e na versão de percentis (usada para conferência
independente). As URLs e os checksums SHA-256 ficam versionados em
[`data-raw/sources.yml`](data-raw/sources.yml).

### Método LMS

Para cada idade (em dias), sexo e indicador, a OMS publica $L$, $M$ e $S$. O
escore-Z de uma medida $X$ é:

$$
Z = \frac{(X/M)^L - 1}{L \cdot S} \quad (L \ne 0), \qquad
Z = \frac{\ln(X/M)}{S} \quad (L = 0)
$$

e o inverso, usado para desenhar as curvas:

$$
X = M \cdot (1 + L \cdot S \cdot Z)^{1/L}, \qquad X = M \cdot e^{S Z} \ (L = 0)
$$

O percentil estimado é $\Phi(Z) \times 100$. Para percentis fixos,
$Z = \Phi^{-1}(p)$ com $p \in \{0{,}03; 0{,}15; 0{,}50; 0{,}85; 0{,}97\}$.
O app arredonda a idade para o dia inteiro mais próximo e interpola linearmente
$L$, $M$ e $S$ quando a idade é fracionária, sem cruzar a transição dos 24 meses.

### Transição aos 24 meses

- **Dias 0 a 730:** comprimento deitado (`length`).
- **Dias 731 a 1856:** altura em pé (`height`).
- A curva de comprimento/altura e a de IMC têm uma pequena descontinuidade em
  24 meses (altura em pé ~0,7 cm menor); o gráfico marca essa transição e o
  texto educativo explica que uma pequena queda nesse ponto pode ser esperada.
- Idade informada como “24 meses” é convertida para 731 dias (altura em pé).

### Limites biológicos de escore-Z

Usados como **gatilho de aviso para revisão de digitação** (nunca para apagar
dados silenciosamente), conforme referência OMS/`igrowup`:

| Indicador | Faixa aceita sem aviso |
| --- | --- |
| Peso por idade (`ZWEI`) | −6 a +5 |
| Comprimento/Altura por idade (`ZLEN`) | −6 a +6 |
| IMC por idade (`ZBMI`) | −5 a +5 |

### Validações do pipeline de dados (`data-raw/`)

- checksum SHA-256 de cada planilha contra `sources.yml`;
- esquema de colunas, 1857 linhas por curva, dias 0..1856 sem duplicatas ou `NA`;
- $M > 0$, $S > 0$ e $L$ em faixa plausível;
- recálculo de P3/P15/P50/P85/P97 pela fórmula LMS e comparação com as
  planilhas oficiais de percentis (desvio máximo observado ≈ 0,0005);
- percentis estritamente crescentes em todas as idades;
- valores de sanidade ao nascer e aos 60 meses e presença da queda esperada de
  comprimento → altura aos 731 dias.

---

## Atualizando os dados

O workflow `update-data.yml` roda o pipeline e comita automaticamente os
artefatos somente se algum deles mudar. Se a OMS publicar uma revisão das
planilhas, o checksum falhará de forma explícita — isso é intencional para
garantir revisão humana. Após inspecionar as novas planilhas:

```bash
TACRESCENDO_UPDATE_CHECKSUMS=true Rscript data-raw/build_who_lms.R
Rscript -e 'testthat::test_local(filter = "age_utils|growth_math|validate_inputs|data")'
```

Confira o diff de `data-raw/sources.yml` (novos checksums) e de
`inst/extdata/who_curves_0_60m.rds`, e abra um PR descrevendo a mudança.

---

## Estrutura do repositório

```text
tacrescendo/
├── .github/workflows/
│   ├── update-data.yml         # Valida fontes públicas e regenera dados (commit automático)
│   └── deploy-shinylive.yml    # Testa, exporta com Shinylive e publica no Pages
├── data-raw/
│   ├── sources.yml             # URLs oficiais, checksums SHA-256 e limites de Z
│   ├── fetch_and_parse_who.R   # Download, parsing e validações das planilhas
│   └── build_who_lms.R         # Gera inst/extdata/who_curves_0_60m.rds
├── inst/extdata/
│   └── who_curves_0_60m.rds    # Curvas OMS pré-processadas (LMS + P3..P97)
├── inst/translations/
│   ├── pt-BR.json              # Dicionário português (padrão)
│   ├── en-US.json              # English (US)
│   ├── es.json                 # Español
│   ├── it.json                 # Italiano
│   ├── fr.json                 # Français
│   └── de.json                 # Deutsch
├── R/
│   ├── i18n.R                  # Idiomas suportados, dicionários JSON e tr()
│   ├── age_utils.R             # Idade (datas, dias, meses, anos) e transição 24m
│   ├── growth_math.R           # Carregamento, IMC, LMS (Z/percentil), formatação
│   ├── validate_inputs.R       # Validação acolhedora e preparação da tabela
│   ├── plot_growth.R           # ggplot2 com faixas, pontos, rótulos e rodapé
│   ├── ui_content.R            # Textos educativos, componentes, JS e CSS
│   ├── draft_utils.R           # Funções puras de rascunho (CSV/JSON)
│   ├── utils.R                 # Utilitários internos
│   ├── mod_profile.R           # Módulo 1: perfil básico
│   ├── mod_curve.R             # Módulo 2: escolha da curva
│   ├── mod_measurements.R      # Módulo 3: tabela reativa, resumo e validação
│   ├── mod_draft.R             # Módulo 3b: rascunho local (CSV/localStorage)
│   └── mod_plot.R              # Módulo 4: resumo, gráfico e PNG
├── man/                        # Documentação roxygen2
├── scripts/
│   └── export_shinylive.R      # Staging mínimo + shinylive::export() -> docs/
├── tests/testthat/
│   ├── helper-app.R
│   ├── test-age_utils.R
│   ├── test-growth_math.R
│   ├── test-validate_inputs.R
│   ├── test-draft_utils.R
│   ├── test-i18n.R
│   ├── test-data.R
│   ├── test-app.R              # shinytest2 (fluxo principal)
│   └── test-app-i18n.R         # shinytest2 (troca de idioma)
├── app.R                       # Orquestrador enxuto dos módulos Shiny
├── DESCRIPTION                 # Metadados e dependências (WebR/Shinylive)
├── NAMESPACE                   # Gerado por roxygen2
├── LICENSE                     # MIT (código) + nota CC BY 4.0 (conteúdo)
├── README.md                   # Documentação principal (pt-BR)
├── README.pt-BR.md             # Versão pt-BR com código de idioma explícito
├── README.en.md                # English (US)
├── README.es.md                # Español
├── README.it.md                # Italiano
├── README.fr.md                # Français
└── README.de.md                # Deutsch
```

`docs/` é gerado pelo CI (e por `scripts/export_shinylive.R`) e não é
versionado.

---

## Licenciamento

- **Código-fonte:** [MIT](LICENSE).
- **Textos educativos, guias, avisos e artefatos derivados:** [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/),
  com atribuição à OMS, à SBP e ao Ministério da Saúde pelas curvas e
  referências públicas.
- **Curvas de referência:** derivadas dos padrões públicos *WHO Child Growth
  Standards* (2006), © Organização Mundial da Saúde, utilizados com atribuição.

---

## Limitações e escopo clínico

- **Não é dispositivo médico nem ferramenta de diagnóstico.** O app é um apoio
  para acompanhar a tendência de crescimento; a interpretação clínica é do
  pediatra.
- As curvas da OMS descrevem crianças saudáveis em condições favoráveis de
  crescimento; prematuros, condições crônicas e síndromes específicas podem
  exigir curvas ou correções próprias (ex.: idade corrigida), fora do escopo.
- **Perímetro encefálico não incluído**, pelas razões técnicas e clínicas
  explicadas no próprio app.
- O IMC só é calculado quando peso e comprimento/altura são informados na mesma
  linha; não há mistura automática de medições de datas diferentes.
- Valores extremos geram **avisos** de plausibilidade, não bloqueios silenciosos;
  a decisão de revisar é do usuário.
- As tabelas expandidas da OMS usadas cobrem 0 a 1856 dias (0 a 60 meses no
  escopo do app; o último trecho se estende até ~61 meses nas planilhas
  oficiais). O limite de aceitação de idade é 1856 dias.
- A primeira carga do site baixa o runtime WebAssembly e os pacotes (dezenas de
  MB) e pode levar dezenas de segundos; carregamentos seguintes usam o cache do
  navegador/service worker.

---

## Referências

- WORLD HEALTH ORGANIZATION. **WHO Child Growth Standards: Length/height-for-age,
  weight-for-age, weight-for-length, weight-for-height and body mass index-for-age:
  Methods and development.** Geneva: WHO, 2006.
  <https://www.who.int/publications/i/item/924154693X>
- WORLD HEALTH ORGANIZATION. **WHO Child Growth Standards: Training course on
  child growth assessment.** Geneva: WHO, 2008.
- WORLD HEALTH ORGANIZATION. **Child growth standards — indicadores e tabelas
  expandidas.** <https://www.who.int/tools/child-growth-standards/standards>
- SOCIEDADE BRASILEIRA DE PEDIATRIA. **Avaliação do crescimento da criança**
  (material científico e curvas de referência da OMS).
  <https://www.sbp.com.br/>
- BRASIL. Ministério da Saúde. **Caderneta da Criança: Passaporte para a
  saúde.** Brasília: Ministério da Saúde.
  <https://www.gov.br/saude/pt-br/composicao/saps/caderneta-da-crianca>
- SHINYLIVE / WebR. **R in the browser.** <https://posit-dev.github.io/r-shinylive/>
  e <https://docs.r-wasm.org/webr/latest/>
