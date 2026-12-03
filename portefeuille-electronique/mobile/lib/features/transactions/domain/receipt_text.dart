import '../../../core/config/app_config.dart';
import '../../../core/utils/formatters.dart';
import 'transaction.dart';

/// Texte brut du reçu (partage / enregistrement).
String buildReceiptText(Transaction t) {
  String party(Party? p) => p == null ? '-' : p.display;

  final b = StringBuffer()
    ..writeln('${AppConfig.appName} - Reçu')
    ..writeln('----------------------------')
    ..writeln('Référence : ${t.reference}')
    ..writeln('Opération : ${t.type.label}')
    ..writeln('Statut : ${t.status.label}')
    ..writeln('Date : ${Formatters.dateTime(t.createdAt)}')
    ..writeln('Expéditeur : ${party(t.sender)}')
    ..writeln('Bénéficiaire : ${party(t.beneficiary)}')
    ..writeln('Montant : ${Formatters.fcfa(t.amount)}')
    ..writeln('Frais : ${Formatters.fcfa(t.fee)}');
  if (!t.incoming) {
    b.writeln('Total débité : ${Formatters.fcfa(t.total)}');
  }
  b.writeln('Réseau : ${t.network.isEmpty ? '-' : t.network}');
  return b.toString();
}
