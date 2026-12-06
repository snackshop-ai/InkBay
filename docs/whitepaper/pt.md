# INKBAY — Livro branco

**Versão 2.0 — dezembro de 2026**

**Documento canônico:** inglês (`en`). Os outros onze idiomas fixos são traduções completas deste texto. Quando uma tradução e este documento divergirem, este documento prevalece.

**Escopo:** o produto, a moeda, o sistema de caução e revisão, o sistema de idiomas e as regras operacionais da INKBAY.

**O que mudou desde a v1.0:** esta edição corresponde ao cliente distribuído. As principais mudanças são o portão de censo de moderadores por idioma e a fila de denúncias pendentes, o conselho cego com turnos de 24 horas, o quarto motivo de denúncia `Outro (escrito pelo autor da denúncia)`, o fluxo de denúncia de tradução, a sessão de avaliação de contratação (base de 200 INK, 2 INK por revisão, 10 dias), a janela de recurso de 72 horas e os certificados de moderador de idioma único.

---

## 0. Sumário executivo

A INKBAY é uma plataforma de leitura e criação de ficção longa, construída em torno de exatamente dois formatos de conteúdo: `NOVEL` (ficção em texto) e `COMIC` (ficção ilustrada). Não existe nenhuma camada de áudio de espécie alguma. Nada de narração, texto para fala, caminho de envio de áudio, reprodutor de áudio ou botão de ouvir. O contrato de conteúdo é apenas texto e arte sequencial.

A INKBAY é paga em Pi e mantém seus livros em INK a uma taxa fixa de **100 INK = 1 Pi**. O INK não é um token de plataforma e nunca é dado de graça. Ele é criado apenas quando há depósito de Pi (1 Pi se torna 100 INK) e destruído apenas quando há saque (100 INK se tornam 1 Pi, menos uma taxa de rede de 0.01 Pi). Não há airdrops, bônus de boas-vindas, mineração, rendimento de staking nem emissão de recompensas. Cada reembolso, prêmio, liberação de caução e partilha de moderação é pago com INK que já existe no livro-razão.

A regra de receita é pública e fixa: **90% de cada desbloqueio de capítulo pago vão para o lado criador, 9% para a operação da plataforma e 1% para o programa de convite.** A taxa bruta da plataforma é de 10%, e a comissão de convite de 1% é retirada dessa taxa em vez de ser somada a ela. Quando o capítulo pertence a uma tradução, autor e tradutor dividem os 90% do criador conforme a divisão que o autor publicou no anúncio de contratação — parte do tradutor de 10% a 80% em passos de 1 ponto, com o autor recebendo o restante. Os 10% da plataforma nunca mudam.

A confiança é garantida por dinheiro, não por promessas. Publicar uma história bloqueia **1.000 INK em caução por 90 dias**. Candidatar-se a traduzir uma obra bloqueia um depósito de **200 INK** que também alimenta o pool de avaliação da sessão. Registrar uma denúncia de leitor contra uma obra original bloqueia **20 INK**. Emitir um voto de moderador bloqueia **5 INK**. Emitir um voto de avaliador numa avaliação de contratação bloqueia **2 INK**. Entrar com recurso bloqueia **100 INK**. Uma violação confirmada faz perder a caução da história e reparte o pool resultante **20% para os denunciantes corretos e 80% para os avaliadores corretos**; todo leitor que pagou pela obra afetada recebe reembolso integral. A receita de desbloqueio fica bloqueada por **90 dias**, exatamente a janela em que uma violação pode ser encontrada e o dinheiro recuperado.

A capacidade de moderação é um portão, não uma suposição. O Centro de Denúncias de um idioma só abre quando **existem pelo menos 20 certificados de moderador de idioma único ACTIVE naquele idioma**. Até lá, denúncias válidas esperam numa **fila de pendentes** — nenhum depósito é cobrado, a obra permanece totalmente visível, e não há espera máxima; a fila é ativada no instante em que o censo é atingido. Casos abertos são decididos por um **conselho cego** cujas vagas são sorteadas por faixa de nível, cada vaga votando dentro de um **turno de 24 horas**.

As três camadas de idioma são mantidas estritamente separadas. A **camada 1** é o idioma da interface, trocável na hora no Perfil entre doze idiomas fixos. A **camada 2** é a certificação: certificados de idioma nativo, certificados de tradutor por par de idiomas ordenado, certificados de avaliador e certificados de moderador de idioma único. A **camada 3** é o idioma da obra: o idioma original declarado pelo autor e o idioma de destino de cada tradução. Mudar uma camada nunca muda as outras.

A qualidade é produzida por pessoas que provaram sua competência linguística e que têm dinheiro em risco. Tradutores obtêm um certificado direcional e depois participam de uma sessão de avaliação paga, anônima e de dez dias. Avaliadores obtêm um certificado de idioma nativo antes de poderem fazer a prova de avaliador. Moderadores passam por uma prova de doze questões, mantêm certificado em exatamente um idioma, e são classificados pela precisão e pontualidade de seus turnos anteriores. Autores não podem moderar, avaliar nem apostar na própria obra, e tradutores contratados de uma obra também não podem moderá-la nem apostar nela.

A INKBAY chega primeiro como um cliente Godot completo que demonstra todo o conjunto de regras sobre saldos simulados, e depois como serviço hospedado com gateway real de liquidação em Pi, livro-razão de partidas dobradas e moderação auditada. Este livro branco descreve os dois: as regras são idênticas, só muda a custódia do Pi.

---

## 1. Princípios de projeto

Oito regras condicionam cada decisão de produto. Elas estão aqui porque cada seção seguinte é consequência delas.

1. **Dois formatos, sem áudio.** Só existem `NOVEL` e `COMIC`. Qualquer carga que contenha chaves de áudio é rejeitada pelo validador de conteúdo. Áudio não é um recurso desativado; está fora do produto.
2. **Uma paridade, uma direção de emissão.** 100 INK são sempre 1 Pi. O INK é emitido apenas contra um depósito confirmado de Pi e queimado apenas no saque. Não há um segundo caminho de emissão.
3. **Nenhuma recompensa inventada.** Promoções, certificados, provas, indicações, staking e moderação nunca criam INK. Eles redistribuem INK que já existe, ou não pagam nada.
4. **Dinheiro é livro-razão, não coluna.** Toda mudança de saldo é uma transação de partidas dobradas equilibrada com chave de idempotência. Nenhum caminho de código executa `balance = balance + x`.
5. **Confiança custa uma caução.** Tudo o que pode prejudicar outro participante — publicar, traduzir, denunciar, votar, recorrer — exige uma caução reembolsável ou perdível. Revisões que não custam nada não verificam nada.
6. **Humanos decidem, o dinheiro filtra, a capacidade gateia.** A automação prepara casos, anonimiza identidades e aplica prazos; um caso nunca é aberto sem moderadores certificados suficientes para decidí-lo; pessoas com competência linguística certificada e dinheiro em jogo decidem os resultados.
7. **Idiomas são estados separados.** Idioma da interface, idioma de certificação e idioma da obra são três coisas diferentes e nunca são fundidos em uma única configuração.
8. **Constantes publicadas.** Cada taxa, caução, prazo e limite deste documento é uma constante de produto, visível na interface onde se aplica. Alterar uma é um evento de governança versionado, não um ajuste silencioso.

---

## 2. Visão geral do produto

A INKBAY tem cinco tipos de participantes, e uma conta pode acumular vários papéis.

- **Leitores** descobrem obras, leem capítulos gratuitos, desbloqueiam capítulos pagos com INK, dão gorjetas aos autores, seguem histórias, denunciam obras originais (depósito de 20 INK) e sinalizam traduções por qualidade (sem depósito), e apostam INK nas obras em que acreditam.
- **Autores** publicam obras `NOVEL` ou `COMIC`, definem um preço de desbloqueio por capítulo, mantêm uma caução de 1.000 INK por obra, contratam tradutores, administram as traduções da própria obra, e podem recorrer uma vez por caso de uma violação confirmada.
- **Tradutores** possuem certificado direcional de tradutor, candidatam-se a anúncios de contratação com um depósito de 200 INK, passam por sessões de avaliação anônimas, assinam contrato de divisão e entregam capítulos traduzidos. Um tradutor também pode ser denunciado por qualidade de tradução e dispõe de uma janela de 72 horas para aceitar ou recorrer.
- **Avaliadores** possuem certificado de idioma nativo mais certificado de avaliador, e pontuam traduções candidatas em sessões anônimas de 10 dias com um depósito de 2 INK por revisão.
- **Moderadores** possuem certificado de moderador de idioma único, votam em conselhos cegos com uma aposta de 5 INK por caso, trabalham em turnos de 24 horas, e são promovidos ou rebaixados pela precisão e pontualidade de seu histórico de decisões.

O ciclo central é: um autor publica uma obra e bloqueia 1.000 INK; leitores leem capítulos gratuitos e desbloqueiam os pagos; a receita de desbloqueio fica bloqueada por 90 dias e depois é liberada para o lado criador; um tradutor pode ser contratado para outro idioma, e os leitores desse idioma desbloqueiam a edição traduzida sob as mesmas regras; denúncias, recursos e revisões de qualidade podem interromper o ciclo a qualquer momento, e o dinheiro só se move pelos caminhos descritos neste documento.

Nada na INKBAY tem preço em uma segunda moeda. Não há moeda premium, pontos, gemas nem crédito de criador separado. Uma unidade de conta, uma paridade.

---

## 3. Arquitetura do produto

### 3.1 Modelo de conteúdo

Uma **obra** é o objeto de nível superior. Ela carrega título, capa na proporção 2:3, gênero, formato de conteúdo (`NOVEL` ou `COMIC`), idioma original, sinopse e estado de publicação.

Abaixo da obra ficam os **capítulos**. Um capítulo `NOVEL` é um conjunto ordenado de blocos de texto; um capítulo `COMIC` é um conjunto ordenado de imagens de página com sobreposições de texto opcionais. Ambos compartilham as mesmas regras comerciais: um capítulo tem preço de desbloqueio em INK, onde zero significa gratuito, e pode estar bloqueado, desbloqueado ou retirado.

