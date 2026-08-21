import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class StealthCalculatorScreen extends StatefulWidget {
  final VoidCallback onUnlockSafety;

  const StealthCalculatorScreen({super.key, required this.onUnlockSafety});

  @override
  State<StealthCalculatorScreen> createState() => _StealthCalculatorScreenState();
}

class _StealthCalculatorScreenState extends State<StealthCalculatorScreen> {
  String _display = '0';
  double? _firstOperand;
  String? _operator;
  bool _shouldResetDisplay = false;

  Timer? _longPressTimer;
  double _unlockProgress = 0.0;
  Timer? _progressTimer;

  void _onDigit(String digit) {
    setState(() {
      if (_display == '0' || _shouldResetDisplay) {
        _display = digit;
        _shouldResetDisplay = false;
      } else {
        _display += digit;
      }
    });
  }

  void _onDecimal() {
    setState(() {
      if (!_display.contains('.')) {
        _display += '.';
      }
    });
  }

  void _onClear() {
    setState(() {
      _display = '0';
      _firstOperand = null;
      _operator = null;
      _shouldResetDisplay = false;
    });
  }

  void _onToggleSign() {
    setState(() {
      if (_display.startsWith('-')) {
        _display = _display.substring(1);
      } else if (_display != '0') {
        _display = '-$_display';
      }
    });
  }

  void _onPercentage() {
    setState(() {
      final val = double.tryParse(_display) ?? 0.0;
      _display = (val / 100).toString();
    });
  }

  void _onOperator(String op) {
    setState(() {
      _firstOperand = double.tryParse(_display);
      _operator = op;
      _shouldResetDisplay = true;
    });
  }

  void _onCalculate() {
    if (_firstOperand == null || _operator == null) return;
    final secondOperand = double.tryParse(_display) ?? 0.0;
    double result = 0.0;

    switch (_operator) {
      case '+':
        result = _firstOperand! + secondOperand;
        break;
      case '-':
        result = _firstOperand! - secondOperand;
        break;
      case '×':
        result = _firstOperand! * secondOperand;
        break;
      case '÷':
        if (secondOperand != 0) {
          result = _firstOperand! / secondOperand;
        } else {
          _display = 'Error';
          _firstOperand = null;
          _operator = null;
          return;
        }
        break;
    }

    setState(() {
      _display = result % 1 == 0 ? result.toInt().toString() : result.toStringAsFixed(4);
      _firstOperand = null;
      _operator = null;
      _shouldResetDisplay = true;
    });
  }

  // 5-Second Long Press on Equals button to return to PyRaksha
  void _startEqualsLongPress() {
    _unlockProgress = 0.0;
    _progressTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      setState(() {
        _unlockProgress += 0.05 / 5.0; // 5 seconds
        if (_unlockProgress >= 1.0) {
          _unlockProgress = 1.0;
        }
      });
    });

    _longPressTimer = Timer(const Duration(seconds: 5), () {
      HapticFeedback.heavyImpact();
      _cancelEqualsLongPress();
      widget.onUnlockSafety();
    });
  }

  void _cancelEqualsLongPress() {
    _longPressTimer?.cancel();
    _progressTimer?.cancel();
    setState(() {
      _unlockProgress = 0.0;
    });
  }

  @override
  void dispose() {
    _longPressTimer?.cancel();
    _progressTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // PopScope ensures pressing physical back exits app when in stealth mode
    return PopScope(
      canPop: true,
      onPopInvoked: (didPop) {
        SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              // Display Screen
              Expanded(
                child: Container(
                  alignment: Alignment.bottomRight,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                  child: SingleChildScrollView(
                    reverse: true,
                    scrollDirection: Axis.horizontal,
                    child: Text(
                      _display,
                      style: const TextStyle(
                        fontSize: 64,
                        color: Colors.white,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  ),
                ),
              ),

              // Keypad
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  children: [
                    _buildRow(['C', '+/-', '%', '÷']),
                    _buildRow(['7', '8', '9', '×']),
                    _buildRow(['4', '5', '6', '-']),
                    _buildRow(['1', '2', '3', '+']),
                    _buildBottomRow(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(List<String> keys) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: keys.map((key) {
          final isTopOp = ['C', '+/-', '%'].contains(key);
          final isRightOp = ['÷', '×', '-', '+'].contains(key);

          Color bgColor = const Color(0xFF333333);
          Color textColor = Colors.white;

          if (isTopOp) {
            bgColor = const Color(0xFFA5A5A5);
            textColor = Colors.black;
          } else if (isRightOp) {
            bgColor = const Color(0xFFFF9F0A);
            textColor = Colors.white;
          }

          return _buildCalcButton(
            text: key,
            bgColor: bgColor,
            textColor: textColor,
            onTap: () {
              HapticFeedback.lightImpact();
              if (key == 'C') {
                _onClear();
              } else if (key == '+/-') _onToggleSign();
              else if (key == '%') _onPercentage();
              else if (isRightOp) _onOperator(key);
              else _onDigit(key);
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBottomRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // 0 Button (Wide Pill)
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: SizedBox(
                height: 72,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF333333),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 28),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(36)),
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    _onDigit('0');
                  },
                  child: const Text('0', style: TextStyle(fontSize: 30, color: Colors.white)),
                ),
              ),
            ),
          ),

          // Decimal Button
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: _buildCalcButton(
                text: '.',
                bgColor: const Color(0xFF333333),
                textColor: Colors.white,
                onTap: () {
                  HapticFeedback.lightImpact();
                  _onDecimal();
                },
              ),
            ),
          ),

          // Equals Button with 5-Second Hold-to-Unlock PyRaksha
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: GestureDetector(
                onTapDown: (_) => _startEqualsLongPress(),
                onTapUp: (_) {
                  _cancelEqualsLongPress();
                  _onCalculate();
                },
                onTapCancel: () => _cancelEqualsLongPress(),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      height: 72,
                      width: 72,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF9F0A),
                          shape: BoxShape.circle,
                          boxShadow: _unlockProgress > 0
                            ? [
                                BoxShadow(
                                  color: Colors.amber.withValues(alpha: 0.5 * _unlockProgress),
                                  blurRadius: 16,
                                  spreadRadius: 4,
                                )
                              ]
                            : null,
                        ),
                        child: Center(
                          child: Text(
                            '=',
                            style: TextStyle(
                              fontSize: 32,
                              color: _unlockProgress > 0 ? Colors.white70 : Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_unlockProgress > 0)
                      SizedBox(
                        height: 72,
                        width: 72,
                        child: CircularProgressIndicator(
                          value: _unlockProgress,
                          strokeWidth: 4,
                          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalcButton({
    required String text,
    required Color bgColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 72,
      width: 72,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: bgColor,
          shape: const CircleBorder(),
          padding: EdgeInsets.zero,
        ),
        onPressed: onTap,
        child: Text(
          text,
          style: TextStyle(fontSize: 28, color: textColor, fontWeight: FontWeight.normal),
        ),
      ),
    );
  }
}
