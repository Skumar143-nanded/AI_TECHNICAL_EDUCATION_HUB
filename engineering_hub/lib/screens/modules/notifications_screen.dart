import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/api_service.dart';

const Color _primaryOrange = Color(0xFFE98236);
const Color _darkOrange = Color(0xFFB85C18);
const Color _screenBackground = Color(0xFFFFF3E8);

class NotificationsScreen extends StatefulWidget {
  final UserModel user;

  const NotificationsScreen({
    super.key,
    required this.user,
  });

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<dynamic> notifications = [];
  bool isLoading = true;
  bool isMarkingAll = false;
  String? errorMessage;

  bool get canSend =>
      ['admin', 'hod', 'lecturer'].contains(widget.user.role);

  @override
  void initState() {
    super.initState();
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final result = await ApiService.getData(
        '/notifications/',
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      setState(() {
        notifications = result is List ? result : [];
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

  int get unreadCount => notifications.where((item) {
    return item is Map && item['is_read'] != true;
  }).length;

  Future<void> markAsRead(int id) async {
    try {
      await ApiService.putData(
        '/notifications/$id/read',
        {},
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification marked as read')),
      );

      await loadNotifications();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> markAllAsRead() async {
    if (unreadCount == 0 || isMarkingAll) return;

    setState(() => isMarkingAll = true);

    try {
      await ApiService.putData(
        '/notifications/read-all',
        {},
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All notifications marked as read'),
        ),
      );

      await loadNotifications();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isMarkingAll = false);
      }
    }
  }

  Future<void> deleteNotification(int id) async {
    try {
      await ApiService.deleteData(
        '/notifications/$id',
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification deleted')),
      );

      await loadNotifications();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> openSendDialog() async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => _SendNotificationDialog(user: widget.user),
    );

    if (sent == true && mounted) {
      await loadNotifications();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification sent successfully'),
        ),
      );
    }
  }

  String formatDate(dynamic value) {
    if (value == null) return '';

    final date = DateTime.tryParse(value.toString());
    if (date == null) return value.toString();

    final localDate = date.toLocal();

    return '${localDate.day}/${localDate.month}/${localDate.year} '
        '${localDate.hour.toString().padLeft(2, '0')}:'
        '${localDate.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _screenBackground,
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: _primaryOrange,
        foregroundColor: Colors.white,
        actions: [
          if (unreadCount > 0)
            IconButton(
              tooltip: 'Mark all as read',
              onPressed: isMarkingAll ? null : markAllAsRead,
              icon: isMarkingAll
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.done_all),
            ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: isLoading ? null : loadNotifications,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: _primaryOrange),
            )
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 45,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Unable to load notifications\n$errorMessage',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 15),
                        ElevatedButton(
                          onPressed: loadNotifications,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : notifications.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.notifications_none,
                            size: 65,
                            color: _primaryOrange,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No Notifications Available',
                            style: TextStyle(
                              fontSize: 17,
                              color: _darkOrange,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      color: _primaryOrange,
                      onRefresh: loadNotifications,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: notifications.length,
                        itemBuilder: (context, index) {
                          final item = notifications[index];

                          if (item is! Map) {
                            return const SizedBox.shrink();
                          }

                          final id = int.tryParse(
                            item['id'].toString(),
                          );

                          final isRead = item['is_read'] == true;

                          return Card(
                            color: isRead
                                ? Colors.white
                                : const Color(0xFFFFE8D3),
                            elevation: 2,
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12),
                              leading: CircleAvatar(
                                backgroundColor: isRead
                                    ? Colors.grey.shade200
                                    : const Color(0xFFFFD2A8),
                                child: Icon(
                                  isRead
                                      ? Icons.notifications_none
                                      : Icons.notifications_active,
                                  color: isRead
                                      ? Colors.grey
                                      : _darkOrange,
                                ),
                              ),
                              title: Text(
                                item['title']?.toString() ?? 'Notification',
                                style: TextStyle(
                                  fontWeight: isRead
                                      ? FontWeight.normal
                                      : FontWeight.bold,
                                  color: const Color(0xFF493629),
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 7),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['message']?.toString() ?? '',
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      formatDate(item['created_at']),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      isRead ? 'READ' : 'UNREAD',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: isRead
                                            ? Colors.green
                                            : _darkOrange,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (id == null) return;

                                  if (value == 'read' && !isRead) {
                                    markAsRead(id);
                                  } else if (value == 'delete') {
                                    deleteNotification(id);
                                  }
                                },
                                itemBuilder: (context) => [
                                  if (!isRead)
                                    const PopupMenuItem(
                                      value: 'read',
                                      child: Text('Mark as Read'),
                                    ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete'),
                                  ),
                                ],
                              ),
                              isThreeLine: true,
                            ),
                          );
                        },
                      ),
                    ),
      floatingActionButton: canSend
          ? FloatingActionButton.extended(
              onPressed: openSendDialog,
              backgroundColor: _primaryOrange,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.send),
              label: const Text('Send Notification'),
            )
          : null,
    );
  }
}

// ======================================================
// SEND NOTIFICATION DIALOG
// ======================================================

class _SendNotificationDialog extends StatefulWidget {
  final UserModel user;

  const _SendNotificationDialog({required this.user});

  @override
  State<_SendNotificationDialog> createState() =>
      _SendNotificationDialogState();
}