Uma **tradução** é uma obra derivada. Ela referencia a obra de origem, declara exatamente um idioma de destino e possui sua própria lista de capítulos, seus próprios preços de desbloqueio e suas próprias licenças de leitura. Quem desbloqueou a edição vietnamita não possui a edição japonesa; cada edição é uma compra separada.

As licenças de leitura são a única fonte de verdade dos direitos de leitura. No momento da leitura não se consulta nenhum indicador de "este capítulo é gratuito" além da checagem da licença e do preço do capítulo. O conteúdo é entregue página por página por links assinados de curta duração vinculados à conta e à sessão do leitor, e cada entrega é registrada para marca d'água forense.

### 3.2 Experiência do leitor

A superfície do leitor é organizada em cinco destinos.

**Explorar** mostra o saldo disponível, um sino de notificações com selo de não lidas, busca, filtros de formato (`All`, `NOVEL`, `COMIC`), filtros de gênero, filtros de idioma, um bloco `Top Stake` e um bloco `Most Read`. Os cartões de obra mostram título, autor, idioma, formato, faixa de preço e sinal de leitura. O sino lista notificações acionáveis, marca-as como lidas e conduz cada uma à tela a que pertence; entradas individuais podem ser dispensadas.

**Biblioteca** guarda obras salvas e leituras em andamento, e é onde aparecem as confirmações de desbloqueio e de aposta.

**Página da obra** apresenta capa, sinopse, lista de capítulos, preço de desbloqueio por capítulo, salvar/seguir, `Apply as translator`, `Unlock`, `Stake`, `Report` e, para edições traduzidas, `Report a translation problem`.

**Leitor** apresenta o capítulo, a navegação entre capítulos, os controles de tamanho de fonte `A−` e `A+`, e uma única linha de ações sob a navegação de capítulos: `Unlock now · x INK`, `Top up INK`, `Tip`, `Stake`, `Report` e `Highlight & report a translation error`. A supressão de cópia e uma marca d'água por sessão estão sempre ativas.

**Carteira** é descrita na seção 3.7.

Capítulos gratuitos são legíveis sem saldo. Um capítulo bloqueado mostra seu preço e desbloqueia na hora se o saldo bastar, ou oferece recarga se não bastar. Progresso de leitura, tamanho de fonte, espaçamento entre linhas, fundo e modo de página são guardados por conta e sincronizados entre dispositivos.

### 3.3 Estúdio do autor

O Estúdio do autor tem quatro abas: **Visão geral**, **Obras**, **Tradução** e **NFT**. As abas não têm selo numérico; as contagens ficam dentro de cada aba.

Criar uma obra reúne formato, gênero, capa 2:3, idioma original, sinopse e conteúdo, e publica com uma única ação: `Publish & lock 1,000 INK (90 days)`. A caução é retirada do saldo disponível do autor; não é taxa e é devolvida integralmente após 90 dias sem ocorrências.

Editar uma obra cobre metadados, seleção de capítulos, preço de desbloqueio e idioma original. O idioma original é bloqueado após a publicação porque certificados, traduções e divisões de receita dependem dele.

A escrita de capítulos aceita rascunhos que sobrevivem à navegação, contagem de palavras, publicação agendada e envio. Cada capítulo passa pelo validador de conteúdo, que rejeita chaves de áudio, corpos vazios, páginas de quadrinhos malformadas e cargas proibidas.

A aba Tradução lista os anúncios de contratação criados por esta conta, com filtro por obra, e expõe a lista de candidatos, o relatório de avaliação e as duas ações de contrato descritas na seção 3.4.

### 3.4 Mercado de tradução

Um autor abre um anúncio de contratação para uma de suas próprias obras. O anúncio declara a obra, o idioma de origem lido da obra, o idioma de destino, o preço de desbloqueio esperado, o capítulo usado como teste e a divisão de receita oferecida ao tradutor em passos de 1 ponto de 10% a 80%. Os 10% da plataforma são fixos e não fazem parte da negociação.

A divisão pode ser editada enquanto nenhum tradutor tiver sido formalmente contratado. Assim que um tradutor é selecionado, a divisão fica bloqueada para aquela edição de idioma.

Um tradutor se candidata enviando o capítulo de teste junto com uma **caução de 200 INK**. A elegibilidade exige certificado de tradutor `ACTIVE` para o par ordenado exato, e o autor da obra não pode se candidatar para traduzi-la. As candidaturas esperam numa fila por **30 dias**; sair da fila ou deixá-la expirar reembolsa os 200 INK integralmente. A retirada antes de uma sessão abrir está sempre disponível.

Quando o autor abre uma sessão de avaliação, os 200 INK do candidato selecionado passam a ser a base do pool da sessão descrito na seção 6.3. O autor vê, por candidato: a mediana agregada de pontuação, a decisão de consenso (`Pass`, `Needs revision`, `Fail`), a contagem de revisões válidas e o resultado da amostra do candidato — **não** o texto dos comentários dos avaliadores em idioma nativo, porque o autor, por definição, não lê aquele idioma. O autor então seleciona um tradutor, cujo compromisso recai exatamente sobre os 200 INK já retidos; nenhum valor adicional é retirado na seleção.

Selecionar um tradutor compromete exatamente os 200 INK já retidos; o autor não paga nada a mais na seleção. Um candidato que esperou mais de 30 dias deixa um marcador na obra para que o autor possa abrir um novo anúncio de contratação.

Após a assinatura, o autor pode **advertir** o tradutor, o que entrega um aviso na aba de responsabilidade do tradutor, ou **rescindir o contrato**. Se uma segunda denúncia de qualidade contra a mesma tradução for confirmada, restará apenas a rescisão.

Abrir uma tradução para venda exige um contrato ativo com divisão publicada. Um capítulo traduzido cuja edição não tem contrato nem divisão fica bloqueado para desbloqueio com o estado `split_unset`. A INKBAY nunca inventa uma divisão padrão de 60/30.

### 3.5 Centro de Revisão (avaliação de contratação)

O Centro de Revisão pontua traduções candidatas para anúncios de contratação. O acesso exige um certificado de avaliador para o idioma avaliado, que por sua vez exige um certificado de idioma nativo ativo para o mesmo idioma.

Uma sessão dura **10 dias**. A identidade do candidato é totalmente oculta dos avaliadores. Cada avaliador deposita **2 INK** para participar, e toda revisão enviada deve pontuar os quatro critérios — **fidelidade, naturalidade, tratamento e tom, ausência de tradução automática** — numa escala de 1 a 5, tirar uma decisão coerente com a mediana da sessão, e trazer um comentário de pelo menos 20 caracteres. Revisões a mais de 1,25 pontos da mediana de consenso são anuladas. Revisões puladas, descuidadas (não autenticadas ou com pontuação de confiança abaixo de 70) ou não cooperativas perdem seus 2 INK para o pool.

O pool é **200 INK (a aposta de candidatura do candidato) mais 2 INK por avaliador em vaga**, e é distribuído aos avaliadores válidos coerentes com o consenso, ponderado pelo nível do avaliador: Nível 1 a 1.000‰ e Nível 2 a 1.500‰. O Nível 2 exige pontuação de confiança de pelo menos 90. As partes são arredondadas para baixo ao centavo; o resto é registrado como excedente de conciliação (`RCN-RV-*`). Dinheiro nunca é cunhado: uma sessão sem revisões válidas devolve todos os depósitos e reembolsa o candidato.

A decisão do autor — contratar, revisar ou rejeitar — é tomada a partir do relatório agregado; os comentários individuais ficam dentro do Centro.

### 3.6 Centro de denúncias

O Centro de Denúncias hospeda dois fluxos distintos: **denúncias contra obras originais** e **denúncias contra traduções**.

**Denúncias de obra original.** O formulário oferece quatro grupos de motivos derivados da origem da obra. Toda obra pode ser denunciada por **violação de política de conteúdo** e, quando o caso é confirmado, a caução do autor financia o pool de recompensa. Obras apresentadas como criação original adicionam **direitos autorais / cópia não autorizada**; obras cuja fonte web2 declarada é falsificada adicionam **fonte falsificada / impostura**. A quarta opção, **Outro (escrito pelo denunciante)**, exige que o denunciante escreva pelo menos 8 caracteres descrevendo a violação; todas as denúncias `Other` contra uma mesma obra se fundem num único caso compartilhado de `Outro motivo`, e o texto livre é preservado por denunciante. Enviar custa uma **caução de 20 INK**, cobrada quando o conselho do caso é constituído.

**Denúncias de tradução.** Um leitor pode sinalizar um capítulo traduzido específico por **qualidade de tradução** ou por **Outro (escrito pelo denunciante)** sem nenhum depósito. Denúncias contra a mesma obra e idioma se fundem num único caso de tradução. Uma violação confirmada ali é encaminhada primeiro ao tradutor — que tem **72 horas** para aceitar a constatação ou recorrer com revisão por painel — e só então ao autor, cujas opções são uma advertência que fica arquivada, ou rescisão do contrato.

**Portão de capacidade.** O Centro de Denúncias de um idioma só abre enquanto pelo menos **20 moderadores mantiverem certificados ACTIVE de idioma único naquele idioma**. Denúncias registradas antes disso esperam numa **fila de pendentes**: nenhum depósito é cobrado, a obra permanece visível, e não há expiração. A ativação ocorre automaticamente — numa nova submissão, mudança de elenco, mudança de certificação ou processamento agendado — e a janela de cobrança de 30 dias de cada denúncia na fila começa simultaneamente. Denunciantes com saldo insuficiente na ativação recebem uma **tolerância de recarga de 14 dias**; uma vaga que ainda não puder pagar é anulada e excluída do limiar de cinco leitores, sem perda de dinheiro porque nenhum foi retido.

