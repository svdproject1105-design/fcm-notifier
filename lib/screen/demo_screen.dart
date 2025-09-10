

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class ApplicationProcessScreen extends StatelessWidget {
  final List<Map<String, dynamic>> steps = [
    {'title': 'Sign Up/Registration', 'icon': Icons.person},
    {'title': 'Do Registration Payment via Login', 'icon': Icons.payment},
    {'title': 'Basic Details', 'icon': Icons.info},
    {'title': 'Document Upload', 'icon': Icons.upload_file},
    {'title': 'Reservation & Weightage', 'icon': Icons.checklist},
    {'title': 'Qualification Details', 'icon': Icons.school},
    {'title': 'Collage Choice Filling', 'icon': Icons.list_alt},
    {'title': 'Proceed & Lock', 'icon': Icons.lock},
    {'title': 'If data not fetched then send for approval', 'icon': Icons.warning},
    {'title': 'Approved Application Form', 'icon': Icons.check_circle},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Application Process'),
        backgroundColor: Colors.red[800],
      ),
      body: Container(
        color: Colors.grey[200],
        child: CustomPaint(
          painter: PathPainter(),
          child: Stack(
            children: List.generate(
                steps.length, (index) {
              double xPosition;
              double yPosition;
              // Positioning the steps along a winding path
              if (index < 3) {
                xPosition = 10.0;
                yPosition = 10.0 + index * 120.0;
                print("xPosition 1=> ${xPosition}");
                print("yPosition 1=> ${yPosition}");
              } else if (index < 6) {
                xPosition = MediaQuery.of(context).size.width - 100.0;
                yPosition = 10.0 + (index - 3) * 120.0;

                print("xPosition 2=> ${xPosition}");
                print("yPosition 2=> ${yPosition}");
              } else if(index < 9) {
                xPosition = 130;
                yPosition = 10.0 + (index - 6) * 120.0;
                print("xPosition 3=> ${xPosition}");
                print("yPosition 3=> ${yPosition}");
              }else{
                xPosition = 260.0;
                yPosition = 390;
                print("yPosition 4=> ${yPosition}");
              }

              return Positioned(
                left: xPosition,
                top: yPosition,
                child: Column(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: Colors.amber[800]!, width: 2),
                      ),
                      child: Icon(
                        steps[index]['icon'],
                        color: Colors.red[800],
                        size: 15,
                      ),
                    ),
                    SizedBox(height: 8),
                    SizedBox(width: 80,
                      child: Text(
                        steps[index]['title'],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class PathPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey[400]!
      ..strokeWidth = 20.0
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(60, 25);
    // path.lineTo(80, 10);
    path.quadraticBezierTo(60, 25, size.width - 200, 25);
    path.quadraticBezierTo(120, 25, size.width - 70, 25);
    path.quadraticBezierTo(180, 25, size.width - 20, 25);
    path.lineTo(size.width - 20, 150);
    // path.quadraticBezierTo(180, 0, size.width - 200, 25);
    // path.moveTo(120, 25);
    // path.quadraticBezierTo(120, 25, size.width - 70, 25);
    // path.lineTo(size.width - 80, 450);
    // path.quadraticBezierTo(size.width - 80, 500, 80, 500);
    // path.lineTo(80, 650);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}