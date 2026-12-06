-- seed.sql
-- Dados iniciais (quizzes seed) para Mapara Quiz
-- Execute no Supabase SQL Editor APÓS 001_initial_schema.sql
-- NOTA: Execute como service_role ou usuário autenticado com role admin

-- ============================================================
-- QUIZ 1: Brasil de ponta a ponta (Geografia)
-- ============================================================

INSERT INTO quizzes (id, title, description, emoji, category, source, questions, author_id)
VALUES (
    'geo-brasil',
    'Brasil de ponta a ponta',
    'Geografia do Brasil sem pegadinha.',
    '🗺️',
    'Geografia',
    'seed',
    '[
        {
            "id": "q1",
            "text": "Qual é a capital do estado do Acre?",
            "emoji": "🏛️",
            "answers": [
                {"text": "Porto Velho", "emoji": ""},
                {"text": "Rio Branco", "emoji": ""},
                {"text": "Boa Vista", "emoji": ""},
                {"text": "Macapá", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "Rio Branco foi fundada em 1888 com o objetivo de fixar a população na região e substituir o antigo povoado.",
            "time": 25
        },
        {
            "id": "q2",
            "text": "O Rio Amazonas nasce da confluência de quais rios?",
            "emoji": "🌊",
            "answers": [
                {"text": "Tapajós e Xingu", "emoji": ""},
                {"text": "Negro e Madeira", "emoji": ""},
                {"text": "Purus e Javari", "emoji": ""},
                {"text": "Juruá e Acre", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "O Amazonas se forma na confluência do Rio Negro (à esquerda) com o Rio Madeira (à direita), em Manaus.",
            "time": 25
        },
        {
            "id": "q3",
            "text": "Qual estado brasileiro é conhecido como \"Terra da Garoa\"?",
            "emoji": "⛏️",
            "answers": [
                {"text": "São Paulo", "emoji": ""},
                {"text": "Paraná", "emoji": ""},
                {"text": "Minas Gerais", "emoji": ""},
                {"text": "Bahia", "emoji": ""}
            ],
            "correct": [2],
            "explanation": "A expressão vem das lavouras de ouro no século XVIII — de uma família que trocava ferramentas de ferro por pepitas de ouro.",
            "time": 25
        },
        {
            "id": "q4",
            "text": "Qual é a capital do estado mais populoso do Brasil?",
            "emoji": "🏙️",
            "answers": [
                {"text": "Rio de Janeiro", "emoji": ""},
                {"text": "São Paulo", "emoji": ""},
                {"text": "Salvador", "emoji": ""},
                {"text": "Fortaleza", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "São Paulo concentra cerca de 44 milhões de habitantes e é a maior cidade da América do Sul.",
            "time": 25
        },
        {
            "id": "q5",
            "text": "Qual país da América do Sul faz fronteira com todos os outros países do continente?",
            "emoji": "🌎",
            "answers": [
                {"text": "Brasil", "emoji": ""},
                {"text": "Chile", "emoji": ""},
                {"text": "Argentina", "emoji": ""},
                {"text": "Uruguai", "emoji": ""}
            ],
            "correct": [2],
            "explanation": "A Argentina faz fronteira com Bolívia, Brasil, Chile, Paraguai e Uruguai — todos os seus vizinhos.",
            "time": 25
        },
        {
            "id": "q6",
            "text": "Qual ilha brasileira é um Parque Nacional com reconhecimento da UNESCO?",
            "emoji": "🏝️",
            "answers": [
                {"text": "Ilha Grande", "emoji": ""},
                {"text": "Fernando de Noronha", "emoji": ""},
                {"text": "Ilha do Mel", "emoji": ""},
                {"text": "Ilha de Marajó", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "Fernando de Noronha é uma reserva e um santuário marinho, com golfinhos, tartarugas-marinhas e águas cristalinas.",
            "time": 25
        }
    ]'::JSONB,
    NULL
) ON CONFLICT (id) DO NOTHING;

-- ============================================================
-- QUIZ 2: Ciência ASAP (Ciências)
-- ============================================================

INSERT INTO quizzes (id, title, description, emoji, category, source, questions, author_id)
VALUES (
    'ciencia-asap',
    'Ciência ASAP',
    'O que você lembra de escola — sem colar na prova.',
    '🧪',
    'Ciências',
    'seed',
    '[
        {
            "id": "q1",
            "text": "Quantos ossos tem o esqueleto de um adulto saudável?",
            "emoji": "🦴",
            "answers": [
                {"text": "206", "emoji": ""},
                {"text": "186", "emoji": ""},
                {"text": "246", "emoji": ""},
                {"text": "300", "emoji": ""}
            ],
            "correct": [0],
            "explanation": "São 206 ossos: 80 pares de ossos, mais esterno, ímpar e mandíbula.",
            "time": 25
        },
        {
            "id": "q2",
            "text": "Qual é o planeta mais quente do Sistema Solar?",
            "emoji": "🪐",
            "answers": [
                {"text": "Marte", "emoji": ""},
                {"text": "Terra", "emoji": ""},
                {"text": "Vênus", "emoji": ""},
                {"text": "Mercúrio", "emoji": ""}
            ],
            "correct": [2],
            "explanation": "Vênus é o mais quente por causa do efeito estufa extremo — Mercúrio é o mais próximo do Sol, mas não perde calor.",
            "time": 25
        },
        {
            "id": "q3",
            "text": "Qual gás as plantas absorvem para fazer fotossíntese?",
            "emoji": "🌿",
            "answers": [
                {"text": "Oxigênio", "emoji": ""},
                {"text": "Gás carbônico", "emoji": ""},
                {"text": "Nitrogênio", "emoji": ""},
                {"text": "Hidrogênio", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "A planta usa CO₂, água e luz para produzir glicose, liberando oxigênio — o contrário do que a gente respira.",
            "time": 25
        },
        {
            "id": "q4",
            "text": "No topo do Himalaia, a água ferve a...",
            "emoji": "🏔️",
            "answers": [
                {"text": "100 °C, como no nível do mar", "emoji": ""},
                {"text": "Abaixo de 100 °C", "emoji": ""},
                {"text": "Acima de 100 °C", "emoji": ""},
                {"text": "Exatamente 0 °C", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "A pressão atmosférica é menor, então a água ferve antes dos 100 °C — por isso o arroz não cozinha na altitude.",
            "time": 25
        },
        {
            "id": "q5",
            "text": "Quantos cromossomos tem uma célula somática humana?",
            "emoji": "🧬",
            "answers": [
                {"text": "23", "emoji": ""},
                {"text": "46", "emoji": ""},
                {"text": "48", "emoji": ""},
                {"text": "44", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "São 46 cromossomos: 23 herdados da mãe e 23 do pai. As células sexuais têm 23.",
            "time": 25
        },
        {
            "id": "q6",
            "text": "Qual é o pH aproximado do sangue humano?",
            "emoji": "🩸",
            "answers": [
                {"text": "6,5", "emoji": ""},
                {"text": "5,0", "emoji": ""},
                {"text": "7,4", "emoji": ""},
                {"text": "9,2", "emoji": ""}
            ],
            "correct": [2],
            "explanation": "O sangue é levemente alcalino: pH entre 7,35 e 7,45, sob controle estrito do corpo.",
            "time": 25
        }
    ]'::JSONB,
    NULL
) ON CONFLICT (id) DO NOTHING;

-- ============================================================
-- QUIZ 3: Brasil na Copa (Esportes)
-- ============================================================

INSERT INTO quizzes (id, title, description, emoji, category, source, questions, author_id)
VALUES (
    'copa-brasil',
    'Brasil na Copa',
    'Do Maracanazo ao triunfo em 2002.',
    '⚽',
    'Esportes',
    'seed',
    '[
        {
            "id": "q1",
            "text": "Em que ano o Brasil conquistou seu primeiro título de Copa do Mundo?",
            "emoji": "🏆",
            "answers": [
                {"text": "1938", "emoji": ""},
                {"text": "1958", "emoji": ""},
                {"text": "1962", "emoji": ""},
                {"text": "1970", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "Suécia de 1958, com um time de meninos — Pelé, Garrincha, Vavá, Zito, Didi — que inaugurou a era Yellow.",
            "time": 25
        },
        {
            "id": "q2",
            "text": "O \"Maracanazo\" aconteceu em qual Copa?",
            "emoji": "😱",
            "answers": [
                {"text": "1950", "emoji": ""},
                {"text": "1938", "emoji": ""},
                {"text": "1966", "emoji": ""},
                {"text": "1994", "emoji": ""}
            ],
            "correct": [0],
            "explanation": "Uruguai venceu o Brasil por 2 a 1 no Estádio do Maracanã, no dia 16 de julho de 1950.",
            "time": 25
        },
        {
            "id": "q3",
            "text": "Quem foi a camisa 10 da seleção campeã de 1970?",
            "emoji": "👑",
            "answers": [
                {"text": "Zico", "emoji": ""},
                {"text": "Garrincha", "emoji": ""},
                {"text": "Pelé", "emoji": ""},
                {"text": "Rivellino", "emoji": ""}
            ],
            "correct": [2],
            "explanation": "O time de 1970 é considerado pela FIFA a melhor seleção de todos os tempos — e Pelé era o maestro.",
            "time": 25
        },
        {
            "id": "q4",
            "text": "Quantas Copas do Mundo o Brasil já venceu?",
            "emoji": "🌟",
            "answers": [
                {"text": "3", "emoji": ""},
                {"text": "5", "emoji": ""},
                {"text": "2", "emoji": ""},
                {"text": "4", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "São 5 títulos: 1958, 1962, 1970, 1994 e 2002. A Argentina tem 3.",
            "time": 25
        },
        {
            "id": "q5",
            "text": "Como foi o placar da final de 2002 contra a Alemanha?",
            "emoji": "🥅",
            "answers": [
                {"text": "1 a 0", "emoji": ""},
                {"text": "2 a 0", "emoji": ""},
                {"text": "0 a 1", "emoji": ""},
                {"text": "3 a 2", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "Ronaldo marcou os dois gols da final no Yokohama: 2 a 0, e o pentacampeonato.",
            "time": 25
        },
        {
            "id": "q6",
            "text": "Qual país sediou a Copa do Mundo de 2014?",
            "emoji": "🏟️",
            "answers": [
                {"text": "França", "emoji": ""},
                {"text": "Brasil", "emoji": ""},
                {"text": "Alemanha", "emoji": ""},
                {"text": "Itália", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "Foi a segunda vez que o Brasil sediou a Copa — a primeira em 1950.",
            "time": 25
        }
    ]'::JSONB,
    NULL
) ON CONFLICT (id) DO NOTHING;

-- ============================================================
-- QUIZ 4: Mundo Digital (Tecnologia)
-- ============================================================

INSERT INTO quizzes (id, title, description, emoji, category, source, questions, author_id)
VALUES (
    'mundo-digital',
    'Mundo Digital',
    'Internet, código e segurança em linguagem simples.',
    '💾',
    'Tecnologia',
    'seed',
    '[
        {
            "id": "q1",
            "text": "O que significa HTML?",
            "emoji": "📄",
            "answers": [
                {"text": "High Transfer Machine Language", "emoji": ""},
                {"text": "Home Tool Markup Language", "emoji": ""},
                {"text": "HyperText Markup Language", "emoji": ""},
                {"text": "Hyperlink Text Mode Language", "emoji": ""}
            ],
            "correct": [2],
            "explanation": "A linguagem de marcação que descreve a estrutura de uma página: títulos, parágrafos, imagens e links.",
            "time": 25
        },
        {
            "id": "q2",
            "text": "Quem é creditado como inventor da World Wide Web?",
            "emoji": "🕸️",
            "answers": [
                {"text": "Alan Turing", "emoji": ""},
                {"text": "Vint Cerf", "emoji": ""},
                {"text": "Tim Berners-Lee", "emoji": ""},
                {"text": "Steve Jobs", "emoji": ""}
            ],
            "correct": [2],
            "explanation": "Tim Berners-Lee criou a Web no CERN, em 1989, para facilitar a troca de documentos entre physicists.",
            "time": 25
        },
        {
            "id": "q3",
            "text": "Quantos bits formam um byte?",
            "emoji": "🔢",
            "answers": [
                {"text": "4", "emoji": ""},
                {"text": "8", "emoji": ""},
                {"text": "16", "emoji": ""},
                {"text": "32", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "Um byte tem 8 bits e representa valores de 0 a 255 — a base de quase tudo em computação.",
            "time": 25
        },
        {
            "id": "q4",
            "text": "O que é \"phishing\"?",
            "emoji": "🎣",
            "answers": [
                {"text": "Uma técnica de compressão de arquivos", "emoji": ""},
                {"text": "Um formato de imagem leve", "emoji": ""},
                {"text": "Um golpe que falsifica páginas para roubar dados", "emoji": ""},
                {"text": "Um tipo de firewall corporativo", "emoji": ""}
            ],
            "correct": [2],
            "explanation": "O nome vem de \"fishing\" (pescar) — o bandido \"pesca\" credenciais com e-mails e páginas falsas.",
            "time": 25
        },
        {
            "id": "q5",
            "text": "O que a sigla API significa?",
            "emoji": "🔌",
            "answers": [
                {"text": "Interface de Programação de Aplicativos", "emoji": ""},
                {"text": "Aplicativo de Página Inicial", "emoji": ""},
                {"text": "Protocolo de Arquivos Internet", "emoji": ""},
                {"text": "Advanced Process Interface", "emoji": ""}
            ],
            "correct": [0],
            "explanation": "É o contrato que permite dois programas conversarem — é o que faz o botão \"Entrar com Google\" funcionar.",
            "time": 25
        },
        {
            "id": "q6",
            "text": "Em que ano o primeiro iPhone foi lançado?",
            "emoji": "📱",
            "answers": [
                {"text": "2005", "emoji": ""},
                {"text": "2007", "emoji": ""},
                {"text": "2009", "emoji": ""},
                {"text": "2011", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "29 de junho de 2007 — e mudou o desenho do telefone para sempre.",
            "time": 25
        }
    ]'::JSONB,
    NULL
) ON CONFLICT (id) DO NOTHING;

-- ============================================================
-- QUIZ 5: Som & Tela (Cultura)
-- ============================================================

INSERT INTO quizzes (id, title, description, emoji, category, source, questions, author_id)
VALUES (
    'som-e-tela',
    'Som & Tela',
    'Cultura pop para fechar a noite.',
    '🎬',
    'Cultura',
    'seed',
    '[
        {
            "id": "q1",
            "text": "Qual banda lançou \"Bohemian Rhapsody\"?",
            "emoji": "🎸",
            "answers": [
                {"text": "Queen", "emoji": ""},
                {"text": "Led Zeppelin", "emoji": ""},
                {"text": "Pink Floyd", "emoji": ""},
                {"text": "The Beatles", "emoji": ""}
            ],
            "correct": [0],
            "explanation": "Freddie Mercury e companhia, 1975 — a faixa mais tocada do rádio por décadas.",
            "time": 25
        },
        {
            "id": "q2",
            "text": "Quem escreveu a saga de Harry Potter?",
            "emoji": "🧙",
            "answers": [
                {"text": "Cassandra Clare", "emoji": ""},
                {"text": "J. K. Rowling", "emoji": ""},
                {"text": "Suzanne Collins", "emoji": ""},
                {"text": "C. S. Lewis", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "J. K. Rowling começou a saga no trem de volta a Londres, em 1990.",
            "time": 25
        },
        {
            "id": "q3",
            "text": "Em qual série aparece a cidade de Hawkins?",
            "emoji": "📺",
            "answers": [
                {"text": "The OA", "emoji": ""},
                {"text": "Dark", "emoji": ""},
                {"text": "Stranger Things", "emoji": ""},
                {"text": "Westworld", "emoji": ""}
            ],
            "correct": [2],
            "explanation": "A cidade de Hawkins, Indiana, é o cenário central da série de 2016.",
            "time": 25
        },
        {
            "id": "q4",
            "text": "Qual filme venceu o Oscar de melhor filme em 2019?",
            "emoji": "🎞️",
            "answers": [
                {"text": "1917", "emoji": ""},
                {"text": "Parasita", "emoji": ""},
                {"text": "Joker", "emoji": ""},
                {"text": "Green Book", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "Bong Joon-ho levou o prêmio — o primeiro filme não em inglês a ganhar a categoria.",
            "time": 25
        },
        {
            "id": "q5",
            "text": "Qual é o jogo mais vendido da história?",
            "emoji": "🧱",
            "answers": [
                {"text": "Tetris", "emoji": ""},
                {"text": "Minecraft", "emoji": ""},
                {"text": "GTA V", "emoji": ""},
                {"text": "Roblox", "emoji": ""}
            ],
            "correct": [1],
            "explanation": "Minecraft passou de 300 milhões de cópias vendidas em todo o mundo.",
            "time": 25
        },
        {
            "id": "q6",
            "text": "Quem canta \"Evidências\"?",
            "emoji": "🎤",
            "answers": [
                {"text": "Chitãozinho e Xororó", "emoji": ""},
                {"text": "Os Paralamas do Sucesso", "emoji": ""},
                {"text": "Mamonas Assassinas", "emoji": ""},
                {"text": "Arlindo Cruz", "emoji": ""}
            ],
            "correct": [0],
            "explanation": "A dupla sertaneja gravou a canção em 1996, dentro do álbum \"Vendas E Ofertas\".",
            "time": 25
        }
    ]'::JSONB,
    NULL
) ON CONFLICT (id) DO NOTHING;