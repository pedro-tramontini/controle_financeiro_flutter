# Controle Financeiro Pessoal

## 1. Problema, público-alvo e objetivo

Muitas pessoas não sabem para onde vai o próprio dinheiro: os gastos ficam
espalhados entre extratos, anotações e memória, e contas acabam sendo pagas
com atraso.

- **Público-alvo:** pessoas que desejam organizar as finanças pessoais sem
  depender de planilhas ou de serviços on-line.
- **Objetivo:** oferecer um aplicativo simples para registrar receitas e
  despesas, organizá-las por categorias, acompanhar o saldo e receber
  lembretes de contas a pagar, com todos os dados guardados no próprio aparelho.

## 2. Integrantes

- Pedro Tramontini

## 3. Funcionalidades

- **Resumo na tela inicial:** saldo, total de receitas e de despesas, e as
  últimas transações.
- **CRUD de transações:** cadastrar, listar, ver detalhes, editar e excluir
  (com confirmação).
- **Pesquisa e filtros:** pesquisa por descrição ou observação, filtro por
  tipo, categoria e período, e ordenação por data ou valor (crescente ou
  decrescente). A lista mostra a quantidade e o saldo do resultado filtrado.
- **Validações:** descrição obrigatória (2 a 60 caracteres), valor numérico
  maior que zero (aceita `1.234,50` e `12.5`), data válida e categoria
  obrigatória.
- **CRUD de categorias:** separadas em receitas e despesas, com cor. Não
  permite nome repetido no mesmo tipo nem excluir uma categoria em uso.
- **Lembretes com notificações locais** (recurso adicional, ver seção 10).
- **Estados de tela:** carregamento, erro com "Tentar novamente", lista vazia
  e "nenhum resultado" ao filtrar. Os botões ficam bloqueados durante o
  salvamento para evitar envio duplicado.

## 4. Tecnologias e pacotes

| Pacote | Versão | Uso |
|---|---|---|
| Flutter / Dart | 3.50.2 / 3.14.2 | Framework e linguagem |
| `shared_preferences` | 2.5.6 | Persistência local (alternativa A) |
| `intl` + `flutter_localizations` | 0.20.3 | Moeda, datas e componentes em pt-BR |
| `flutter_local_notifications` | 17.2.4 | Notificações locais agendadas |
| `timezone` | 0.9.4 | Agendamento com fuso horário (`America/Sao_Paulo`) |
| `flutter_test` | SDK | Testes unitários dos serviços |

## 5. Estrutura do projeto

```
lib/
├── main.dart                     # Inicialização (locale pt-BR e notificações)
├── models/                       # Classes de dados
│   ├── transacao.dart            # Transacao + enum TipoTransacao
│   ├── categoria.dart
│   └── lembrete.dart
├── services/                     # Toda a lógica de dados
│   ├── armazenamento_service.dart  # Leitura/gravação JSON no shared_preferences
│   ├── transacao_service.dart      # CRUD, filtros, pesquisa, ordenação e resumo
│   ├── categoria_service.dart      # CRUD e regras de categoria
│   ├── lembrete_service.dart       # CRUD de lembretes + agendamento
│   └── notificacao_service.dart    # Único arquivo que usa o plugin de notificações
├── screens/                      # Telas (só chamam serviços)
│   ├── home_screen.dart
│   ├── lista_transacoes_screen.dart
│   ├── formulario_transacao_screen.dart
│   ├── detalhes_transacao_screen.dart
│   ├── categorias_screen.dart
│   └── lembretes_screen.dart
├── widgets/                      # Componentes reutilizáveis (sem acesso a serviços)
│   ├── resumo_card.dart
│   ├── transacao_tile.dart
│   ├── campo_texto_validado.dart
│   ├── filtro_barra.dart
│   ├── estado_vazio.dart
│   └── dialogo_confirmacao.dart
└── utils/                        # Constantes, formatação, validação e mensagens
test/
└── servicos_test.dart            # Testes de validadores e serviços
docs/
├── fluxo-telas.png
└── imagens/                      # Prints das telas
```

A dependência segue um só sentido: `screens` → `services` → `models`. Os
widgets recebem dados e callbacks por parâmetro.

## 6. Versão do Flutter, plataforma e execução

- **Flutter:** 3.50.2 (canal stable), **Dart:** 3.14.2.
- **Plataforma:** **Android** (API 24 ou superior). As notificações não
  funcionam no Flutter Web; no navegador o app abre em *modo simulação*
  (ver seção 11).

```bash
git clone <url-do-repositorio>
cd controle_financeiro
flutter pub get
flutter test              # testes dos serviços
flutter run               # com um emulador ou aparelho Android conectado
```

Para gerar o APK: `flutter build apk --release`
(arquivo em `build/app/outputs/flutter-apk/app-release.apk`).

## 7. Alternativa A: persistência local

