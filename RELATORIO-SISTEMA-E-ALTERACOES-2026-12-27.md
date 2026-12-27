# Sistemas de Gestão de Contratos, Licitações e Certidões — Relatório de Estado e Alterações

**Data:** 27/12/2026  
**Repositório:** `GESTAO DE CONTRATOS  LICITACOES - E CERTIDOES`  
**Base anterior:** `DOCUMENTACAO-SISTEMA.md` (v1.2.0 — 15/10/2026)

---

## 1. Como o sistema está

### Arquitetura

| Camada | Arquivo / Tecnologia | Função |
|---|---|---|
| Front-end | `index.html` (SPA, ~7.8 mil linhas) | Interface completa, cache local em IndexedDB (`ControleContratos`, versão 9), exportações Excel (CSV) e PDF |
| API | `api/index.js` (handler Node/Vercel) | Todas as rotas REST `/api/*`, autenticação JWT + CSRF, integração Supabase |
| E-mail diário | `api/email-diario.js` | Resumo diário de certidões, licitações e certificados digitais (cron 08:30 BRT) |
| Banco | Supabase (PostgreSQL) | Dados das empresas, contratos, licitações, certidões, certificados, usuários, permissões e catálogos |
| Servidor local | `server.js` | Serve arquivos estáticos + delega `/api/*`; porta definida no `.env` (atual: 5000) |
| Deploy | Vercel | `controle-de-contratos-omega.vercel.app` |

### Fluxo de dados (modo manual)

- `SYNC_ENABLED = false` no `index.html`: sem push automático, polling ou Realtime.
- Ao entrar em cada aba, o front chama `GET /api/sync` e atualiza o IndexedDB local.
- Inclusões/edições/exclusões vão direto para a API (`POST`/`PUT`/`DELETE`) e atualizam o cache local.
- Botão **Atualizar** força novo `loadFromServer()`.
- **Importante:** `server.js` importa `api/index.js` uma única vez no boot. Alterações na API exigem reiniciar o servidor local; alterações no `index.html` exigem apenas Ctrl+F5.

### Módulos principais

- **Dashboard** (indicadores e filtro por grupo de empresas)
- **Empresas** (matriz/filiais, CNPJ, grupos)
- **Contratos** e **Pagamentos**
- **Contrato Licitações** (tabela com 11 colunas, filtros por empresa/status/número, ordenação, paginação, anexos, exportação)
- **Certidões**
- **Certificados Digitais**
- **Configuração** — usuários/permissões, tipos de certidão, tipos de licitação, serviços de alimentação, setores, destinatários de e-mail, etc.

### Tabela de licitações — colunas atuais

1. N° DE IDENTIFICAÇÃO
2. Contratante
3. CNPJ
4. Empresa
5. SERVIÇO DE ALIMENTAÇÃO
6. Valor do Contrato
7. Índice Reajuste
8. Vigência
9. Status
10. Anexo
11. Ações

---

## 2. O que foi alterado

### 2.1 Catálogos gerenciáveis de licitações

- **Banco (`supabase/schema.sql` e `supabase/migration_classificacoes_licitacao.sql`)**
  - Criadas as tabelas `tipos_licitacao` e `objeto_servicos` com `id`, `nome`, `active`, `criado_em`.
  - Seeds iniciais:
    - Tipos de licitação: `CONTRATO`, `EDITAL`, `PROCESSO`
    - Serviços de alimentação: `Hospitalar`, `merenda escolar`, `industria`
  - Adicionada a coluna `tipo TEXT DEFAULT ''` na tabela `licitacoes`.
  - Migração já executada manualmente no SQL Editor do Supabase.
- **API (`api/index.js`)**
  - CRUD completo em `/api/tipos-licitacao` e `/api/objeto-servicos`.
  - `GET /api/sync` passou a retornar os catálogos `tipos_licitacao` e `objeto_servicos`.
  - Campo `tipo` incluído no `SELECT`, `POST` e `PUT` de licitações.
  - Fallback tolerante: se a coluna `tipo` (ou `uf`/`cidade`) ainda não existir no banco, a API salva sem o campo e registra aviso, evitando travar o usuário.
