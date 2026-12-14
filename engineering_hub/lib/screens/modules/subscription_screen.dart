
import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class SubscriptionScreen extends StatefulWidget {
  final UserModel user;

  const SubscriptionScreen({
    super.key,
    required this.user,
  });

  @override
  State<SubscriptionScreen> createState() =>
      _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  List<dynamic> subscriptions = [];
  bool isLoading = true;
  bool isSubmitting = false;
  String? errorMessage;

  final List<Map<String, dynamic>> plans = [
    {
      'name': 'monthly',
      'title': 'Monthly Plan',
      'amount': 299,
      'duration': '30 Days',
    },
    {
      'name': 'half_yearly',
      'title': 'Half Yearly Plan',
      'amount': 1499,
      'duration': '180 Days',
    },
    {
      'name': 'yearly',
      'title': 'Yearly Plan',
      'amount': 2499,
      'duration': '365 Days',
    },
  ];

  @override
  void initState() {
    super.initState();
    loadSubscriptions();
  }

  Future<void> loadSubscriptions() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await ApiService.getData(
        '/subscriptions/my-subscriptions',
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      setState(() {
        subscriptions = result is List ? result : [];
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

  Future<void> subscribe(String planName) async {
    if (isSubmitting) return;

    setState(() {
      isSubmitting = true;
    });

    try {
      final result = await ApiService.postData(
        '/subscriptions/subscribe',
        {'plan_name': planName},
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message'] ?? 'Subscription request submitted',
          ),
        ),
      );

      await loadSubscriptions();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  String formatDate(dynamic value) {
    if (value == null) return 'Not activated';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return value.toString();

    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Subscription'),
        backgroundColor: const Color(0xFF123B70),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadSubscriptions,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadSubscriptions,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Choose Your Subscription Plan',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),

            ...plans.map((plan) {
              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan['title'],
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '₹${plan['amount']} / ${plan['duration']}',
                        style: const TextStyle(
                          fontSize: 17,
                          color: Color(0xFF123B70),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isSubmitting
                              ? null
                              : () => subscribe(plan['name']),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                const Color(0xFF123B70),
                            foregroundColor: Colors.white,
                          ),
                          child: Text(
                            isSubmitting
                                ? 'Please wait...'
                                : 'Request Subscription',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: 20),
            const Text(
              'My Subscription History',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),

            if (isLoading)
              const Center(
                child: CircularProgressIndicator(),
              )
            else if (errorMessage != null)
              Text('Error: $errorMessage')
            else if (subscriptions.isEmpty)
              const Padding(
                padding: EdgeInsets.all(15),
                child: Text(
                  'No Subscription History Available',
                  textAlign: TextAlign.center,
                ),
              )
            else
              ...subscriptions.map((item) {
                final status =
                    (item['status'] ?? 'pending').toString();

                return Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.card_membership,
                      color: Color(0xFF123B70),
                    ),
                    title: Text(
                      (item['plan_name'] ?? 'Plan')
                          .toString()
                          .toUpperCase(),
                    ),
                    subtitle: Text(
                      'Amount: ₹${item['amount'] ?? 0}\n'
                      'Status: ${status.toUpperCase()}\n'
                      'Start: ${formatDate(item['start_date'])}\n'
                      'End: ${formatDate(item['end_date'])}',
                    ),
                    isThreeLine: true,
                    trailing: Icon(
                      status == 'active'
                          ? Icons.check_circle
                          : Icons.hourglass_empty,
                      color: status == 'active'
                          ? Colors.green
                          : Colors.orange,
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
