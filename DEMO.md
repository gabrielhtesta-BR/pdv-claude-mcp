# Roteiro de demonstração (2 a 3 minutos)

Use este roteiro para **gravar a demonstração de verdade** (Claude Desktop ou Claude Code com o servidor MCP conectado). Grave a tela com a barra de gravação do Windows (`Win + Alt + R`) ou outra ferramenta, e converta para GIF se quiser colocar no README.

## Antes de gravar

- [ ] Banco com `schema_demo.sql` e `seed_demo.sql` carregados (pedidos dos últimos 30 dias).
- [ ] Servidor MCP conectado (a lista de ferramentas aparece no Claude).
- [ ] Nada de chaves, e-mails ou dados reais visíveis na tela.
- [ ] Janela do Claude em tela cheia, fonte legível, notificações desligadas.

## Perguntas, em ordem

| # | Pergunte | Ferramenta esperada | O que mostrar |
|---|---|---|---|
| 1 | "Quais mesas estão ocupadas agora?" | `pdv_list_tables` | As mesas 3 e 9 ocupadas |
| 2 | "Quanto a mesa 3 já consumiu? Liste os itens." | `pdv_table_orders` | 2 Filés, 3 Chopps e 1 Batata Frita, subtotal R$ 182,00 |
| 3 | "Quais mesas estão abertas e quanto cada uma consumiu?" | `pdv_open_orders_summary` | Mesas 3 e 9 com os subtotais |
| 4 | "Como foi o faturamento do sábado, 21/11?" | `pdv_daily_summary` | 22 pedidos, R$ 6.163,30, divisão por forma de pagamento |
| 5 | "Mostre o cardápio de bebidas." | `pdv_list_menu` | Chopp, IPA, refrigerante, suco, água e vinho |
| 6 | "O chopp acabou. Tira do cardápio." | `pdv_toggle_product` | Mensagem de confirmação |

Os valores acima valem para os dados gerados pelo seed. Como as datas acompanham o dia em que o seed rodou, a pergunta 4 deve usar um sábado dentro do período dos seus dados.

## Falas sugeridas (30 segundos de abertura)

> "Este é um PDV de restaurante que eu construí. Em vez de abrir relatórios, o gerente conversa com o Claude. Um servidor MCP dá ao Claude seis ferramentas do sistema, e cada uma valida a entrada. Vou mostrar três perguntas do dia a dia."

## Depois de gravar

A pergunta 6 **altera o banco**: o Chopp passa a ficar indisponível. Para desfazer, peça "volte o chopp para o cardápio" ou rode:

```sql
update products set is_available = true where name = 'Chopp 300ml';
```

## Dicas de edição

- Corte a espera da resposta; deixe só a pergunta, o nome da ferramenta chamada e a resposta final.
- Mantenha cada cena com 15 a 20 segundos.
- Se o GIF passar de 5 MB, reduza a largura para 900 px e a taxa para 10 quadros por segundo.
