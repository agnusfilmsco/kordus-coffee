# Kórdus · regras do projeto (antes Agnus Coffee)

## Branding (obrigatório em todo o app e no painel)
Fonte: Kordus Brandbook.pdf (dez/2026). O Kórdus tem identidade própria: não usar a ovelha nem o logotipo da Agnus.

- **Nome:** Kórdus, com acento. Só aparece como desenho em `app/brand/kordus-palavra-*.svg`; em texto corrido, "Kórdus".
- **Ícone:** o Ó que é um grão, `app/brand/kordus-o-*.svg` (laranja, preto, papel). Não redesenhar, girar, esticar nem trocar a cor.
- **Cores:** laranja `#F43A0F`, marrom `#633523`, preto `#0A0A0A`, papel `#F6F4F0`, mais branco e cinzas neutros. Sem outros tons.
- **Tipografia:** Instrument Serif em títulos e frases (sem negrito, sem caixa alta) e Instrument Sans na informação. Arquivos em `app/fonts/`.
- **Fundo:** preferir papel ou branco, com o nome em laranja. Evitar telas pretas. Na entrada do app, só o nome, sem o ícone do grão.
- **Timer do preparo:** uma cor por momento, sem preto: branco no começo e no fim, laranja quando é água, cinza na espera, marrom quando é o café (extrair, mexer, drenar, prensar).
- **Tom:** curto, calmo, humor seco. Frase da marca: "Café para quem cria o que fica." Assinatura: "Uma marca Agnus".
- O painel ainda usa Helvetica nos títulos; só o logo e o nome mudaram.
- A Agnus continua responsável pelo app (termos, privacidade, ofertas). O código `agnus-coffee` do café da casa continua no banco, e a chave `agnus-coffee-v1` guarda os dados no aparelho: não trocar.
- Endereço: `agnusfilmsco.github.io/kordus-coffee/`. O antigo (`/agnus-coffee/`) só encaminha para o novo.

## Dados
- Supabase projeto `skdsxymoeikfjuwxikkx` (São Paulo). Mudanças de banco só como novos arquivos em `supabase/migrations/` (004, 005…), nunca apagando colunas.
- Formato do estado do usuário mudou? Aumentar `STATE_V` e escrever o passo em `MIGRATIONS` no `app/index.html`.
- Toda publicação: subir a versão do cache em `app/sw.js` e o `BUILD` em `app/index.html` para o mesmo número. O app instalado compara os dois para se atualizar sozinho; se ficarem diferentes, ele recarrega à toa.
