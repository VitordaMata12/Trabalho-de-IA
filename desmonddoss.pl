% Agente Desmond Doss - Problema de Estados (Prolog)
% 
% Autores: Vitor Rodrigues da Mata, Washington Caetano, Vinícius Yuya Massuda
% Universidade Federal de São Carlos - Departamento de Computação
% Disciplina: Inteligência Artificial - Turma B
% Professor: Murilo Naldi


% Dimensão do campo (8x8)
campo(8,8).

% Objetos fixos
tendas_medicas([pos(0,7), pos(7,7)]).
estacoes_recarga([pos(1,5), pos(5,1)]).
soldados_inimigos([pos(3,2), pos(3,3), pos(3,4), pos(6,1), pos(1,7)]).
tanques([pos(4,6), pos(4,7), pos(5,6), pos(5,7)]).
bombas_armadas([pos(1,2), pos(2,2), pos(7,3), pos(6,0)]).


% DEFINIÇÃO DE ESTADO E CUSTO 


% Fatores de custo de energia por unidade de peso.
% CustoPegar = 0.04% da energia atual * peso
% CustoMover = 0.00075% da energia atual * peso
fator_custo_pegar(0.0004).
fator_custo_mover(0.00075).

% Estado inicial 
% Estrutura: ferido(Posicao, Peso)
% Carregando: 'false' ou 'carregando(Peso)'
estado_inicial(estado(pos(0,0), 100, false,
    [ferido(pos(2,1), 80),  % Leve
     ferido(pos(4,4), 100),  % Médio
     ferido(pos(7,6), 120)   % Pesado
    ])).

% Estado final: nenhum ferido restante e não carregando
estado_final(estado(_, _, false, [])).


% MOVIMENTAÇÃO E REGRAS DE AMBIENTE


% Direções possíveis
direction_move(norte, pos(X,Y), pos(X, Y1)) :- Y1 is Y + 1.
direction_move(sul,   pos(X,Y), pos(X, Y1)) :- Y1 is Y - 1.
direction_move(leste, pos(X,Y), pos(X1, Y)) :- X1 is X + 1.
direction_move(oeste, pos(X,Y), pos(X1, Y)) :- X1 is X - 1.

% Posições válidas dentro do campo
posicao_valida(pos(X,Y)) :-
    campo(L,A),
    X >= 0, X < L,
    Y >= 0, Y < A.

% Posições bloqueadas (não atravessáveis)
posicao_bloqueada(Pos) :-
    soldados_inimigos(I), member(Pos, I);
    tanques(T), member(Pos, T);
    bombas_armadas(B), member(Pos, B).

% AÇÕES DO AGENTE

acoes_possiveis([mover(norte), mover(sul), mover(leste), mover(oeste),
                 pegar_ferido, entregar_ferido, recarregar]).

% MOVER (SEM CARGA) 
% Custo de 2.5% da energia atual (custo base)
executa_acao(mover(D),
             estado(Pos, E, false, F),            % Estado (Não carregando)
             estado(NovaPos, E2, false, F),      % Novo Estado
             MoveCost) :-                         % Custo
    direction_move(D, Pos, NovaPos),
    posicao_valida(NovaPos),
    \+ posicao_bloqueada(NovaPos),
    E > 0,
    MoveCost is ceiling(E * 0.025), % Custo base (2.5%)
    E2 is E - MoveCost,
    E2 > 0.

% MOVER (COM CARGA) 
% Custo de 2.5% BASE + Custo ADICIONAL proporcional ao Peso
executa_acao(mover(D),
             estado(Pos, E, carregando(Peso), F),       % Estado (Carregando)
             estado(NovaPos, E2, carregando(Peso), F),  % Novo Estado
             MoveCost) :-                               % Custo
    direction_move(D, Pos, NovaPos),
    posicao_valida(NovaPos),
    \+ posicao_bloqueada(NovaPos),
    E > 0,
    fator_custo_mover(Fator),       % Pega o fator de custo (ex: 0.002)
    CustoBase is ceiling(E * 0.025), % Custo base (2.5%)
    CustoPeso is ceiling(E * (Peso * Fator)), % Custo ADICIONAL pelo peso
    MoveCost is CustoBase + CustoPeso,
    E2 is E - MoveCost,
    E2 > 0.

% PEGAR FERIDO
% Custo de 5% BASE + Custo ADICIONAL proporcional ao Peso
executa_acao(pegar_ferido,
             estado(Pos, E, false, F),                % Estado atual (não carregando)
             estado(Pos, E2, carregando(Peso), NF),   % Novo estado (carregando)
             PickupCost) :-                           % Custo
    % Encontra e remove o ferido na posicao atual
    % 'select' unifica Peso e NF (Nova Lista de Feridos)
    select(ferido(Pos, Peso), F, NF),
    fator_custo_pegar(Fator),       % Pega o fator de custo (ex: 0.001)
    CustoBase is ceiling(E * 0.05), % Custo base (5%)
    CustoPeso is ceiling(E * (Peso * Fator)), % Custo ADICIONAL pelo peso
    PickupCost is CustoBase + CustoPeso,
    E2 is E - PickupCost,
    E2 > 0.

