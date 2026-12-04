# PDV + Claude via MCP

> Converse com o seu restaurante em linguagem natural: o Claude consulta mesas, pedidos e faturamento e age no cardápio por meio de um servidor **MCP** (Model Context Protocol) ligado ao banco do PDV.

![Demonstração do Claude usando o servidor MCP do PDV](docs/img/demo.gif)

<sub>Animação ilustrativa: os números vêm das mesmas consultas que as ferramentas executam sobre os dados fictícios deste repositório. Para uma gravação real, siga o [roteiro de demonstração](DEMO.md).</sub>

## O problema

Em um restaurante, a pergunta "como estamos hoje?" costuma exigir abrir relatórios, filtrar datas e somar formas de pagamento. Quem está no salão não tem tempo para isso.

## A solução

Um servidor MCP pequeno (Node.js) expõe 6 ferramentas do PDV para o Claude. O gerente pergunta em português e recebe a resposta pronta, com os números do banco. Mudanças simples, como tirar um produto do cardápio, também saem da conversa.

| Ferramenta | Tipo | O que faz |
|---|---|---|
| `pdv_list_tables` | leitura | Lista as mesas e o status (livre, ocupada, reservada), com filtro por área |
| `pdv_table_orders` | leitura | Mostra o pedido em aberto de uma mesa, item a item |
| `pdv_list_menu` | leitura | Lista o cardápio, por categoria ou só o disponível |
| `pdv_daily_summary` | leitura | Resumo do dia: pedidos, faturamento e formas de pagamento |
| `pdv_open_orders_summary` | leitura | Pedidos abertos com o valor acumulado por mesa |
| `pdv_toggle_product` | **escrita** | Ativa ou desativa um produto pelo nome |

## Como a IA é usada

- **IA como interface:** o Claude interpreta a pergunta, escolhe a ferramenta certa, monta os parâmetros e explica o resultado.
- **IA com limites:** cada ferramenta valida a entrada com `zod`, as consultas são marcadas como somente leitura (`readOnlyHint`) e há uma única ferramenta de escrita, simples e reversível.
- **IA no desenvolvimento:** o projeto foi construído com apoio do Claude Code.

## Arquitetura

![Arquitetura: Claude, servidor MCP, Supabase e app Flutter](docs/img/arquitetura.png)

## Dados da demonstração (100% fictícios)

O `supabase/seed_demo.sql` cria o "Restaurante Demo": 4 usuários, 14 mesas em 3 áreas, 16 produtos e cerca de **30 dias de pedidos** (~390 pedidos pagos, com mais movimento de sexta a domingo e picos no almoço e no jantar).

![Painel dos últimos 30 dias do Restaurante Demo](docs/img/painel-30-dias.png)

Nenhum nome, CNPJ, e-mail ou telefone é real. O PIN de todos os usuários é `1234`.

## O app do PDV (Flutter)

O servidor MCP conversa com o mesmo banco de um app de ponto de venda que desenvolvi em Flutter (web, Windows e Android), com login por PIN, mapa de mesas, pedidos, cozinha (KDS), pagamento e painel do gerente. O código do app não está neste repositório; as telas abaixo foram gravadas no modo demonstração, com dados fictícios e a marca ocultada.

![Fluxo do app: login, painel, mesas, pedido, cozinha e pagamento](docs/img/app-fluxo.gif)

| | |
|---|---|
| ![Mapa de mesas](docs/img/app/06-mesas.png) | ![Cozinha (KDS)](docs/img/app/08-cozinha.png) |
| ![Painel do gerente](docs/img/app/03-indicadores.png) | ![Pagamento](docs/img/app/10-pagamento-pix.png) |

## Como rodar

**Pré-requisitos:** Node.js 20+, um projeto Supabase (nuvem ou local) e o Claude Desktop ou Claude Code.

1. **Banco:** no SQL Editor do Supabase, rode `supabase/schema_demo.sql` e depois `supabase/seed_demo.sql`. Rode o seed uma única vez em um banco sem estabelecimentos.
2. **Servidor MCP:**
   ```bash
   cd mcp-server
   npm install
   cp .env.example .env    # preencha SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY e ESTABLISHMENT_ID
   ```
   O `ESTABLISHMENT_ID` do demo é `a0000000-0000-0000-0000-000000000001`.
3. **Conectar ao Claude:** copie o trecho de `claude_desktop_config.example.json` para a configuração do Claude Desktop (ajuste o caminho e as chaves) e reinicie o app.
4. **Perguntar:** veja as perguntas sugeridas no [roteiro](DEMO.md).

## Segurança

- A chave `service_role` ignora as regras de acesso do banco. **Use só na sua máquina, em variável de ambiente, e nunca a envie ao Git.** O `.gitignore` deste repositório já bloqueia `.env`.
- Em produção, prefira um usuário de banco com permissões mínimas (somente leitura nas consultas) e um token por estabelecimento.
- Esta é uma demonstração: a ferramenta de importação em massa do projeto original foi removida porque depende de uma função específica do banco real.

## Estrutura

```
mcp-server/   servidor MCP (index.js) e .env.example
supabase/     schema_demo.sql e seed_demo.sql
docs/img/     painel, gráficos, arquitetura e demo.gif
DEMO.md       roteiro para gravar a demonstração
```

## Próximos passos

- Ferramenta de abertura e fechamento de pedidos, com confirmação explícita do usuário.
- Perfil de leitura separado do perfil de escrita no banco.
- Alertas proativos (por exemplo, mesa aberta há mais de 2 horas).

---

Feito por [Gabriel Henrique Testa](https://www.linkedin.com/in/gabriel-henrique-testa) · Licença [MIT](LICENSE).