class _SendNotificationDialogState
    extends State<_SendNotificationDialog> {
  final titleController = TextEditingController();
  final messageController = TextEditingController();

  List<dynamic> recipients = [];
  final Set<int> selectedIds = {};

  String selectedRole = 'all';
  bool isLoadingRecipients = true;
  bool isSending = false;
  String? errorMessage;

  bool get isAdmin => widget.user.role == 'admin';

  @override
  void initState() {
    super.initState();

    if (!isAdmin) {
      selectedRole = 'student';
    }

    loadRecipients();
  }

  @override
  void dispose() {
    titleController.dispose();
    messageController.dispose();
    super.dispose();
  }

  Future<void> loadRecipients() async {
    setState(() {
      isLoadingRecipients = true;
      errorMessage = null;
      selectedIds.clear();
    });

    try {
      final endpoint = selectedRole == 'all'
          ? '/notifications/recipients'
          : '/notifications/recipients?role=$selectedRole';

      final result = await ApiService.getData(
        endpoint,
        token: widget.user.token ?? '',
      );

      if (!mounted) return;

      setState(() {
        recipients = result is List ? result : [];
        isLoadingRecipients = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoadingRecipients = false;
      });
    }
  }

  void toggleRecipient(int id, bool selected) {
    setState(() {
      if (selected) {
        selectedIds.add(id);
      } else {
        selectedIds.remove(id);
      }
    });
  }

  void toggleAllRecipients() {
    setState(() {
      if (selectedIds.length == recipients.length) {
        selectedIds.clear();
      } else {
        selectedIds
          ..clear()
          ..addAll(
            recipients
                .whereType<Map>()
                .map((item) => int.tryParse(item['id'].toString()))
                .whereType<int>(),
          );
      }
    });
  }

  Future<void> sendNotification() async {
    final title = titleController.text.trim();
    final message = messageController.text.trim();

    if (title.isEmpty || message.isEmpty) {
      setState(() => errorMessage = 'Enter title and message');
      return;
    }

    if (selectedIds.isEmpty) {
      setState(() => errorMessage = 'Select at least one recipient');
      return;
    }

    setState(() {
      isSending = true;
      errorMessage = null;
    });

    try {
      await ApiService.postData(
        '/notifications/send',
        {
          'user_ids': selectedIds.toList(),
          'title': title,
          'message': message,
        },
        token: widget.user.token ?? '',
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isSending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Send Notification',
        style: TextStyle(color: _darkOrange),
      ),
      content: SizedBox(
        width: 500,
        height: 520,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: titleController,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Notification Title',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: messageController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notification Message',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.message),
              ),
            ),
            const SizedBox(height: 14),
            if (isAdmin)
              DropdownButtonFormField<String>(
                initialValue: selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Recipient Group',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'all',
                    child: Text('All Active Users'),
                  ),
                  DropdownMenuItem(
                    value: 'admin',
                    child: Text('Admins'),
                  ),
                  DropdownMenuItem(
                    value: 'hod',
                    child: Text('HODs'),
                  ),
                  DropdownMenuItem(
                    value: 'lecturer',
                    child: Text('Lecturers'),
                  ),
                  DropdownMenuItem(
                    value: 'student',
                    child: Text('Students'),
                  ),
                ],
                onChanged: isSending
                    ? null
                    : (value) {
                        if (value == null) return;
                        setState(() => selectedRole = value);
                        loadRecipients();
                      },
              )
            else
              Text(
                widget.user.role == 'hod'
                    ? 'Recipients: Students in your assigned branch'
                    : 'Recipients: Students in your assigned subjects',
                style: const TextStyle(
                  color: _darkOrange,
                  fontWeight: FontWeight.w600,
                ),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Select Recipients',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '${selectedIds.length} selected',
                  style: const TextStyle(color: _darkOrange),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Expanded(
              child: isLoadingRecipients
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: _primaryOrange,
                      ),
                    )
                  : errorMessage != null && recipients.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                errorMessage!,
                                textAlign: TextAlign.center,
                              ),
                              TextButton(
                                onPressed: loadRecipients,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        )
                      : recipients.isEmpty
                          ? const Center(
                              child: Text('No eligible recipients found'),
                            )
                          : Column(
                              children: [
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: toggleAllRecipients,
                                    child: Text(
                                      selectedIds.length == recipients.length
                                          ? 'Deselect All'
                                          : 'Select All',
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: ListView.builder(
                                    itemCount: recipients.length,
                                    itemBuilder: (context, index) {
                                      final item = recipients[index];

                                      if (item is! Map) {
                                        return const SizedBox.shrink();
                                      }

                                      final id = int.tryParse(
                                        item['id'].toString(),
                                      );

                                      if (id == null) {
                                        return const SizedBox.shrink();
                                      }

                                      final name =
                                          item['full_name']?.toString() ??
                                              'User $id';

                                      final role =
                                          item['role']?.toString() ?? '';

                                      return CheckboxListTile(
                                        dense: true,
                                        activeColor: _primaryOrange,
                                        value: selectedIds.contains(id),
                                        title: Text(name),
                                        subtitle: Text(
                                          '$role  ${item['email'] ?? ''}',
                                        ),
                                        onChanged: isSending
                                            ? null
                                            : (value) {
                                                toggleRecipient(
                                                  id,
                                                  value ?? false,
                                                );
                                              },
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
            ),
            if (errorMessage != null && recipients.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  errorMessage!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: isSending
              ? null
              : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryOrange,
            foregroundColor: Colors.white,
          ),
          onPressed: isSending || isLoadingRecipients
              ? null
              : sendNotification,
          icon: isSending
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.send),
          label: Text(isSending ? 'Sending...' : 'Send'),
        ),
      ],
    );
  }
}

