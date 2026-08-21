import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/models/loved_one_contact.dart';
import '../../../../core/services/emergency_dispatch_service.dart';
import '../../../../core/services/loved_ones_service.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  List<LovedOneContact> _contacts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  void _loadContacts() async {
    final contacts = await EmergencyDispatchService.getStoredContacts();
    if (mounted) {
      setState(() {
        _contacts = contacts;
        _isLoading = false;
      });
    }
  }

  void _addContactDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final relCtrl = TextEditingController(text: 'Guardian');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceWhite(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        title: Text(
          'Add Loved One / Guardian',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: AppTheme.textDark(ctx)),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: 'Full Name',
                hintText: 'e.g. Mom, Brother',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Mobile Number',
                hintText: '+91 98765 43210',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: relCtrl,
              decoration: InputDecoration(
                labelText: 'Relationship',
                hintText: 'Mother, Friend, Sister',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: GoogleFonts.urbanist(color: AppTheme.textMuted(ctx))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryPink(ctx),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
            ),
            onPressed: () async {
              if (nameCtrl.text.isNotEmpty && phoneCtrl.text.isNotEmpty) {
                final newContact = LovedOneContact(
                  id: const Uuid().v4(),
                  name: nameCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  relation: relCtrl.text.trim(),
                  priority: _contacts.isEmpty ? 1 : 2,
                );
                setState(() => _contacts.add(newContact));
                await EmergencyDispatchService.saveContacts(_contacts);
                await LovedOnesService().addContact(newContact);
                if (mounted) Navigator.pop(ctx);
              }
            },
            child: Text('Save Contact', style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _deleteContact(LovedOneContact contact) async {
    setState(() => _contacts.remove(contact));
    await EmergencyDispatchService.saveContacts(_contacts);
    await LovedOnesService().deleteContact(contact.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight(context),
      appBar: AppBar(
        title: Text(
          'Loved Ones & Guardians',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: AppTheme.textDark(context)),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textDark(context)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.person_add_alt_1, color: AppTheme.primaryPink(context)),
            onPressed: _addContactDialog,
          ),
        ],
      ),
      body: _isLoading
        ? Center(child: CircularProgressIndicator(color: AppTheme.primaryPink(context)))
        : _contacts.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.contacts, size: 64, color: AppTheme.textMuted(context)),
                  const SizedBox(height: 16),
                  Text(
                    'No Loved Ones Added Yet',
                    style: GoogleFonts.urbanist(color: AppTheme.textMuted(context), fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryPink(context),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                    ),
                    icon: const Icon(Icons.add, color: Colors.white),
                    label: Text(
                      'Add Guardian',
                      style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                    onPressed: _addContactDialog,
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _contacts.length,
              separatorBuilder: (ctx, i) => const SizedBox(height: 12),
              itemBuilder: (ctx, i) {
                final contact = _contacts[i];
                return Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceWhite(context),
                    borderRadius: AppTheme.radiusCard,
                    boxShadow: [AppTheme.shadowSoft(context)],
                    border: Border.all(
                      color: contact.priority == 1 ? AppTheme.primaryPink(context) : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: contact.priority == 1 ? AppTheme.primaryPink(context) : AppTheme.bgLight(context),
                        child: Text(
                          contact.name.isNotEmpty ? contact.name[0] : '?',
                          style: TextStyle(
                            color: contact.priority == 1 ? Colors.white : AppTheme.textDark(context),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  contact.name,
                                  style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 15, color: AppTheme.textDark(context)),
                                ),
                                if (contact.priority == 1) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryPink(context).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'PRIMARY',
                                      style: GoogleFonts.urbanist(
                                        color: AppTheme.primaryPink(context),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${contact.relation} • ${contact.phone}',
                              style: GoogleFonts.urbanist(color: AppTheme.textMuted(context), fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppTheme.crimsonAlert),
                        onPressed: () => _deleteContact(contact),
                      ),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primaryPink(context),
        onPressed: _addContactDialog,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
