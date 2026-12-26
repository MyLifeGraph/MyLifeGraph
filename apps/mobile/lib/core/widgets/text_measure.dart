import 'package:flutter/material.dart';

double singleLineWidth(BuildContext context, InlineSpan title) {
  final painter = TextPainter(
    text: title,
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  );
  try {
    return (painter..layout()).width;
  } finally {
    painter.dispose();
  }
}
