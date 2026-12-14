
import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class PlacementScreen extends StatefulWidget {
  final UserModel user;

  const PlacementScreen({
    super.key,
    required this.user,
  });

  @override
  State<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends State<PlacementScreen> {
  List<dynamic> opportunities = [];
  bool isLoading = true;
  String? errorMessage;
  String selectedType = 'all';

  @override
  void initState() {
    super.initState();
    loadOpportunities();
  }

  Future<void> loadOpportunities() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await ApiService.getData(
        '/placements/',
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      setState(() {
        opportunities = result is List ? result : [];
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  List<dynamic> get filteredOpportunities {
    if (selectedType == 'all') return opportunities;

    return opportunities.where((item) {
      return (item['opportunity_type'] ?? 'internship')
              .toString()
              .toLowerCase() ==
          selectedType;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Internship & Placement'),
        backgroundColor: const Color(0xFF123B70),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadOpportunities,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 15),
          Wrap(
            spacing: 10,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: selectedType == 'all',
                onSelected: (_) {
                  setState(() => selectedType = 'all');
                },
              ),
              ChoiceChip(
                label: const Text('Internships'),
                selected: selectedType == 'internship',
                onSelected: (_) {
                  setState(() => selectedType = 'internship');
                },
              ),
              ChoiceChip(
                label: const Text('Placements'),
                selected: selectedType == 'placement',
                onSelected: (_) {
                  setState(() => selectedType = 'placement');
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Error: $errorMessage',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : filteredOpportunities.isEmpty
                        ? const Center(
                            child: Text(
                              'No Internship or Placement Available',
                              style: TextStyle(fontSize: 17),
                              textAlign: TextAlign.center,
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: filteredOpportunities.length,
                            itemBuilder: (context, index) {
                              final item = filteredOpportunities[index];

                              return Card(
                                elevation: 3,
                                margin: const EdgeInsets.only(bottom: 12),
                                child: ExpansionTile(
                                  leading: const Icon(
                                    Icons.work,
                                    color: Color(0xFF123B70),
                                    size: 30,
                                  ),
                                  title: Text(
                                    item['title']?.toString() ??
                                        'Opportunity',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${item['company'] ?? 'Company not specified'} • ${(item['opportunity_type'] ?? 'internship').toString().toUpperCase()}',
                                  ),
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Description: ${item['description'] ?? 'Not available'}',
                                          ),
                                          const SizedBox(height: 10),
                                          if (item['last_date'] != null)
                                            Text(
                                              'Last Date: ${item['last_date']}',
                                            ),
                                          if (item['apply_url'] != null &&
                                              item['apply_url']
                                                  .toString()
                                                  .isNotEmpty) ...[
                                            const SizedBox(height: 10),
                                            SelectableText(
                                              'Apply Link: ${item['apply_url']}',
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