O app usa o `shared_preferences`, que grava pares chave/valor no
armazenamento do aparelho (no Android, um arquivo XML privado do app). Cada
lista é convertida para JSON e salva em uma chave:

| Chave | Conteúdo |
|---|---|
| `transacoes` | Lista de transações (`id`, `descricao`, `valor`, `data`, `tipo`, `categoriaId`, `observacao`) |
| `categorias` | Lista de categorias (`id`, `nome`, `tipo`, `cor`) |
| `lembretes` | Lista de lembretes (`id`, `titulo`, `dataHora`, `notificacaoId`, `transacaoId`, `ativo`) |

Funcionamento:

1. `ArmazenamentoService` é a camada bruta: lê e grava listas de mapas em JSON
   e lança erro se os dados estiverem corrompidos ou se a gravação falhar.
2. Cada serviço (`TransacaoService`, `CategoriaService`, `LembreteService`)
   converte os mapas em modelos (`fromMap`/`toMap`) e aplica as regras de
   negócio antes de gravar.
3. Na primeira execução, `CategoriaService` cria 8 categorias padrão.
4. Os dados continuam salvos ao fechar e reabrir o app.

## 8. Prints

| Tela inicial | Lista de transações | Formulário |
|:---:|:---:|:---:|
| ![Tela inicial](docs/imagens/tela-inicial.png) | ![Lista de transações](docs/imagens/lista-transacoes.png) | ![Formulário de transação](docs/imagens/formulario-transacao.png) |

| Detalhes | Categorias | Lembretes |
|:---:|:---:|:---:|
| ![Detalhes da transação](docs/imagens/detalhes-transacao.png) | ![Categorias](docs/imagens/categorias.png) | ![Lembretes](docs/imagens/lembretes.png) |

## 9. Diagrama de fluxo

![Fluxo de telas](docs/fluxo-telas.png)

## 10. Recurso adicional: notificações locais e lembretes

**Finalidade:** lembrar o usuário de contas a pagar ou de registrar os
gastos, mesmo com o app fechado.

**Funcionamento:**

- Na tela **Lembretes** o usuário cria um lembrete com título, data, hora e,
  opcionalmente, uma transação vinculada. O formulário só aceita data e hora
  futuras.
- `LembreteService` salva o lembrete e pede ao `NotificacaoService` para
  agendar a notificação com `zonedSchedule` (fuso `America/Sao_Paulo`). Cada
  lembrete tem um `notificacaoId` inteiro único.
- **Regras:** criar ou ativar agenda; editar reagenda; desativar (`Switch`) ou
  excluir cancela. Um lembrete com data passada é salvo, mas não é agendado, e
  a tela avisa. Se o agendamento falhar, nada é salvo e o erro aparece na tela.
- O app pede a permissão de notificações (Android 13+) ao abrir a tela.
  Notificações agendadas são restauradas após reiniciar o aparelho
  (`ScheduledNotificationBootReceiver`).
- Configuração Android: permissões `POST_NOTIFICATIONS`,
  `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM` (Android 12) e
  `USE_EXACT_ALARM` (Android 13+) no `AndroidManifest.xml`, e
  `coreLibraryDesugaring` no `android/app/build.gradle.kts`.

**Modo de teste:**

1. Abra **Lembretes** e toque em **Testar notificação agora**: a notificação
   aparece na hora.
2. Toque em **+**: o formulário já sugere um horário 2 minutos à frente.
   Salve, feche o app e aguarde a notificação.
3. Desative o `Switch` (ou exclua o lembrete) antes do horário para confirmar
   que a notificação é cancelada.

**Referências:**

- [flutter_local_notifications (pub.dev)](https://pub.dev/packages/flutter_local_notifications)
- [timezone (pub.dev)](https://pub.dev/packages/timezone)
- [Android: agendar alarmes exatos](https://developer.android.com/about/versions/14/changes/schedule-exact-alarms)
- [Android: permissão de notificações](https://developer.android.com/develop/ui/views/notifications/notification-permission)

## 11. Limitações conhecidas

- **Sem sincronização:** os dados ficam só no aparelho, sem conta nem nuvem.
- **Sem backup:** desinstalar o app ou limpar os dados apaga tudo.
- **Notificações só no Android:** no Flutter Web (e no desktop) o app roda em
  *modo simulação*: os lembretes são salvos, mas nada é agendado, e a tela
  mostra um aviso.
- **Dados não criptografados:** o `shared_preferences` grava em texto puro.
  Não é adequado para dados sensíveis.
- **Alarme exato:** a permissão `USE_EXACT_ALARM` atende a este projeto, mas
  a Google Play restringe o uso a apps de alarme ou agenda. Sem permissão de
  alarme exato, o app agenda em modo inexato e o Android pode atrasar a
  notificação em alguns minutos.
- **Moeda única:** valores sempre em reais (R$).

## 12. Vídeo de apresentação

🎥 [Assista no YouTube](COLOQUE_AQUI_O_LINK_DO_VIDEO)
