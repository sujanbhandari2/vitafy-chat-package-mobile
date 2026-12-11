import 'package:flutter/material.dart';

class MessengerSearchFieldChrome {
  const MessengerSearchFieldChrome({
    required this.backgroundColor,
    required this.iconColor,
    required this.hintStyle,
    required this.borderRadius,
    this.contentPadding,
    this.inputTextStyle,
  });

  final Color backgroundColor;
  final Color iconColor;
  final TextStyle hintStyle;
  final double borderRadius;
  final EdgeInsetsGeometry? contentPadding;
  final TextStyle? inputTextStyle;
}