**Tramitação de casos.** Cinco leitores distintos em 30 dias abrem um caso, que é então decidido por um conselho cego (seção 6.5). Moderadores veem apenas casos do idioma em que são certificados, nunca um caso que tenham denunciado, nunca um caso que envolva sua própria obra ou contrato, e sempre sob um código anônimo. Moderadores certificados podem abrir o roster completo de denúncias do caso: cada submissão, evidência, escopo e horário, cada um rotulado `Anonymous #N` — identidades de denunciantes nunca são exibidas, nem para moderadores.

Os estados são explícitos: `Collecting reports`, `Pending · center not open`, `Blind council · 24h per seat`, `Extended 48h · missing votes`, `Suspended · council could not conclude`, `Under appeal`, `Closed · violation`, `Closed · no violation`, `Removed · quorum not met`, `Violation confirmed · translator response`, `Appeal won · cleared`, e os estados pós-decisão do autor (`Reminded · contract kept`, `Contract terminated`).

### 3.7 Carteira

A carteira tem três partes, sempre visíveis juntas:

1. **Ativos totais** — disponível mais bloqueado, com controle de mostrar/ocultar.
2. **Saldo disponível** — INK que pode ser gasto agora, com equivalente em Pi e as ações `＋ Top up INK` e `↗ Withdraw Pi to my wallet`.
3. **Saldo bloqueado** — total de INK bloqueado, número de itens bloqueados e a ação `View details`.

O INK bloqueado vive em baldes nomeados: `tip`, `translation_90d`, `story_deposit_90d`, `report_deposit_30d`, `appeal_100`, `stake_ink`, a aposta de candidatura do tradutor (`translator_pool`), as vagas de avaliação (`review_stake`) e o fundo da sessão (`review_pool`). Cada linha mostra rótulo, valor, data de liberação e estado.

A recarga recebe um valor em INK, mostra a conversão em Pi antes da confirmação e só credita INK depois de o pagamento em Pi ser verificado. O saque converte INK disponível em Pi pela taxa fixa, cobra **0.01 Pi** de taxa de rede e envia para a carteira vinculada.

O histórico do livro-razão tem dois filtros: cinco grupos de origem (tudo; desbloqueio e convite de 1%; gorjeta e recarga/saque; caução, avaliação e denúncia; aposta e bloqueios de 90 dias) e oito estados (tudo; disponível; bloqueado 90 dias; aguardando recarga de conciliação; devolvido após violação; recuperado; concluído; apostado). Cada linha mostra o tipo de transação, o valor em INK com sinal, a conversão em Pi, a região de saldo afetada, o horário e o código da transação. Tocar numa linha explica o cálculo, a origem do INK real, o marco de 90 dias ou 48 horas e o estado atual. Os valores são arredondados para baixo em 0.01 INK. Ganhos de autores e tradutores entram diretamente no saldo bloqueado de 90 dias e nunca reduzem o saldo disponível.

### 3.8 Perfil e configurações

O Perfil mostra identidade, selos, certificados, configurações de leitura, configurações de notificação e troca de conta. Nomes de exibição são únicos em toda a plataforma: salvar um nome já em uso é rejeitado, sem distinção de maiúsculas e minúsculas.

O cartão de idioma fica em Configurações. Ele mostra o idioma atual da interface, seu nome nativo, seu nome em inglês e se é tradução completa ou tradução por IA, e oferece `Choose language`.

**As configurações de idioma e o livro branco são dois blocos separados.** Logo abaixo de `My certificates` há um bloco `About the platform`, acima de Configurações, que contém o botão `Whitepaper`; ele não faz parte do cartão de idioma. Ele abre este documento no idioma atual da interface, com um aviso de que o texto em inglês é canônico. O botão existe nos doze idiomas fixos e nunca muda sozinho o idioma da interface.

As configurações de leitura cobrem fundo padrão (claro, sépia, escuro), tamanho de fonte, espaçamento entre linhas, modo de leitura (rolagem vertical ou página a página) e o aviso da marca d'água anticópia. As notificações são controladas por um **interruptor mestre** único (`Turn on notifications`, ligado por padrão); quando ligado, o sino de Explorar acumula lançamentos de novos capítulos, avisos de marcos do autor, resultados de denúncias e recursos, e movimentações de saldo em INK, com selo de não lidas (limitado a `9+`) e leitura e exclusão por item. Vincular um código de convite é uma ação única: após vinculado, o campo e os atalhos de comissão são removidos do Perfil.

### 3.9 Arquitetura do sistema

A INKBAY é composta por seis serviços com responsabilidades estreitas.

- **Cliente.** Um aplicativo Godot 4.5 (distribuído no Summer Engine) entrega todas as telas descritas acima, além de leitura offline de capítulos já desbloqueados. O cliente nunca decide um saldo; ele renderiza o estado do servidor.
- **API de catálogo e conteúdo.** Serve obras, metadados de capítulos, licenças e páginas de capítulos. Os corpos dos capítulos ficam em armazenamento de objetos atrás de uma CDN; a API emite URLs assinadas de curta duração vinculadas à conta e à sessão.
- **Serviço de livro-razão.** Um livro-razão de somente acréscimo e partidas dobradas. Cada operação é uma transação com chave de idempotência, e a soma dos lançamentos é sempre zero. Não existe endpoint que grave um saldo diretamente.
- **Gateway Pi.** Cria uma referência de depósito por conta, verifica o Pi recebido contra ela, credita INK a 100 INK por Pi, enfileira saques, desconta a taxa de 0.01 Pi e registra o id da transação on-chain.
- **Serviços de revisão.** O mercado de tradução, o Centro de Revisão e o Centro de Denúncias, cada um com suas cauções, prazos, regras de anonimato e trilha de auditoria.
- **Workers.** Tarefas agendadas liberam receita de 90 dias, liberam caução de história, abrem e liquidam sessões de avaliação de 10 dias, executam os turnos de conselho de 24 horas e o funil de votos de 48 horas, expiram as janelas de recurso de 72 horas, ativam filas de pendentes quando um idioma atinge seu censo, liquidam dívida de conciliação e enviam notificações.

Na compilação de demonstração distribuída, o cliente roda contra um armazenamento simulado com as mesmas regras; saldos de demonstração e eventos on-chain nunca envolvem dinheiro real. A compilação hospedada substitui o armazenamento simulado pelos serviços acima sem mudar nenhuma regra deste documento.

---

## 4. As três camadas de idioma

O idioma é a fonte mais comum de confusão num mercado traduzido, por isso a INKBAY o separa em três camadas que nunca se escrevem entre si.

### 4.1 Camada 1 — Idioma da interface

O idioma da interface é uma propriedade do leitor, não do conteúdo. Fica guardado como `app_language`, o padrão é `en` e muda no instante em que o leitor escolhe outro idioma no Perfil.

Doze idiomas são fixos e traduzidos por completo: inglês, vietnamita, chinês, japonês, coreano, espanhol, francês, alemão, português, russo, indonésio e tailandês. Qualquer outro idioma do catálogo mundial é oferecido por tradução com IA, atrás de um aviso explícito de que a terminologia pode diferir do texto em inglês, com um caminho de um toque de volta ao inglês e um fallback por chave para o inglês quando falta uma string.

O idioma da interface muda a navegação, os botões, as explicações, os tópicos de ajuda e este livro branco. Não muda nada do idioma nativo do leitor, dos seus certificados, dos idiomas que ele pode traduzir nem do idioma de qualquer obra.

### 4.2 Camada 2 — Idiomas de certificação

A certificação é um conjunto de credenciais separadas e direcionais. Toda prova é gratuita, não paga nada, e espera um intervalo obrigatório em vez de uma taxa após uma reprovação.

**Certificado de idioma nativo.** Prova que uma conta consegue ler e escrever um idioma como nativo. Doze questões em três grupos ponderados, aprovação com 80, mínimo de 90 segundos e intervalo obrigatório de 72 horas para nova tentativa. Passar libera a prova de avaliador e o selo de avaliador nativo para aquele idioma.

**Certificado de tradutor.** Emitido por par de idiomas ordenado — chinês para vietnamita é um certificado diferente de vietnamita para chinês. Treze questões em três grupos (`NOVEL` ofício ×5, `COMIC` ofício ×5, políticas ×3) com pesos 35/35/30, aprovação com 80, e categorias críticas (direção errada, identidade, conflito de interesse, cunhagem) que reprovam a tentativa independentemente do total. Os estados são `NOT_STARTED`, `PENDING_REVIEW` e `ACTIVE`; uma revisão pendente bloqueia nova tentativa.

**Certificado de avaliador.** Exige primeiro um certificado de idioma nativo ativo para o mesmo idioma. Doze questões em três grupos com pesos 30/40/30 — regras de rubrica, prática de pontuação, vereditos de casos — aprovação com 80, mínimo de 90 segundos, intervalo de 72 horas. Ele abre o Centro de Revisão apenas para aquele idioma.

**Certificado de moderador.** Doze questões em três blocos — regras e janelas de denúncia (×5, 35%), cauções e o fundo 20/80 (×5, 35%), pontuação estruturada por rubrica de arquivos de caso (×2, 30%) — dentro de um limite de 45 minutos, aprovação com 80 com as questões críticas honradas, mínimo de 90 segundos, e intervalo obrigatório de 72 horas. **Um certificado de moderador cobre exatamente um idioma**, e esse idioma é o único em que o titular pode ver ou votar um caso. Os estados são `NONE`, `ACTIVE` e `PENDING_REVIEW`, com suspensão possível pelas regras de nível.

Nenhum certificado é pago em INK, e passar num certificado nunca paga INK. Certificados condicionam responsabilidade; não são recompensas. A contagem de certificados ACTIVE de moderador por idioma também é o censo que decide se o Centro de Denúncias daquele idioma pode abrir (seção 3.6).

### 4.3 Camada 3 — Idiomas das obras

Cada obra declara um **idioma original** na criação. Esse valor é imutável após a publicação porque o preço dos capítulos, os contratos de tradução, os certificados e as divisões de receita dependem dele.

