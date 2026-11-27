import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'ui/inicio/inicio_controller.dart';
import 'ui/inicio/inicio_page.dart';

/// Raiz do app: tema, idioma e rotas.
///
/// As rotas são injetadas para que cada tela seja registrada pela tarefa que
/// a cria; uma rota ainda ausente mostra um aviso em vez de quebrar.
class ClinicaApp extends StatelessWidget {
  const ClinicaApp({
    super.key,
    required this.inicioController,
    this.rotas = const <String, WidgetBuilder>{},
  });

  final InicioController inicioController;
  final Map<String, WidgetBuilder> rotas;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Clínica Ana Carla',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E7D6F),
        ),
      ),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Builder(
        builder: (context) => InicioPage(
          controller: inicioController,
          aoAbrirRota: (rota) => _abrir(context, rota),
        ),
      ),
      routes: rotas,
    );
  }

  Future<void> _abrir(BuildContext context, String rota) async {
    if (rotas.containsKey(rota) || rota == '/') {
      await Navigator.of(context).pushNamed(rota);
      await inicioController.carregar();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tela em construção.')),
    );
  }
}
