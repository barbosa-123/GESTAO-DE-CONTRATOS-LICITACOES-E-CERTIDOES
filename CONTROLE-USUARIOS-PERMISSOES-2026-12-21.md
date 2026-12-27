# Controle de Usuários, Perfis e Permissões

**Data:** 21/12/2026  
**Sistema:** Gestão de Contratos, Licitações e Certidões  
**Arquivos principais:** `api/index.js`, `index.html`, `supabase/schema.sql`

---

## 1. Visão Geral

O controle de acesso do sistema funciona em **três camadas**, aplicadas em conjunto no backend (`api/index.js`) e no frontend (`index.html`):

1. **Autenticação e Sessão:** Login com senha em hash (`PBKDF2`/`scrypt`), cookie `HttpOnly` (`token` JWT válido por 8 horas) e proteção `csrf_token` nas rotas de escrita.
2. **Perfis e Matriz de Permissões (`roles` / `role_permissions`):** Define o que o usuário pode visualizar, criar, editar ou excluir.
3. **Escopo de Dados (`user_empresas`, `user_grupo_empresas`, `user_setores`):** Restringe quais empresas e setores o usuário visualiza nas telas operacionais.

---

## 2. Autenticação, Senhas e Gestão de Usuários

- **Login (`POST /api/login`):** Permite acesso apenas para usuários com `active = 1`.
- **Inativação (`DELETE /api/users/:id`):** Não remove o registro do banco; marca `active = 0`, impedindo novos logins. O administrador principal (`id = 1`) não pode ser inativado.
- **Política de Senha:** Criação, edição e redefinição de senha exigem no mínimo **8 caracteres**, contendo pelo menos **1 letra maiúscula**, **1 letra minúscula** e **1 número**.
- **Auditoria:** Ações de login, logout, criação, atualização, inativação e alteração de permissões/papéis são registradas na tabela `audit_log`.

---

## 3. Perfis (`roles`)

Os três perfis padrão do sistema são definidos em `supabase/schema.sql`:

### 3.1 Administrador Global (`role_admin` / `role: 'admin'`)
- Possui permissão curinga (`*.*`) na matriz `role_permissions`.
- Passa automaticamente por todas as validações do backend (`requirePerm` e `requireGlobalPerm`) e do frontend (`pode()` e `temPermissao()`).
- Visualiza **todas** as empresas e **todos** os setores.
- **Exclusivo do Administrador Global:**
  - É o único que pode criar ou atribuir os perfis `role_admin` e `role_admin_setor` (`requirePermParaRole`).
  - É o único que pode editar, rebaixar ou inativar outro administrador (`requirePermToManageUser`).
  - Acessa todas as subseções de **Configuração**.

### 3.2 Administrador de Setor (`role_admin_setor` / `role: 'setor_admin'`)
- No backend, passa automaticamente nas rotas protegidas por `requirePerm`, mas **não** nas rotas protegidas por `requireGlobalPerm` (como criação/edição/exclusão de **Setores**).
- No frontend (`mostrarApp` e `showConfigSub`), não acessa as seções: **Certificados Digitais**, **Setores**, **E-mail**, **Histórico** e **Sistema**.
- Na gestão de **Usuários**:
  - Não visualiza administradores globais na listagem.
  - Quando possui setores vinculados, visualiza apenas a si mesmo e usuários que pertencem aos **mesmos setores** que ele.
  - Não pode criar/atribuir perfis de administrador (`role_admin` / `role_admin_setor`) nem alterar/inativar administradores globais.
- Possui escopo restrito às empresas e setores vinculados a ele.

### 3.3 Usuário Comum (`role_usuario` / `role: 'usuario'`) e Perfis Personalizados
- Todas as ações restritas são avaliadas na matriz `role_permissions` por `resource` + `action`.
- Por padrão, `role_usuario` não possui permissões administrativas cadastradas na matriz:
  - Não acessa abas administrativas restritas (como Usuários, Destinatários e Grupos de Empresas) — ao tentar acessar, é redirecionado para **Minha Conta**.
  - Não consegue excluir registros (certidões, licitações, contratos, pagamentos, empresas, setores, tipos de certidão, certificados digitais).
  - Opera normalmente nas telas operacionais (Dashboard, Certidões, Licitações e Minha Conta) dentro do escopo de suas empresas e setores.
- **Perfis Personalizados:** Podem receber permissões específicas via `role_permissions` (ex.: `usuarios.read`, `usuarios.update`), mas continuam impedidos de criar, atribuir ou alterar administradores globais.

---

## 4. Tabela Comparativa de Acessos por Perfil

