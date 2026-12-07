import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'utils/constantes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  runApp(const ControleFinanceiroApp());
}

class ControleFinanceiroApp extends StatelessWidget {
  const ControleFinanceiroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Constantes.nomeApp,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Constantes.corPrimaria),
        appBarTheme: const AppBarTheme(
          backgroundColor: Constantes.corPrimaria,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const _TelaProvisoria(),
    );
  }
}

class _TelaProvisoria extends StatelessWidget {
  const _TelaProvisoria();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(Constantes.nomeApp)),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(Constantes.espacamentoGrande),
          child: Text(
            'Aqui vai ter as telas do aplicativo',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}