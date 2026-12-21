import 'package:flutter_test/flutter_test.dart';
import 'package:rulebook/core/ml/rule_ocr_query_extractor.dart';

void main() {
  test('RuleOcrQueryExtractor extracts Pasal or top keywords', () {
    expect(
      RuleOcrQueryExtractor.extractQuery('UU LALU LINTAS PASAL 287 AYAT 1'),
      'PASAL 287',
    );
    expect(
      RuleOcrQueryExtractor.extractQuery('DILARANG PARKIR DI TROTOAR'),
      'DILARANG PARKIR TROTOAR',
    );
  });
}