- **Front-end (`index.html`)**
  - IndexedDB v9 com stores `tipos_licitacao` e `objeto_servicos`.
  - Caches `cachedTiposLicitacao` / `cachedObjetoServicos`, seeds locais e carregamento no `loadFromServer()`.
  - Novas telas em **Configuração**: "Tipos Licitação" e "Serviços Alimentação" com adicionar, editar, inativar e excluir (respeitando permissões).
  - Selects do modal de licitação populados apenas com itens ativos dos catálogos.

### 2.2 Ajustes no Contrato Licitações

- **Cabeçalho e nomenclatura**
  - "Nº Licitação" renomeado para **"N° DE IDENTIFICAÇÃO"** em filtro, cabeçalho, detalhe, dashboard e exportações Excel/PDF.
  - Coluna/rótulo `Nome` alterado para **`Contratante`**.
  - Coluna/rótulo `Objeto` alterado para **`SERVIÇO DE ALIMENTAÇÃO`**.
  - Incluída a coluna **`Índice Reajuste`**.
  - `updateLcHeader()` corrigido (antes gerava 10 `<th>` para 11 `<td>`), com ordenação também para `indice` em `sortLicitacoes()`.
  - Cabeçalhos de e-mail diário de licitações ajustados para "Contratante".
- **Modal Nova/Editar Licitação**
  - Campo **Empresa Vencedora** (`#ml-empresa`) permanece sempre `disabled` e é preenchido automaticamente pela consulta de CNPJ.
  - Mensagem de retorno exibe nome + UF da empresa.
  - CNPJ não cadastrado exibe: "CNPJ não cadastrado. Cadastre a empresa/filial em Empresas ›".
  - Lista de opções exibe a UF entre parênteses.
- **Layout da tabela**
  - Wrapper da tabela com `overflow-x: auto` (rolagem horizontal).
  - Tabela de licitações com `min-width: 1500px`.
  - Cabeçalhos e células com `white-space: nowrap`, exceto **Contratante** e **Serviço de Alimentação**, que quebram linha controladamente (`min-width: 220px; max-width: 340px`).
  - Resultado: colunas mais espaçadas e leitura sem aperto em telas menores, com barra de rolagem horizontal.

### 2.3 Outros ajustes

- `api/email-diario.js`: coluna "Objeto" do e-mail de licitações renomeada para "Contratante" nas duas tabelas do template.
- Criado o script auxiliar `_verify.cjs` (verificação, não versionado).

---

## 3. Arquivos modificados/criados nesta rodada

| Arquivo | Situação | Observação |
|---|---|---|
| `index.html` | Modificado | Catálogos, modal, cabeçalho, layout com rolagem horizontal |
| `api/index.js` | Modificado | Rotas de catálogos, `tipo` em licitações, sync e fallbacks |
| `api/email-diario.js` | Modificado | Rótulo "Contratante" |
| `supabase/schema.sql` | Modificado | Novas tabelas e coluna `tipo` |
| `supabase/migration_classificacoes_licitacao.sql` | Novo | Migração já executada no Supabase |
| `RELATORIO-SISTEMA-E-ALTERACOES-2026-12-27.md` | Novo | Este relatório |
| `DOCUMENTACAO-SISTEMA.md` | Existente (não alterado) | Documentação técnica anterior (v1.2.0) |

---

## 4. Como operar / validar

1. **Servidor local:** executar `node server.js` (porta do `.env`, atualmente 5000) ou `iniciar-servidor.bat`.
2. **Após mudança na API:** reiniciar o servidor.
3. **Após mudança no front:** Ctrl+F5 no navegador.
4. **Conferência rápida:**
   - Abrir **Contrato Licitações** e verificar rolagem horizontal e as 11 colunas.
   - Em **Configuração › Tipos Licitação** e **Serviços Alimentação**, criar/editar/inativar itens.
   - Abrir **+ Nova Licitação**, digitar um CNPJ cadastrado e confirmar o preenchimento de Empresa Vencedora e UF.
   - Testar filtros, ordenação por Índice Reajuste e exportações Excel/PDF.

---

## 5. Pendências / observações

- `DOCUMENTACAO-SISTEMA.md` está desatualizado em relação a estas mudanças; pode ser consolidado futuramente.
- `SYNC_ENABLED` continua `false` (operação manual).
- Nenhum commit foi feito; alterações permanecem no working tree aguardando revisão.