Cada tradução declara exatamente um **idioma de destino** e se torna sua própria edição, com capítulos e licenças próprios. Uma obra tem, portanto, uma edição original e zero ou mais edições traduzidas, e os leitores escolhem qual edição ler.

A interface do leitor mostra o idioma da edição na página da obra e no leitor, e os filtros de Explorar operam sobre o idioma da edição, não sobre o idioma da interface.

### 4.4 Regras que mantêm as camadas separadas

- Mudar o idioma da interface nunca muda o idioma nativo, um certificado, um par de tradução ou o idioma de uma obra.
- Um certificado de idioma nativo para o idioma X não autoriza traduzir de X nem para X; só o par ordenado exato autoriza.
- Um certificado de tradutor não autoriza avaliação; um certificado de idioma nativo mais um certificado de avaliador autorizam.
- Um certificado de avaliador não autoriza moderação; um certificado de moderador autoriza.
- Um certificado de moderador nunca concede acesso a casos em idioma que não o seu, e certificados de pares de idioma nunca contam para um censo.
- O idioma original de uma obra não pode ser editado após a publicação, e o idioma de destino de uma tradução não pode ser editado após o primeiro desbloqueio pago.
- Uma tradução não pode ser vendida sem contrato ativo com divisão publicada.

### 4.5 Os doze idiomas fixos

| Código | Idioma | Camada 1 | Camada 2 | Camada 3 |
|---|---|---|---|---|
| `en` | Inglês | Tradução completa da interface | Provas de idioma nativo, tradutor, avaliador e moderador | Idioma original e de destino válido |
| `vi` | Vietnamita | Tradução completa da interface | Provas de idioma nativo, tradutor, avaliador e moderador | Idioma original e de destino válido |
| `zh` | Chinês | Tradução completa da interface | Provas de idioma nativo, tradutor, avaliador e moderador | Idioma original e de destino válido |
| `ja` | Japonês | Tradução completa da interface | Provas de idioma nativo, tradutor, avaliador e moderador | Idioma original e de destino válido |
| `ko` | Coreano | Tradução completa da interface | Provas de idioma nativo, tradutor, avaliador e moderador | Idioma original e de destino válido |
| `es` | Espanhol | Tradução completa da interface | Provas de idioma nativo, tradutor, avaliador e moderador | Idioma original e de destino válido |
| `fr` | Francês | Tradução completa da interface | Provas de idioma nativo, tradutor, avaliador e moderador | Idioma original e de destino válido |
| `de` | Alemão | Tradução completa da interface | Provas de idioma nativo, tradutor, avaliador e moderador | Idioma original e de destino válido |
| `pt` | Português | Tradução completa da interface | Provas de idioma nativo, tradutor, avaliador e moderador | Idioma original e de destino válido |
| `ru` | Russo | Tradução completa da interface | Provas de idioma nativo, tradutor, avaliador e moderador | Idioma original e de destino válido |
| `id` | Indonésio | Tradução completa da interface | Provas de idioma nativo, tradutor, avaliador e moderador | Idioma original e de destino válido |
| `th` | Tailandês | Tradução completa da interface | Provas de idioma nativo, tradutor, avaliador e moderador | Idioma original e de destino válido |

---

## 5. A economia: 100 INK = 1 Pi

### 5.1 Uma unidade, uma paridade

O INK é a unidade de conta dentro da INKBAY. Seu único preço é fixo: **100 INK = 1 Pi**, nos dois sentidos, sem spread e sem taxa flutuante. Toda tela que mostra INK mostra também o equivalente em Pi nessa taxa, de modo que o leitor sempre sabe quanto custa um capítulo em Pi.

Não existe segunda moeda. Nem créditos premium, nem token de plataforma, nem token de governança, nem pontos que viram INK depois. Uma única unidade mantém o preço legível e torna o livro-razão auditável.

### 5.2 Criação e destruição

O INK tem exatamente duas operações monetárias.

**Emissão no depósito.** Um leitor envia Pi ao endereço de liquidação com a referência da conta. Quando a transferência de Pi é confirmada, o gateway registra o recebimento de Pi no livro de reserva, credita 100 INK por Pi ao saldo disponível do leitor e guarda o Pi recebido na tesouraria de liquidação.

**Queima no saque.** Um leitor solicita saque de INK disponível. O livro-razão debita o saldo do leitor e credita a conta de compensação de saques, o gateway envia Pi a 100 INK por Pi menos **0.01 Pi** de taxa de rede, e o INK é destruído quando a transferência é confirmada. A taxa é registrada em Pi, nunca em INK recém-criado.

Exemplo: um leitor deposita 5 Pi e recebe 500 INK. Depois saque os 500 INK e recebe 4.99 Pi após a taxa de 0.01 Pi. Os 500 INK deixam de existir.

Nenhum outro processo cria INK. Nem certificados, nem indicações, nem staking, nem recompensas de moderação, nem promoções, nem reembolsos, nem compensações. Tudo o que paga um participante movimenta INK que já está no livro-razão.

### 5.3 Livro-razão e arredondamento

O livro-razão é de partidas dobradas e somente acréscimo. Cada transação tem chave de idempotência, tipo, horário e um conjunto de lançamentos cuja soma é zero. Repetir uma requisição com a mesma chave nunca produz uma segunda transação. Não há caminho de código que atualize um saldo guardado diretamente.

Toda aritmética monetária usa valores de ponto fixo com duas casas decimais. A divisão é arredondada para baixo em **0.01 INK** no nível do fundo e em cada parte individual. O resto nunca é descartado nem pago à plataforma: ele é lançado na conta **Excedente de Conciliação** com um código de caso no formato `RCN-<case>` (sessões de avaliação usam `RCN-RV-*`). Toda divisão, portanto, satisfaz `sum(shares) + surplus = pool`, e toda divisão informa `balanced = true`.

Três consequências decorrem disso. Primeiro, nenhum participante pode receber mais do que o fundo contém. Segundo, a soma de todos os saldos mais todos os fundos mais todas as contas de excedente é constante entre depósitos e saques. Terceiro, qualquer diferença de arredondamento é visível, nomeada e auditável em vez de desaparecer.

### 5.4 Alocação de receita: 90% / 1% / 9%

Cada desbloqueio de capítulo pago é dividido pela mesma regra.

| Destinatário | Parte do preço de desbloqueio | Observações |
|---|---|---|
| Lado criador (autor e, quando a edição é traduzida, tradutor) | **90%** | Obra original: o autor recebe todos os 90%. Tradução: autor e tradutor dividem os 90% conforme o contrato publicado. |
| Programa de convite | **1%** | Pago apenas quando o comprador foi convidado e o desbloqueio é de capítulo pago. Retirado da taxa da plataforma. |
| Operação da plataforma | **9%** | Infraestrutura, liquidação de pagamentos, operação de revisão, suporte e reservas. |

A taxa bruta da plataforma é de **10%**. A comissão de convite de 1% é tirada desses 10%, então a divisão é sempre 90 / 1 / 9 e nunca 90 / 1 / 10. Sem convidante, a plataforma recebe os 10% integrais; o criador continua recebendo 90%.

A alocação é aplicada por desbloqueio, não por mês, não por nível de autor e não por campanha. Mudar essas porcentagens é uma mudança versionada deste documento e dos tipos de transação do livro-razão.

### 5.5 Divisões de tradução

Uma edição traduzida tem a mesma taxa de plataforma de 10% e os mesmos 90% do lado criador. Os 90% do criador são divididos conforme o contrato que o autor publicou no anúncio de contratação.

| Parte do tradutor | Parte do autor | Operação da plataforma | Programa de convite | Total do lado criador |
|---|---|---|---|---|
| 10% | 80% | 9% | 1% | 90% |
| 30% | 60% | 9% | 1% | 90% |
| 50% | 40% | 9% | 1% | 90% |
| 80% | 10% | 9% | 1% | 90% |

A taxa bruta da plataforma é sempre 10%: 9% para operação mais 1% para o programa de convite. Quando o comprador não foi convidado, a plataforma fica com os 10% integrais e o lado criador continua recebendo 90%.

A parte do tradutor é escolhida em passos de 1 ponto entre 10% e 80%. É editável até um tradutor ser formalmente contratado e fica bloqueada depois. Se uma edição não tem contrato nem divisão publicada, o desbloqueio é bloqueado com `split_unset`; não há padrão implícito.

O arredondamento por parte aplica-se ao tradutor, à parte de operação da plataforma e à comissão de convite, e o autor recebe o restante para que todas as partes somem exatamente o preço do capítulo. Por isso o valor do autor pode ser um centavo maior que um cálculo percentual ingênuo.

### 5.6 Gorjetas

Uma gorjeta é paga com INK disponível e creditada **100% no saldo disponível do destinatário**. Sem taxa de plataforma, sem comissão de convite, sem bloqueio de 90 dias e sem obrigação de reembolso se a obra for depois considerada em violação. Gorjetas são transferência direta de INK existente entre o leitor e o lado criador, registrada como transação do livro-razão.

### 5.7 O bloqueio de receita de 90 dias

A receita de desbloqueio é creditada no **saldo bloqueado de 90 dias**, não no saldo disponível. O bloqueio existe por um motivo: uma violação encontrada dentro da janela pode ser revertida sem perseguir dinheiro que o autor já sacou.

Após 90 dias sem violação confirmada, a receita é liberada integralmente para o saldo disponível. Receita bloqueada continua sendo dinheiro do autor; ela aparece nos ativos totais, é visível no livro-razão e não pode ser gasta, apostada nem sacada até a liberação.

O bloqueio é por item de receita, não por conta. Cada desbloqueio de capítulo gera seu próprio lançamento datado, de modo que as liberações acontecem continuamente e não num único evento anual.

### 5.8 O programa de convite

Uma conta pode compartilhar um código de convite. Quando um convidado desbloqueia um capítulo pago com INK disponível, o convidante ganha **1% desse preço de desbloqueio**, retirado da taxa da plataforma. A comissão é revisada por **90 dias** e é recuperada se a obra for depois confirmada em violação.

