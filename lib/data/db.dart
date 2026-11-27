import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Versão atual do schema do app. Subir junto com um novo `onUpgrade`.
const int versaoSchema = 2;

/// Abre o banco do app.
///
/// [caminho] existe para os testes usarem `inMemoryDatabasePath`; em produção
/// fica nulo e o banco vai para o diretório de bancos do aplicativo.
Future<Database> abrirBanco({String? caminho}) async {
  final destino = caminho ?? p.join(await getDatabasesPath(), 'clinica.db');

  return openDatabase(
    destino,
    version: versaoSchema,
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onCreate: (db, versao) async {
      await db.execute('''
        CREATE TABLE pacientes (
          id            INTEGER PRIMARY KEY AUTOINCREMENT,
          nome          TEXT    NOT NULL,
          telefone      TEXT,
          nascimento    TEXT,
          observacoes   TEXT,
          criado_em     TEXT    NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE produtos (
          id             INTEGER PRIMARY KEY AUTOINCREMENT,
          nome           TEXT    NOT NULL,
          lote           TEXT    NOT NULL,
          validade       TEXT    NOT NULL,
          preco_centavos INTEGER NOT NULL CHECK (preco_centavos >= 0),
          quantidade_em_estoque INTEGER NOT NULL DEFAULT 0 CHECK (quantidade_em_estoque >= 0),
          criado_em      TEXT    NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE agendamentos (
          id          INTEGER PRIMARY KEY AUTOINCREMENT,
          paciente_id INTEGER NOT NULL REFERENCES pacientes(id) ON DELETE RESTRICT,
          data_hora   TEXT    NOT NULL,
          observacoes TEXT,
          criado_em   TEXT    NOT NULL
        )
      ''');
      await db.execute(
        'CREATE INDEX idx_agendamentos_data ON agendamentos(data_hora)',
      );

      await db.execute('''
        CREATE TABLE aplicacoes (
          id          INTEGER PRIMARY KEY AUTOINCREMENT,
          paciente_id INTEGER NOT NULL REFERENCES pacientes(id) ON DELETE RESTRICT,
          produto_id  INTEGER NOT NULL REFERENCES produtos(id) ON DELETE RESTRICT,
          quantidade  INTEGER NOT NULL DEFAULT 1 CHECK (quantidade >= 1),
          data        TEXT    NOT NULL,
          observacoes TEXT,
          criado_em   TEXT    NOT NULL
        )
      ''');
      await db.execute(
        'CREATE INDEX idx_aplicacoes_paciente ON aplicacoes(paciente_id)',
      );
    },
    onUpgrade: (db, anterior, nova) async {
      if (anterior < 2) {
        await db.execute('ALTER TABLE produtos ADD COLUMN quantidade_em_estoque '
            'INTEGER NOT NULL DEFAULT 0 CHECK (quantidade_em_estoque >= 0)');
        await db.execute('ALTER TABLE aplicacoes ADD COLUMN quantidade '
            'INTEGER NOT NULL DEFAULT 1 CHECK (quantidade >= 1)');
      }
    },
  );
}
