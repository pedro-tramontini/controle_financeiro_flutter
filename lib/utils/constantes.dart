import 'package:flutter/material.dart';

class Constantes {
  Constantes._();

  static const String chaveTransacoes = 'transacoes';
  static const String chaveCategorias = 'categorias';
  static const String chaveLembretes = 'lembretes';

  static const String canalNotificacaoId = 'lembretes_financeiros';
  static const String canalNotificacaoNome = 'Lembretes financeiros';
  static const String canalNotificacaoDescricao =
      'Lembretes de contas a pagar e de registro de gastos';

  /// Id fixo da notificação do botão "Testar notificação agora".
  static const int idNotificacaoTeste = 0;
  static const String fusoHorarioPadrao = 'America/Sao_Paulo';

  static const String nomeApp = 'Controle Financeiro';
  static const Color corPrimaria = Color(0xFF00695C);
  static const Color corReceita = Color(0xFF2E7D32);
  static const Color corDespesa = Color(0xFFC62828);

  static const double espacamentoPequeno = 8;
  static const double espacamentoMedio = 16;
  static const double espacamentoGrande = 24;
}