Cada conta tem exatamente um código de convite pessoal: **seis caracteres**, sempre com pelo menos uma maiúscula, uma minúscula e um dígito, único em toda a plataforma e sensível a maiúsculas e minúsculas. Uma colisão regenera o código antes de gravá-lo. O vínculo é feito uma única vez, no Perfil, e depois o campo e os atalhos de comissão ficam ocultos; um código nunca pode ser seu próprio convidante, e nenhum código cria INK.

A comissão limita-se a desbloqueios de capítulos pagos. Gorjetas, cauções, apostas, taxas de certificado (que são zero) e recargas não geram comissão. O código de convite é bloqueado após ser definido, e o histórico de desbloqueios do convidado e a comissão acumulada são visíveis em Carteira → Earn INK.

### 5.9 Exemplos calculados

**Obra original, 50 INK, leitor convidado.** Autor 45.00 INK, plataforma 4.50 INK, convidante 0.50 INK. O valor do autor fica bloqueado por 90 dias; o do convidante é revisado por 90 dias.

**Obra traduzida, 50 INK, parte do tradutor 30%, leitor convidado.** Tradutor 15.00 INK, autor 30.00 INK, plataforma 4.50 INK, convidante 0.50 INK. O total da plataforma é 5.00 INK, que é a taxa bruta de 10%.

**Arredondamento, 10.01 INK, parte do tradutor 33%.** Tradutor floor(10.01 × 0.33) = 3.30 INK; plataforma floor(10.01 × 0.10) = 1.00 INK; autor 10.01 − 3.30 − 1.00 = 5.71 INK. A divisão fica equilibrada e nenhum excedente é criado porque o autor absorve o resto.

**Depósito e saque.** 5 Pi viram 500 INK. Sacar os 500 INK devolve 4.99 Pi após a taxa de 0.01 Pi. Os ativos totais do leitor caem a zero e os 500 INK são queimados.

### 5.10 O que o INK não é

O INK é uma unidade de conta pré-paga para conteúdo na INKBAY. Não é valor mobiliário, não é participação, não é direito sobre receita da plataforma, não é token de governança e não é produto de investimento. Não paga juros nem rendimento de staking. Seu valor em Pi é fixado pelo produto, enquanto o valor de mercado do próprio Pi está fora do controle da INKBAY. Manter INK expõe o titular aos mesmos riscos de manter Pi, mais o risco de o serviço ficar indisponível, restrito ou descontinuado em alguma jurisdição.

O INK se move entre contas apenas por fluxos documentados: desbloqueio, gorjeta, depósito, saque, caução, reembolso, divisão, recurso, pool de avaliação e aposta. Não existe transferência livre entre usuários.

---

## 6. Cauções, moderação, avaliações e recuperação de 90 dias

### 6.1 Caução de obra: 1.000 INK por 90 dias

Publicar uma história bloqueia **1.000 INK** do saldo disponível do autor por **90 dias**. A caução não é uma taxa. Se nenhuma violação for confirmada, ela volta integralmente ao saldo disponível no fim do período.

A caução é por obra, não por conta. Publicar uma segunda obra bloqueia outros 1.000 INK. O bloqueio aparece na carteira como um item `story_deposit_90d` com data de criação, data de liberação e estado.

Se a obra for confirmada em violação, a caução é perdida imediatamente — o prazo de 90 dias não precisa terminar — e passa a formar o pool descrito na seção 6.6. Se o autor recorrer e perder, o depósito de recurso de 100 INK entra no mesmo pool.

### 6.2 Depósito de candidatura à tradução: 200 INK e uma fila de 30 dias

Candidatar-se para traduzir uma obra exige um certificado de tradutor `ACTIVE` para o par ordenado exato e um depósito de **200 INK**. O depósito fica retido em caução enquanto a candidatura espera.

A fila dura **30 dias**. Sair da fila ou deixá-la expirar devolve os 200 INK integrais (a interface marca a vaga como `Expired · 200 INK refunded`). Quando o autor abre uma sessão de avaliação, os 200 INK passam a ser a base do pool da sessão e não são devolvidos ao candidato; é o custo de ter a obra avaliada por avaliadores certificados.

Selecionar um tradutor compromete exatamente os 200 INK já retidos; o autor não paga nada a mais na seleção. Um candidato que esperou mais de 30 dias deixa um marcador na obra para que o autor possa abrir um novo anúncio de contratação.

### 6.3 Sessões de avaliação: o pool (200 + 2N)

Uma sessão acomoda até doze avaliadores nativos para o idioma da amostra; cada avaliador em vaga bloqueia **2 INK**. A sessão dura **10 dias** a partir da constituição das vagas. Uma revisão só é válida se os quatro critérios (fidelidade, naturalidade, tratamento e tom, ausência de tradução automática) estiverem pontuados de 1 a 5, a decisão do avaliador coincidir com a decisão implicada pela mediana de consenso, a pontuação composta estiver a no máximo 1.25 da mediana, o comentário tiver pelo menos 20 caracteres, e o avaliador estiver autenticado com pontuação de confiança de pelo menos 70 e tiver cooperado plenamente.

Na liquidação, o pool é **200 + 2N INK** (N avaliadores em vaga) e é distribuído entre os avaliadores válidos ponderado pelo nível do avaliador — **Nível 1 a 1.000‰, Nível 2 a 1.500‰** (o Nível 2 exige confiança ≥ 90). Cinco avaliadores de Nível 1 sobre uma base de 200 INK ganham portanto cerca de 40 INK cada. Avaliadores cujas submissões forem puladas ou inválidas perdem seus 2 INK para o pool; avaliadores em vaga que nunca enviam também perdem. As partes são arredondadas para baixo ao centavo e o resto vai para o excedente de conciliação `RCN-RV-*`, mantendo `paid + remainder = pool`.

O autor recebe apenas números agregados — medianas por critério, decisão de consenso, contagem de revisões válidas — nunca o texto dos comentários.

### 6.4 Denúncias de leitores: 20 INK, cinco leitores e o portão de censo

Uma denúncia de leitor contra uma obra original custa um depósito de **20 INK** e indica um de quatro grupos de motivos: violação de política de conteúdo, direitos autorais / cópia não autorizada (criações originais), fonte falsificada / impostura (fontes web2 declaradas), ou `Other`, em que o denunciante escreve o motivo com pelo menos 8 caracteres. Todas as denúncias `Other` sobre uma obra se fundem num único caso; o texto livre é preservado por denunciante dentro dele.

Uma denúncia isolada não abre caso. Dois portões devem ser satisfeitos simultaneamente:

1. **Limiar.** **Cinco leitores distintos** devem denunciar a mesma obra dentro de **30 dias** da abertura da janela do caso. Abaixo de cinco quando a janela fecha, cada depósito é reembolsado integralmente e o caso expira.
2. **Censo.** O idioma do caso deve ter **pelo menos 20 certificados ACTIVE de moderador de idioma único**. Se não tiver, o caso fica na **fila de pendentes**: nenhum depósito é cobrado, nada é aplicado à obra, e não há espera máxima. Quando o censo é atingido, o centro se ativa — na próxima submissão, mudança de elenco, mudança de certificação ou varredura agendada — a janela de cada denunciante na fila começa de uma vez, e os depósitos de 20 INK são bloqueios então. Um denunciante com saldo insuficiente tem **14 dias** para recarregar; uma vaga que ainda não puder pagar é anulada e removida da contagem de cinco leitores.

Quando os dois portões são aprovados, o caso entra no conselho cego.

### 6.5 O conselho cego

Um caso é decidido por um conselho montado às cegas a partir do pool certificado do idioma do caso — a composição das vagas e as identidades ficam ocultas dos votantes — e dimensionado pelas faixas de nível do pool:

| Regra | Valor |
|---|---|
| Vagas | floor(40% do Nível 1) + floor(30% do Nível 2) + floor(10% do Nível 3) |
| Alternativa | floor(60% do Nível 1) quando não existem moderadores de Nível 2 nem de Nível 3 |
| Arredondamento | sempre rígido — um pool enxuto pode acomodar menos vagas que o esperado, nunca é inflado |
| Origem das vagas | a escada de promoção por nível da seção 8.5, não a nota da prova de certificado |
| Turno | cada vaga deve votar dentro de **24 horas** ("My shift") |
| Vaga atrasada | o caso é reatribuído, até **3 reatribuições por caso** |
| Penalidade por falta | a vaga perdida fica suspensa **7 dias** por ocorrência, teto acumulado de **30 dias** |

Um caso pode ser concluído antecipadamente quando **100% dos votos das vagas ocupadas estiverem dentro**; uma conclusão alternativa exige pelo menos **2/3 das vagas participando** e pelo menos **60% dos votos emitidos válidos**. Caso contrário, aplica-se a regra do funil: **pelo menos 10 votos válidos em 48 horas**, uma **prorrogação automática de 48 horas** quando faltam votos, mantendo os votos já registrados.

| Resultado | Regra |
|---|---|
| Consenso | Os votos coincidentes com o veredito final o decidem; um acordo de Nível 1 de 90% ou mais pode encerrar antecipadamente. |
| Abaixo de 10 votos após prorrogação | o caso é removido; todos os depósitos de denunciantes e todas as apostas de moderadores são reembolsados integralmente; nada é aplicado à obra. |
| Conselho não conclui após 3 reatribuições | o caso é suspenso com os depósitos reembolsados; pode ser denunciado novamente após 30 dias. |
| Empate | resolve-se conservadoramente como `NO_VIOLATION`; um caso nunca fica pendurado. |

Moderadores votam apenas em seu idioma certificado, nunca num caso que denunciaram, e sempre sob um código anônimo. Um voto válido devolve sua aposta de **5 INK**; um voto no lado perdedor de uma violação confirmada a perde para o pool.

### 6.6 A divisão da violação: 20% / 80%