% ENTREGAR FERIDO
% Custo 0. 
executa_acao(entregar_ferido,
             estado(Pos, E, carregando(_Peso), F), % Estado atual (ignora o peso)
             estado(Pos, E, false, F),            % Novo estado
             0) :-                                % Custo
    tendas_medicas(T), member(Pos, T).

% RECARREGAR 
% Custo 0. Preserva o estado de Carga.
executa_acao(recarregar,
             estado(Pos, _, C, F),   % C pode ser 'false' ou 'carregando(Peso)'
             estado(Pos, 100, C, F), % Bateria 100, C é mantido
             0) :-                   % Custo 0
    estacoes_recarga(R), member(Pos, R).



% FALHAS E SUCESSORES

%Um estado falha se a bateria do agente for menor ou igual a zero ou se a posição estiver bloqueada
falha(estado(Pos,E,_,_)) :-
    E =< 0;
    posicao_bloqueada(Pos).

%Um estado sucessor é bem sucedido se a ação A for membro da lista de ações possiveis, nao ocorrer
% falha no próximo estado e o estado atual ser diferente do próximo estado.
sucessor_com_custo(Estado, ProxEstado, CustoAcao) :-
    acoes_possiveis(Acoes),
    member(A, Acoes),
    executa_acao(A, Estado, ProxEstado, CustoAcao),
    \+ falha(ProxEstado),
    Estado \= ProxEstado.



% PREDICADO PARA  IGNORAR BATERIA

%A energia não faz parte da identidade lógica de um estado, é um custo acumulado que já é contabilizado separadamente.
%Evita  que o agente entre em loops (por exemplo, andar entre duas células) até a bateria acabar.
%Impede que a UCS reexpanda estados equivalentes (mesma posição, mesmo contexto), independente da energia restante.
get_nucleo(estado(Pos, _, C, F), nucleo(Pos, C, F)).


% BUSCA DE CUSTO UNIFORME (UCS) - Busca em largura ponderada


buscar_ucs(EstadoInicial, CaminhoFinal) :-
    
    
    Fronteira = [0 - [EstadoInicial]],                 % Formato: CustoAcumulado - [Caminho]
    Visitados = [],                                    % Lista de núcleos já expandidos
    ucs_loop(Fronteira, Visitados, CaminhoInvertido),
    
    % Inverte o caminho para a ordem correta
    reverse(CaminhoInvertido, CaminhoFinal).

% CASO BASE: primeiro item da fronteira (o de menor custo) é um estado final.
ucs_loop([Custo - [EstadoAtual | RestoCaminho] | _], _, CaminhoFinal) :-
    estado_final(EstadoAtual), !,
    write('Custo total de energia (gasto): '), write(Custo), nl,
    CaminhoFinal = [EstadoAtual | RestoCaminho].

%CASO BASE: FALHA: a fronteira está vazia e não encontramos solução.
ucs_loop([], _, _) :- !, fail.

% PASSO RECURSIVO (NÓ JÁ VISITADO): se o núcleo do estado de menor custo na fronteira já foi expandido,
% nós o ignoramos e continuamos a busca com o resto da fronteira.
ucs_loop([_ - [EstadoAtual | _] | OutrasFronteiras], Visitados, Solucao) :-
    get_nucleo(EstadoAtual, NucleoAtual),
    member(NucleoAtual, Visitados), !,
    ucs_loop(OutrasFronteiras, Visitados, Solucao).

% PASSO RECURSIVO (EXPANDIR NÓ): pegamos o estado de menor custo, o expandimos, e adicionamos
% seus sucessores de volta na fronteira.
ucs_loop([CustoAtual - [EstadoAtual | RestoCaminho] | OutrasFronteiras], Visitados, Solucao) :-
    get_nucleo(EstadoAtual, NucleoAtual),
    
    % Encontra todos os sucessores
    findall(
        (ProxCusto - [ProxEstado, EstadoAtual | RestoCaminho]),
        (
            sucessor_com_custo(EstadoAtual, ProxEstado, CustoAcao),
            ProxCusto is CustoAtual + CustoAcao
        ),
        NovosCaminhos
    ),
    

    % Adiciona os novos caminhos encontrados na fronteira
    append(NovosCaminhos, OutrasFronteiras, FronteiraParaOrdenar),
    
    % Ordena a fronteira para que o menor custo fique no início
    keysort(FronteiraParaOrdenar, NovaFronteira),
    
    % Continua a busca, adicionando o núcleo atual à lista de Visitados
    ucs_loop(NovaFronteira, [NucleoAtual | Visitados], Solucao).


% EXECUÇÃO E IMPRESSÃO


% PREDICADO PRINCIPAL 
iniciar :-
    estado_inicial(E0),
    
    ( buscar_ucs(E0, CaminhoFinal) ->
        nl, write('=== CAMINHO DE CUSTO UNIFORME ENCONTRADO ==='), nl,
        imprimir_caminho(CaminhoFinal)
    ; write('Nenhum caminho encontrado.'), nl ).


imprimir_caminho([]).
imprimir_caminho([H|T]) :-
    write(H), nl,
    imprimir_caminho(T).

