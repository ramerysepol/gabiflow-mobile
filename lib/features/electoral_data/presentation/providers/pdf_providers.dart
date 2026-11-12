import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/pdf_remote_datasource.dart';
import 'eleitoral_providers.dart';

export '../../data/datasources/pdf_remote_datasource.dart';

final pdfDatasourceProvider = Provider<PdfRemoteDatasource>(
  (ref) => PdfRemoteDatasource(ref.watch(apiClientProvider)),
);