Quando uma violação é confirmada, o pool é a soma do que o lado perdedor efetivamente perdeu:

- a caução de obra de **1.000 INK** perdida (retirada mesmo que o prazo de 90 dias não tenha terminado);
- o depósito de recurso de **100 INK**, se um recurso foi apresentado e perdido;
- **20 INK** de cada denunciante cuja submissão ficou do lado errado do veredito;
- **5 INK** de cada moderador cujo voto ficou do lado errado.

Desse pool:

- **20%** vão para os leitores cujas denúncias estavam corretas, divididos igualmente; cada um recebe também de volta o próprio depósito de **20 INK**.
- **80%** vão para os moderadores cujos votos coincidiram com o veredito, ponderados por seu nível — **Nível 1 = 1.000‰, Nível 2 = 1.250‰, Nível 3 = 1.500‰**; cada um recebe também de volta a própria aposta de **5 INK**.

As partes são calculadas em centavos inteiros com divisão para baixo; o resto é lançado no excedente de conciliação com um código de caso como `RCN-<case>`, de modo que `paid + surplus = pool` e nenhuma recompensa é jamais cunhada. Se o recurso for bem-sucedido (`CLEAN`), nenhum dinheiro do autor é retirado: **100%** dos depósitos de denunciantes e das apostas perdidas fluem para os votos corretos com os mesmos pesos de nível. Os leitores que pagaram pela obra são reembolsados separadamente conforme a seção 6.8 — integralmente dentro do bloqueio de 90 dias, proporcionalmente depois; o reembolso deles não sai da quota de 20% dos denunciantes.

**Exemplo calculado.** Pool = 1.000 + 100 = 1.100 INK. Cinco denunciantes corretos dividem 220 INK, ou 44.00 INK cada, mais seus depósitos de 20 INK. Seis moderadores corretos — três de Nível 1, dois de Nível 2, um de Nível 3 — dividem 880 INK com pesos 3.000 + 2.500 + 1.500 = 7.000 unidades de milésimo. Uma unidade de peso vale 125.714…, logo o Nível 1 recebe 125.71 INK, o Nível 2 157.14 INK e o Nível 3 188.57 INK. O total distribuído é 879.98 INK e 0.02 INK é registrado como excedente de conciliação.

### 6.7 Recursos: 100 INK e 72 horas

Quando o Nível 1 aceita uma violação, o autor recebe o processo completo e pode recorrer em **72 horas**, depositando **100 INK**. Não recorrer dentro da janela confirma a violação e liquida o fundo.

Um recurso é encaminhado a um painel que não votou no caso original — avaliadores de nível superior onde o idioma os tiver, caso contrário um painel sorteado aleatoriamente de moderadores certificados que se abstiveram. Ganhar o recurso devolve os 100 INK e reverte a violação; o caso se liquida como `CLEAN` nos termos da seção 6.6. Perdê-lo faz os 100 INK entrarem no pool da divisão e confirma o resultado original.

O autor pode ver o caminho de aceitação ou rejeição e a conclusão final no registro de recurso da obra. Os leitores denunciantes podem ver que um recurso foi apresentado, sua etapa de encaminhamento e o resultado final.

### 6.8 A recuperação de 90 dias

O bloqueio de 90 dias sobre a receita de desbloqueio existe para que uma violação possa ser revertida sem correr atrás de dinheiro já sacado.

**Violação encontrada dentro de 90 dias.** A liberação é cancelada, a receita relevante é recuperada, e cada leitor que pagou pela edição afetada recebe de volta, no saldo disponível, exatamente o INK que pagou, registrado como `TRANSLATION_CLAWED_BACK`. A receita bloqueada restante do autor é usada primeiro; se não bastar, aplica-se a ordem de recuperação da seção 6.9.

**Violação encontrada depois de 90 dias.** O conteúdo é removido imediatamente. Os reembolsos são pagos com os fundos efetivamente recuperados para essa edição, `S`, em proporção ao que cada leitor pagou, `Rᵢ`, sobre o total pago por todos os leitores dessa edição, `T`: `floor(S × Rᵢ / T)`, arredondado para baixo em 0.01 INK. Qualquer falta é registrada como dívida contra a conta em violação com o estado `awaiting reconciliation top-up`, e é paga automaticamente à medida que mais INK é recuperado dessa conta. A dívida é visível para os leitores afetados no bloco de conciliação da carteira.

Nenhum leitor é nunca pago em INK criado de novo. Se o pool recuperado não cobrir todos os reembolsos hoje, o restante é uma obrigação nomeada e rastreada, não uma promessa.

### 6.9 Ordem de recuperação e dívida de conciliação

Quando a caução de 1.000 INK de um autor, reembolsos ou penalidades devem ser cobrados, a INKBAY retira valor numa ordem fixa:

1. O saldo disponível da conta.
2. A receita ainda bloqueada no período de 90 dias.
3. Uma dívida de conciliação registrada contra a conta.
4. A reserva operacional, apenas para a parte que as três primeiras não cobrem.

A dívida de conciliação não é perdão nem dinheiro novo: é uma obrigação liquidada com ganhos futuros. Cada entrada leva o código do caso, o valor, o motivo e o estado. A carteira mostra o total em aberto no bloco `Awaiting reconciliation top-up`.

### 6.10 Conflitos de interesse e anticolusão

- Uma conta com selo de Autor ou de Tradutor não pode moderar nem avaliar casos; níveis existentes pausam automaticamente enquanto um papel conflitante estiver ativo.
- Um autor não pode denunciar, moderar, avaliar nem apostar na própria obra.
- Um tradutor contratado para uma obra não pode moderar nem apostar nessa obra.
- Um denunciante não pode votar no caso que denunciou.
- Moderadores e avaliadores aparecem apenas como códigos anônimos; o roster completo de denúncias é visível a moderadores certificados apenas como entradas `Anonymous #N` — identidades de denunciantes nunca são exibidas nele.
- As cauções tornam a colusão cara: um voto errado perde INK real, e uma violação confirmada redistribui a aposta do perdedor aos participantes corretos.
- Os papéis sempre seguem a conta conectada, nunca uma visualização simulada dentro de um chat ou tela de prévia.

---

## 7. Staking de INK, Boost Score e NFTs

### 7.1 Objetivo

O staking é um sinal de descoberta. Um leitor que acredita que uma obra merece atenção pode bloquear INK atrás dela por um prazo escolhido, e o Boost Score da obra sobe. O staking não é um contrato de investimento: não paga juros, dividendos nem parte da receita, e nunca cria INK.

### 7.2 Mecânica

O INK apostado passa do saldo disponível para o balde `stake_ink` com uma data de vencimento. Os prazos vão de 1 a 180 dias. No vencimento, o capital volta **100%** ao saldo disponível. Não existe retirada antecipada; o prazo é o compromisso.

A elegibilidade para apostar segue a conta conectada. Autores não podem apostar nas próprias obras, e tradutores contratados não podem apostar em obras que traduzem. Quando um autor abre a página da própria obra, a ação de aposta fica desativada com a explicação de que a autoaposta é excluída para manter honesta a tabela de Stake; um tradutor vê o aviso equivalente.

### 7.3 Multiplicadores de prazo

| Prazo | Multiplicador |
|---|---|
| Menos de 60 dias | 1.0× |
| 60 a 89 dias | 1.5× |
| 90 a 179 dias | 2.0× |
| 180 dias ou mais | 3.0× |

### 7.4 Boost Score

`Boost Score = INK apostado × multiplicador de prazo`. A pontuação é apenas um dado de ordenação. Não é saldo, não é token, não é transferível e não é resgatável. O Explorar mostra um bloco `Top Stake` e uma tabela completa de stake, onde cada linha mostra posição, INK apostado, multiplicador, Boost Score e atividade de leitura, para que uma aposta grande não possa ultrapassar em silêncio uma obra realmente lida sem que os números estejam visíveis.

Exemplo: 5.000 INK apostados por 120 dias produzem 5.000 × 2.0 = 10.000 de Boost Score e devolvem 5.000 INK no vencimento.

### 7.5 Regras que mantêm o staking honesto

- Só INK disponível pode ser apostado; receita bloqueada, cauções e depósitos não.
- O mesmo INK não pode sustentar duas obras ao mesmo tempo.
- O staking não concede direitos de leitura, poder de moderação nem direitos de tradução.
- Um veredito de violação não confisca a aposta, porque a aposta não é garantia de qualidade; ela apenas deixa de contar para a tabela se a obra for removida.
- O Boost Score cai para zero no vencimento, quando o capital é devolvido.

### 7.6 Situação dos NFTs

Os NFTs aparecem no produto como um cartão de estado marcado **Em desenvolvimento**. Hoje não existe ação de cunhagem, ação de compra, ação de venda nem emissão de INK associada a NFTs.

O desenho pretendido, ainda não ativo, é que o progresso do Boost Score de uma obra desbloqueie o direito de comprar um NFT dessa obra. A compra seria liquidada em INK, não cunharia INK, não prometeria receita, valor de revenda ou lucro, e seria opcional. Qualquer implementação futura será publicada como uma nova versão deste documento antes de ser ativada, com sua análise contratual, de custódia e jurisdicional.

---

## 8. Funções, selos e certificados

### 8.1 Leitor

Um leitor não precisa de certificado. O selo de leitor registra capítulos lidos e a sequência de leitura atual, e desbloqueia a partir do próprio histórico de leitura da conta. A leitura é gratuita onde o autor definiu o preço como zero, e capítulos pagos exigem uma licença de leitura comprada com INK disponível.

### 8.2 Autor

O selo de autor registra quantas obras estão publicadas e quanta caução está retida no momento, a 1.000 INK por obra. Publicar exige uma conta válida ligada ao Pi, um registro de obra completo e a caução. Os autores administram suas próprias obras e as traduções de suas próprias obras, e podem recorrer uma vez por caso de uma violação confirmada.

### 8.3 Tradutor

