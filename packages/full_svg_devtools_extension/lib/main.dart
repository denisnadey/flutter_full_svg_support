import 'package:devtools_extensions/devtools_extensions.dart';
import 'package:material_ui/material_ui.dart';

import 'src/full_svg_extension.dart';

void main() {
  runApp(const DevToolsExtension(child: FullSvgExtension()));
}
