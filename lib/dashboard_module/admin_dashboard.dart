import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yiqimakan/admin_app_drawer.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Widget base64Image(String base64String) {
    Uint8List bytes = base64Decode(base64String);
    return Image.memory(bytes, width: 55, height: 55, fit: BoxFit.cover);
  }

  Widget _buildStatCard({
    required String title,
    required IconData icon,
    required Stream stream,
    required Widget Function(dynamic snapshot) builder,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: GoogleFonts.roboto(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey[800])),
                Icon(icon, size: 30, color: const Color.fromARGB(255, 138, 60, 55))
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder(
                stream: stream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) return Text('Error', style: GoogleFonts.roboto(color: Colors.red));
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  return Center(child: builder(snapshot.data));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[300],
      drawer: const AdminAppDrawer(),
      appBar: AppBar(
        backgroundColor: Color.fromARGB(255, 138, 60, 55),
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(Icons.menu, color: Colors.grey[200]),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        centerTitle: true,
        title: Image.asset(
          'lib/images/sushi.png',
          height: 36,
          fit: BoxFit.contain,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              children: [
                _buildStatCard(
                  title: 'Orders',
                  icon: Icons.shopping_bag,
                  stream: _firestore.collection('orders').where('status', isEqualTo: 'completed').snapshots(),
                  builder: (snapshot) => Text(
                    snapshot.size.toString(),
                    style: GoogleFonts.roboto(fontSize: 50, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                  ),
                ),
                _buildStatCard(
                  title: 'Users',
                  icon: Icons.people,
                  stream: _auth.userChanges(),
                  builder: (_) => StreamBuilder<QuerySnapshot>(
                    stream: _firestore.collection('users').snapshots(),
                    builder: (ctx, snapshot) => Text(
                      snapshot.data?.size.toString() ?? '0',
                      style: GoogleFonts.roboto(fontSize: 50, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                    ),
                  ),
                ),
                _buildStatCard(
                  title: 'Menu Items',
                  icon: Icons.restaurant_menu,
                  stream: _firestore.collection('menuitems').snapshots(),
                  builder: (snapshot) => Text(
                    snapshot.size.toString(),
                    style: GoogleFonts.roboto(fontSize: 50, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                  ),
                ),
                _buildStatCard(
                  title: 'Ingredients',
                  icon: Icons.kitchen,
                  stream: _firestore.collection('ingredients').snapshots(),
                  builder: (snapshot) => Text(
                    snapshot.size.toString(),
                    style: GoogleFonts.roboto(fontSize: 50, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'Total Revenue',
                    style: GoogleFonts.roboto(fontSize: 24, color: Colors.grey[800], fontWeight: FontWeight.bold)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'Total earnings of all completed orders since started.',
                    style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[800])),
              ),
            ),
            StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('orders').where('status', isEqualTo: 'completed').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator();

                double totalRevenue = 0;
                for (var doc in snapshot.data!.docs) {
                  totalRevenue += (doc.data() as Map<String, dynamic>)['totalPrice'] ?? 0;
                }

                return Text(
                  'RM${totalRevenue.toStringAsFixed(2)}',
                  style: GoogleFonts.roboto(fontSize: 40, fontWeight: FontWeight.bold, color: const Color.fromARGB(255, 138, 60, 55)),
                );
              },
            ),
            Container(
              height: 200,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore.collection('orders').where('status', isEqualTo: 'completed').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  if (snapshot.data!.docs.isEmpty) {
                    return Center(child: Text('No revenue data available.', style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20)));
                  }

                  final cutoffDate = DateTime.now().subtract(const Duration(days: 30));
                  Map<DateTime, double> dailyRevenue = {};

                  for (var doc in snapshot.data!.docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    final date = (data['createdAt'] as Timestamp).toDate();

                    if (date.isAfter(cutoffDate)) {
                      final day = DateTime(date.year, date.month, date.day);
                      final amount = (data['totalPrice'] as num).toDouble();
                      dailyRevenue.update(day, (value) => value + amount, ifAbsent: () => amount);
                    }
                  }

                  if (dailyRevenue.isEmpty) {
                    return Center(child: Text('No recent revenue data.', style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20)));
                  }

                  final dailyData = dailyRevenue.entries.toList()
                    ..sort((a, b) => a.key.compareTo(b.key));

                  final List<int> xValues = List.generate(dailyData.length, (index) => index);

                  final barGroups = List.generate(dailyData.length, (index) {
                    return BarChartGroupData(
                      x: xValues[index],
                      barRods: [
                        BarChartRodData(
                          toY: dailyData[index].value,
                          color: const Color.fromARGB(255, 138, 60, 55),
                          width: 16,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    );
                  });

                  return BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: dailyData.map((e) => e.value).reduce(max) * 1.2,
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          tooltipBgColor: Colors.grey[800]!,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final date = dailyData[groupIndex].key;
                            return BarTooltipItem(
                              '${date.day}/${date.month}\nRM${rod.toY.toStringAsFixed(2)}',
                              const TextStyle(color: Colors.white),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final intValue = value.toInt();
                              if (intValue >= 0 && intValue < dailyData.length) {
                                final date = dailyData[intValue].key;
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    '${date.day}/${date.month}',
                                    style: GoogleFonts.roboto(fontSize: 10, color: Colors.grey[800]),
                                  ),
                                );
                              }
                              return const Text('');
                            },
                            reservedSize: 28,
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                'RM${value.toInt()}',
                                style: GoogleFonts.roboto(fontSize: 10, color: Colors.grey[800]),
                              );
                            },
                            reservedSize: 40,
                          ),
                        ),
                        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: FlGridData(show: true),
                      borderData: FlBorderData(
                        show: true,
                        border: Border.all(color: const Color(0xff37434d), width: 1),
                      ),
                      barGroups: barGroups,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'Alerts',
                    style: GoogleFonts.roboto(fontSize: 24, color: Colors.grey[800], fontWeight: FontWeight.bold)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'A section that display low stock items and ingredients.',
                    style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[800])),
              ),
            ),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('menuitems').where('stock', isLessThan: 30).snapshots(),
              builder: (context, menuSnapshot) {
                return StreamBuilder<QuerySnapshot>(
                  stream: _firestore.collection('ingredients').where('stock', isLessThan: 30).snapshots(),
                  builder: (context, ingredientSnapshot) {
                    final menuAlerts = menuSnapshot.data?.docs ?? [];
                    final ingredientAlerts = ingredientSnapshot.data?.docs ?? [];
                    final allAlerts = [...menuAlerts, ...ingredientAlerts];

                    if (allAlerts.isEmpty) {
                      return Center(child: Text('No alerts at this time.', style: TextStyle(fontSize: 20, color: Colors.grey[800])));
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: allAlerts.length,
                      itemBuilder: (context, index) {
                        final item = allAlerts[index].data() as Map<String, dynamic>;
                        final isIngredient = ingredientAlerts.contains(allAlerts[index]);
                        final base64Str = item['image'] as String? ?? '';

                        return Card(
                          color: Colors.grey[100],
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                if (base64Str.isNotEmpty)
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: base64Image(base64Str),
                                  )
                                else
                                  Container(
                                    width: 55,
                                    height: 55,
                                    color: Colors.grey[400],
                                    child:
                                    Icon(Icons.image, color: Colors.grey[800]),
                                  ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['name'],
                                        style: GoogleFonts.roboto(color: Colors.grey[800], fontWeight: FontWeight.bold, fontSize: 18)
                                      ),
                                      Text(
                                        'Current Stock: ${item['stock']}',
                                        style: GoogleFonts.roboto(fontSize: 16, color: Colors.red, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                                Text(
                                  isIngredient ? 'Ingredient' : 'Menu Item',
                                  style: GoogleFonts.roboto(color: Colors.grey[800]),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