O selo de tradutor registra o número de pares de idiomas com certificado `ACTIVE`. Um tradutor só pode candidatar-se a pares para os quais é certificado, não pode candidatar-se à própria obra, e não pode traduzir para um segundo idioma uma obra com a qual já tem contrato sem um contrato separado.

### 8.4 Avaliador

Avaliar traduções candidatas exige três coisas ao mesmo tempo: um **certificado de idioma nativo** ativo para o idioma avaliado, um **certificado de avaliador** ativo para esse idioma, e standing de avaliador (pontuação de confiança ≥ 70; a ponderação de pagamento do Nível 2 exige ≥ 90). Avaliadores nunca veem a identidade do candidato, e autores nunca veem os comentários dos avaliadores.

### 8.5 Moderador

Um moderador mantém certificado em **exatamente um idioma** e só pode ver casos nele. A moderação é trabalho por turnos: os casos chegam pelo conselho cego, cada vaga traz um prazo de 24 horas, e o **nível** do moderador — Nível 1 Aprendiz, Nível 2 Confiável, Nível 3 Elite — é conquistado pelo registro de decisões, não pela nota da prova.

| Regra | Valor |
|---|---|
| Janela móvel | os últimos 15 casos decididos |
| Nível 1 → Nível 2 | ≥ 15 casos, ≥ 80% de concordância com os vereditos finais, ≥ 80% de precisão móvel, ≥ 90% de votos no prazo |
| Nível 2 → Nível 3 | ≥ 35 casos totais com ≥ 15 decididos no Nível 2, ≥ 88% de concordância, ≥ 86% de precisão móvel, ≥ 95% de votos no prazo |
| Rebaixamento do Nível 3 | precisão móvel abaixo de 82% ou concordância geral abaixo de 84% (mínimo de 10 casos no nível) |
| Rebaixamento do Nível 2 | precisão móvel abaixo de 75% ou concordância geral abaixo de 76% (mínimo de 10 casos no nível) |
| Reavaliação após rebaixamento | 7 dias |
| Períodos de silêncio | 14 dias após uma violação de regra, 30 dias após um rebaixamento, antes de nova promoção |
| Pausa automática | 24 horas quando prazos de turno são repetidamente perdidos |

Os pesos de nível (1.000 / 1.250 / 1.500‰) dimensionam a divisão da recompensa na seção 6.6 e a composição do conselho na seção 6.5. Conflitos de interesse pausam níveis automaticamente: manter um selo de Autor ou de Tradutor bloqueia as funções de moderação até o papel ser liberado.

### 8.6 Parâmetros dos exames

| Credencial | Estrutura | Aprovação | Regras especiais |
|---|---|---|---|
| Idioma nativo | 12 perguntas / 3 grupos ponderados | 80 | mínimo de 90 s; intervalo de 72 h para nova tentativa; libera a prova de avaliador |
| Tradutor (por par ordenado) | 13 perguntas: NOVEL ×5, COMIC ×5, políticas ×3; pesos 35/35/30; 7/7/10 pontos | 80 | categorias críticas (direção, identidade, conflito de interesse, cunhagem) reprovam independentemente do total; estados `NOT_STARTED`, `PENDING_REVIEW`, `ACTIVE` |
| Avaliador | 12 perguntas: 3/5/4; pesos 30/40/30 | 80 | exige o certificado de idioma nativo para o mesmo idioma; mínimo de 90 s; intervalo de 72 h |
| Moderador | 12 perguntas: regras ×5, economia ×5, rubrica ×2; pesos 35/35/30; 7/7/15 pontos; limite de 45 minutos | 80 | questões críticas honradas; mínimo de 90 s; intervalo de 72 h; **um idioma por certificado**; censo para o portão de idioma |

Toda prova é gratuita. Nenhuma prova paga INK, e nenhuma prova pode ser comprada. Uma tentativa reprovada espera pelo seu intervalo obrigatório, não por um pagamento.

### 8.7 Separação entre selos e funções

Selos descrevem atividade; certificados descrevem competência verificada; níveis descrevem confiabilidade de revisão. São três sistemas diferentes e nenhum deles pode ser comprado. Ter o selo de Autor não torna uma conta moderadora, ter o nível 3 de moderação não a torna avaliadora, e ter um certificado de tradutor não autoriza avaliação.

---

## 9. Roteiro

O roteiro está escrito como etapas verificáveis, não como listas de funcionalidades. Cada etapa nomeia o que deve ser verdadeiro antes de a seguinte começar.

### Etapa 0 — Fundação (concluída no cliente de demonstração)

Modelo de conteúdo para `NOVEL` e `COMIC`; preços por capítulo; carteira com regiões disponível e bloqueada; livro-razão de partidas dobradas com chaves de idempotência; conversão fixa 100 INK = 1 Pi; interface em doze idiomas; perfil, configurações e este livro branco.

**Concluída quando:** cada alteração de saldo é uma transação de livro-razão equilibrada, as repetições nunca duplicam uma transação, e nenhuma tela consegue exibir um saldo que o livro-razão não contém.

### Etapa 1 — Leitura (concluída no cliente de demonstração)

Explorar, busca, filtros, páginas de obra, leitor de capítulos, biblioteca, progresso de leitura, configurações de fonte e layout, marca d'água e supressão de cópia, edições traduzidas com suas próprias licenças de leitura.

**Concluída quando:** um leitor consegue ir do Explorar a um capítulo pago, desbloqueá-lo, lê-lo offline após o desbloqueio, e ver o mesmo progresso num segundo dispositivo.

### Etapa 2 — Economia (concluída no cliente de demonstração, pendente de liquidação hospedada)

Caução de obra, depósitos de candidatura à tradução, bloqueio de receita de 90 dias, alocação 90 / 1 / 9, divisões de tradução, gorjetas, comissão de convite, depósito de recurso, pools de avaliação e divisão da violação.

**Concluída quando:** um ano simulado de desbloqueios, reembolsos, recuperações, divisões e arredondamentos produz um livro-razão que fecha ao centavo contra um arquivo de conciliação independente.

### Etapa 3 — Revisão e confiança (largamente concluída no cliente de demonstração)

Centro de Denúncias com o portão de censo de 20 moderadores, fila de pendentes, conselho cego com turnos de 24 horas e funil de votos de 48 horas, liquidação ponderada por nível, recursos, o fluxo de denúncia de tradução com a etapa de resposta de 72 horas do tradutor, o Centro de Revisão com sessões anônimas de 10 dias, a escada de níveis do moderador, advertência ao autor e rescisão de contrato, e um registro de auditoria para cada ação privilegiada.

**Concluída quando:** um caso de violação completo — denúncia, ativação por censo, quórum, votos, veredito, recurso, reembolso, divisão e conciliação — pode ser executado de ponta a ponta na interface e reconstruído apenas a partir do registro de auditoria.

### Etapa 4 — V1 pública (hospedada)

Liquidação real em Pi com depósitos verificados e saques enfileirados, KYC para saque, API hospedada e armazenamento de conteúdo, entrega por CDN com links assinados, notificações push, painéis operacionais, backups e recuperação num ponto no tempo, termos e política de privacidade publicados, revisão jurisdicional do modelo INK.

**Concluída quando:** um leitor consegue depositar Pi, desbloquear um capítulo e lê-lo, e um autor consegue sacar receita liberada, com cada passo conciliando contra a tesouraria de Pi e o extrato do banco ou da exchange.

### Etapa 5 — Escala

Separação do serviço de busca, réplicas de leitura, cache de borda para capítulos populares, partição dos logs de acesso, pagamentos em lote, QA de idiomas ampliado, equipes de moderação por idioma (o portão de censo torna idiomas subequipados visíveis por design), e o programa de NFTs apenas se a revisão legal e de produto da seção 7.6 estiver concluída.

**Concluída quando:** a plataforma mantiver suas metas de latência e conciliação sob carga sustentada, em todos os idiomas fixos, sem adicionar um único caminho novo de emissão de INK.

---

## 10. Segurança, conformidade e riscos

### 10.1 Integridade do livro-razão

Saldos derivam de um livro-razão de somente acréscimo, nunca guardados como um número mutável. Cada operação leva uma chave de idempotência, e o banco de dados rejeita qualquer transação cujos lançamentos não somem zero. Saques são enfileirados, assinados e conciliados contra a tesouraria de Pi. A conciliação diária compara totais do livro-razão, totais da tesouraria e extratos do gateway; uma divergência aciona um operador e congela os saques até ser resolvida.

### 10.2 Custódia e liquidação em Pi

Depósitos exigem uma transferência on-chain confirmada que corresponda à referência da conta. Saques exigem um destino verificado, uma solicitação assinada e, acima de um limiar, uma segunda aprovação. A taxa de 0.01 Pi cobre o custo de rede e é registrada em Pi. A INKBAY não empresta, não rehipoteca nem investe o Pi dos clientes; a tesouraria o guarda para lastrear o INK em circulação um para um à taxa fixa.

### 10.3 Proteção de conteúdo

Capítulos são entregues página a página por links assinados de curta duração vinculados à conta e à sessão do leitor. Supressão de cópia, marcas d'água por sessão e logs de acesso apoiam o rastreamento forense de cópias vazadas. As licenças de leitura são verificadas no servidor a cada página, por isso esconder um controle do cliente nunca concede acesso.

### 10.4 Integridade da moderação

As identidades de moderadores e avaliadores são mascaradas; até o roster de denúncias visível ao moderador expõe apenas rótulos `Anonymous #N`. Os conselhos são cegos: a composição fica oculta enquanto os votos estão abertos, e as vagas são reatribuídas automaticamente quando turnos são perdidos. As cauções tornam o voto falso caro. Autores, tradutores e denunciantes são excluídos de casos em que têm interesse. Cada veredito, voto, prorrogação, reavaliação, remoção e recurso é escrito num registro de auditoria que não pode ser editado pelas pessoas que descreve.

### 10.5 Riscos econômicos