| Área / Funcionalidade | Administrador (`role_admin`) | Administrador de Setor (`role_admin_setor`) | Usuário Comum (`role_usuario`) |
| :--- | :--- | :--- | :--- |
| **Escopo de Empresas** | Todas as empresas | Apenas empresas/grupo vinculados a ele (ou todas, se nenhuma vinculada) | Apenas empresas/grupo vinculados a ele (ou todas, se nenhuma vinculada) |
| **Escopo de Setores** | Todos os setores | Apenas setores vinculados a ele *(exceto se tiver setor `Financeiro`, aí vê todos)* | Apenas setores vinculados a ele *(exceto se tiver setor `Financeiro`, aí vê todos)* |
| **Dashboard** | Acesso total | Acesso filtrado por suas empresas/setores | Acesso filtrado por suas empresas/setores |
| **Certidões** | Visualiza, cria, edita e **exclui** | Visualiza, cria, edita e **exclui** (no seu escopo) | Visualiza, cria e edita (no seu escopo); **não exclui*** |
| **Contrato Licitações** | Visualiza, cria, edita, aditivos e **exclui** | Visualiza, cria, edita, aditivos e **exclui** (no seu escopo) | Visualiza, cria, edita e aditivos (no seu escopo); **não exclui*** |
| **Certificados Digitais (aba principal)** | Visualiza, cria, edita e **exclui** | Visualiza, cria, edita e **exclui** | Visualiza, cria e edita; **não exclui*** |
| **Config > Minha Conta** | Sim (altera própria senha) | Sim (altera própria senha) | Sim (altera própria senha) |
| **Config > Usuários** | Acesso total (vê todos, cria, edita, inativa e atribui qualquer perfil) | Vê apenas usuários dos **mesmos setores** (não vê admins); cria/edita/inativa usuários comuns, **não cria/edita admins** | **Sem acesso*** (oculto no menu; redireciona para Minha Conta) |
| **Config > Grupos de Empresas** | Acesso total | Acesso total (cria, edita, exclui) | **Sem acesso*** (oculto no menu) |
| **Config > Empresas** | Visualiza, cria, edita e **exclui** | Visualiza, cria, edita e **exclui** | Visualiza, cria e edita; **não exclui*** |
| **Config > Certificados Digitais** | Sim | **Bloqueado** (oculto no menu e redireciona) | **Bloqueado na sub-aba*** (se não tiver `certificados_digitais.read` na matriz) |
| **Config > Setores** | Acesso total (cria, edita, exclui) | **Bloqueado** (oculto no menu e bloqueado no backend) | Visualiza na aba, mas **não cria, edita nem exclui*** |
| **Config > Tipos Certidão** | Visualiza, cria, edita e **exclui** | Visualiza, cria, edita e **exclui** | Visualiza, cria e edita; **não exclui*** |
| **Config > Destinatários** | Acesso total | Acesso total | **Sem acesso*** (oculto no menu e bloqueado no backend) |
| **Config > E-mail** | Sim | **Bloqueado** (oculto no menu) | Visível na subnav |
| **Config > Histórico (Auditoria)** | Sim | **Bloqueado** (oculto no menu) | Visível na subnav |
| **Config > Sistema** | Sim | **Bloqueado** (oculto no menu) | Visível na subnav |

> **\*Nota:** Itens marcados com `*` seguem a matriz `role_permissions`. Caso uma role personalizada receba a permissão correspondente (ex.: `certidoes.delete`, `usuarios.read`), o recurso é liberado para esse perfil.

---

## 5. Escopo por Empresa, Grupo de Empresas e Setor

- **Empresas (`user_empresas`) e Grupos (`user_grupo_empresas`):**
  - Se um **Grupo de Empresas** for selecionado para o usuário, o grupo define suas empresas.
  - Caso contrário, utilizam-se as empresas selecionadas individualmente em `user_empresas`.
  - Se nenhuma empresa estiver vinculada ao usuário, `getLoggedUserEmpresaIds()` retorna `null` (sem restrição por empresa no frontend).
- **Setores (`user_setores`):**
  - Filtram os registros exibidos ao usuário conforme os setores vinculados.
  - **Exceção do setor `Financeiro`:** se o usuário estiver vinculado a um setor cujo nome seja `Financeiro` (comparação case-insensitive), `getLoggedUserSetorIds()` retorna `null`, liberando a visualização de **todos os setores**.

---

## 6. Principais Rotas de Usuários e Permissões (`api/index.js`)

| Rota | Métodos | Finalidade |
| :--- | :--- | :--- |
| `/api/login`, `/api/logout` | `POST` | Autenticação e encerramento de sessão |
| `/api/forgot-password`, `/api/reset-password`, `/api/change-password` | `POST` | Recuperação e alteração de senha |
| `/api/users`, `/api/users/:id` | `GET`, `POST`, `PUT`, `DELETE` | Listagem, criação, edição e inativação de usuários |
| `/api/user-role` | `POST` | Atribuição de `role_id` ao usuário (sincroniza `users.role`) |
| `/api/user-empresas`, `/api/user-grupo-empresas`, `/api/user-setores` | `GET`, `POST` | Vínculo de empresas, grupo de empresas e setores do usuário |
| `/api/roles`, `/api/roles/:id` | `GET`, `POST`, `PUT`, `DELETE` | Gestão de perfis (`roles`) |
| `/api/role-permissions`, `/api/role-permissions-copy` | `GET`, `POST` | Leitura, gravação e cópia da matriz de permissões por perfil |
| `/api/user-permissions`, `/api/user-permissions-copy` | `GET`, `POST` | Leitura, gravação e cópia de permissões por usuário |

