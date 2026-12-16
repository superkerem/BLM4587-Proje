import 'dart:math' as math;

import 'package:flutter/widgets.dart';

// Tablette ve yatay telefonda liste ve formlar ekranın iki ucuna kadar yayılmasın diye
// içerik ortada en fazla [enFazlaGenislik] genişliğinde kalır. Telefonda kenar boşluğu 16'dır.
EdgeInsets sayfaDolgusu(BuildContext context, {double alt = 16, double enFazlaGenislik = 720}) {
  final genislik = MediaQuery.sizeOf(context).width;
  final yan = math.max(16.0, (genislik - enFazlaGenislik) / 2);
  return EdgeInsets.fromLTRB(yan, 16, yan, alt);
}