- **Risco de paridade.** A paridade 100 INK = 1 Pi é uma regra do produto, não um preço de mercado. Se o próprio Pi perder valor, o INK perde o mesmo valor.
- **Risco de liquidez.** Os saques dependem da tesouraria e das condições da rede Pi. As filas podem crescer durante congestionamento.
- **Falta de reembolso.** Uma violação tardia pode exceder os fundos ainda recuperáveis. A falta vira dívida rastreada, não dinheiro instantâneo.
- **Concentração.** Um pequeno número de grandes apostadores pode dominar a tabela de Boost; por isso a tabela publica a aposta bruta e a atividade de leitura ao lado da pontuação.
- **Risco de demanda.** Se os leitores não desbloquearem capítulos, os criadores não ganham nada. Não existe subsídio que esconda isso.
- **Risco de censo.** Um idioma com menos de 20 moderadores certificados acumula casos pendentes em vez de decidí-los. O acúmulo é visível por design; o recrutamento é a única alavanca.

### 10.6 Riscos de idioma e de IA

A tradução da interface por IA pode traduzir mal a terminologia, e é por isso que os doze idiomas fixos estão totalmente traduzidos, os idiomas por IA carregam um aviso, as chaves em falta recorrem ao inglês, e este livro branco declara que o texto em inglês prevalece. A tradução automática de conteúdo é explicitamente penalizada na pontuação de tradutores e avaliadores; não substitui um tradutor certificado.

### 10.7 Risco regulatório e de plataforma

O modelo INK pode ser tratado de forma diferente entre jurisdições, e o próprio Pi está sujeito à sua posição regulatória. A INKBAY, por isso: mantém o INK não transferível fora dos fluxos documentados, não paga rendimento, não vende token, não publica expectativa de lucro, exige KYC para saque, mantém registros para auditoria, e revê cada mercado antes do lançamento. A distribuição móvel pode exigir regras de compra dentro do aplicativo diferentes da liquidação direta em Pi; os preços por canal serão publicados separadamente quando necessário.

### 10.8 Risco operacional

A entrega de conteúdo, os webhooks de pagamento e as tarefas agendadas são pontos únicos de falha se não forem monitorados. A INKBAY monitora latência p95, taxa de falha de webhooks, atraso de tarefas e divergências de conciliação; mantém backups com recuperação num ponto no tempo; e ensaia a restauração do serviço a partir de backup. Uma tarefa de liberação atrasada nunca altera um valor, apenas o seu momento.

### 10.9 O que a INKBAY não promete

A INKBAY não promete que o INK se valorizará, que o Pi manterá seu valor, que uma obra lucrar, que uma tradução será selecionada, que um recurso terá sucesso ou que um NFT terá valor de revenda. Promete apenas as regras publicadas: uma taxa fixa, um livro-razão equilibrado, cauções reembolsáveis onde indicado, cauções perdíveis onde indicado, e prazos que são cumpridos.

---

## 11. Apêndice de parâmetros

| Parâmetro | Valor |
|---|---|
| Paridade | 100 INK = 1 Pi |
| Taxa de saque | 0.01 Pi |
| Arredondamento | Para baixo em 0.01 INK; resto para o Excedente de Conciliação (`RCN-*`) |
| Quota do criador no desbloqueio | 90% |
| Comissão de convite | 1% do preço de desbloqueio, a partir da taxa da plataforma, revisão de 90 dias |
| Quota da plataforma | 9% líquido, 10% bruto |
| Intervalo da quota do tradutor | 10%–80% em passos de 1 ponto, fixado após o contrato |
| Gorjeta | 100% para o destinatário, disponível imediatamente |
| Bloqueio de receita | 90 dias |
| Caução de obra | 1.000 INK por obra, 90 dias, perdida em violação mesmo no meio do prazo |
| Depósito de candidatura à tradução | 200 INK, fila de 30 dias, reembolsável até uma sessão abrir |
| Depósito de revisão de avaliação | 2 INK por avaliador em vaga |
| Pool de avaliação | 200 + 2N INK para N avaliadores em vaga |
| Sessão de avaliação | 10 dias, anônima, até 12 avaliadores |
| Critérios de avaliação | Fidelidade, naturalidade, tratamento e tom, ausência de tradução automática (1–5 cada, peso igual) |
| Comentário de avaliação | Pelo menos 20 caracteres |
| Desvio do consenso | 1.25 pontos da mediana anula uma revisão |
| Piso de confiança do avaliador | 70 para votar; 90 para a ponderação de Nível 2 |
| Pesos de nível da avaliação | 1.000‰ / 1.500‰ |
| Censo do Centro de Denúncias | ≥ 20 certificados ACTIVE de moderador de idioma único por idioma |
| Fila de pendentes | nenhum depósito retido, sem expiração, tolerância de recarga de 14 dias na ativação |
| Depósito de denúncia de leitor | 20 INK |
| Motivos de denúncia | Política de conteúdo; direitos autorais (obras originais); fonte falsificada (obras com fonte web2 declarada); Outro com ≥ 8 caracteres escritos pelo denunciante |
| Denúncias para abrir um caso | 5 leitores distintos em 30 dias (após a ativação) |
| Aposta de voto de moderador | 5 INK |
| Vagas do conselho | floor(40% / 30% / 10% por nível); alternativa floor(60% do Nível 1) |
| Turno do conselho | 24 h por vaga, até 3 reatribuições, suspensão de 7 dias por falta (teto de 30 dias) |
| Conclusão antecipada | 100% dos votos das vagas ocupadas; alternativa ≥ 2/3 das vagas e ≥ 60% válidos |
| Funil de votos | ≥ 10 votos válidos em 48 h, uma prorrogação de 48 h, abaixo disso o caso é removido com reembolsos integrais |
| Impasse do conselho | suspenso, depósitos reembolsados, denunciável novamente após 30 dias |
| Empate | resolve-se como `NO_VIOLATION` |
| Pesos de nível do moderador | 1.000 / 1.250 / 1.500‰ (baseados em nível) |
| Divisão da violação | 20% denunciantes corretos, 80% moderadores corretos, de caução + recurso + depósitos perdidos + apostas perdidas |
| Recurso ganho | 100% dos depósitos de denunciantes e apostas perdidas aos votos corretos |
| Depósito e janela de recurso | 100 INK, 72 horas |
| Denúncia de tradução | sem depósito do leitor; resposta do tradutor em 72 h; ação do autor: advertir ou rescindir |
| Multiplicadores de stake | 1.0× / 1.5× / 2.0× / 3.0× a 60 / 90 / 180 dias; prazos de 1–180 dias |
| Boost Score | INK apostado × multiplicador |
| Certificado de moderador | um idioma por certificado; 12 perguntas; intervalo de 72 h |
| Idiomas da interface | 12 fixos, outros traduzidos por IA com recurso ao inglês |
| Formatos de conteúdo | `NOVEL`, `COMIC`; sem áudio |

---

## 12. Glossário

**INK** — a unidade de conta dentro da INKBAY, fixada em 100 INK por Pi, criada apenas por depósito e destruída apenas por saque.

**Pi** — a moeda externa usada para financiar depósitos de INK e para receber saques.

**Novel** — uma obra em formato de texto feita de blocos de texto ordenados.

**Comic** — uma obra ilustrada feita de imagens de página ordenadas com sobreposições de texto opcionais.

**Edição** — uma versão de idioma de uma obra. A edição original e cada edição traduzida têm capítulos, preços e licenças de leitura separados.

**Licença de leitura** — o direito registrado de uma conta ler um capítulo específico de uma edição específica.

**Caução** — INK retido pelo sistema em nome de um participante por um período e uma condição definidos, como a caução de obra de 1.000 INK ou o depósito de tradução de 200 INK.

**Balde** — uma região nomeada do saldo bloqueado, como `translation_90d`, `story_deposit_90d`, `review_stake` ou `stake_ink`.

**Censo** — a contagem de certificados ACTIVE de moderador de idioma único para um idioma; 20 é o portão no qual o Centro de Denúncias desse idioma pode abrir casos.

**Fila de pendentes** — o estágio de espera de denúncias válidas num idioma abaixo do censo: nenhum depósito cobrado, sem expiração, ativada pelo próximo evento qualificado.

**Conselho cego** — o painel de moderadores de um caso, constituído por nível sem revelar a composição, cada vaga vinculada a um turno de 24 horas.

**Turno ("My shift")** — a janela de votação de 24 horas de uma vaga do conselho; perder um turno reatribui a vaga e a suspende para agendamentos futuros.

**Divisão** — a repartição publicada da quota do criador de uma edição traduzida entre autor e tradutor.

**`split_unset`** — o estado que bloqueia o desbloqueio quando uma edição traduzida não tem contrato com divisão publicada.

**Recuperação** — a reversão de um pagamento liberado ou bloqueado após uma violação confirmada, incluindo reembolsos proporcionais quando o bloqueio já expirou.

**Excedente de Conciliação** — a conta que recebe os restos arredondados, marcada com um código de caso `RCN-` (`RCN-RV-` para sessões de avaliação).

**Nível de moderador** — o nível de confiabilidade de um moderador (Aprendiz, Confiável, Elite) conquistado pela precisão e pontualidade dos turnos; dimensiona as vagas do conselho e os pesos de recompensa.

**Nível de avaliador** — o nível equivalente nas sessões de avaliação de contratação, derivado da pontuação de confiança; pondera o pagamento (200 + 2N).

**Boost Score** — INK apostado multiplicado pelo multiplicador de prazo; apenas um sinal de ordenação.

**Avaliador nativo** — uma conta com certificado de idioma nativo mais certificado de avaliador para o mesmo idioma.

**Idioma fixo** — um dos doze idiomas de interface totalmente traduzidos: `en`, `vi`, `zh`, `ja`, `ko`, `es`, `fr`, `de`, `pt`, `ru`, `id`, `th`.

---

*Este documento é a versão 2.0. Cada alteração de taxa, caução, prazo, limiar ou alocação é publicada como uma nova versão, com a data de entrada em vigor e os tipos de transação do livro-razão que afeta.*
