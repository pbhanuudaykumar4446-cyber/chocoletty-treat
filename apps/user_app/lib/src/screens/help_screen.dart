import 'package:chocoletty_core/chocoletty_core.dart';
import 'package:flutter/material.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key, required this.store});

  final ChocolettyStore store;

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _orderCodeCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  String _topic = 'Order & Live Tracking';

  static const _topics = [
    'Order & Live Tracking',
    'Razorpay Payment / Refund',
    'Melt-Free Cold Pack Guarantee',
    'Custom Foil Seal / Gift Note',
    'Bulk & Wedding Hampers',
  ];

  @override
  void dispose() {
    _orderCodeCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tickets = widget.store.supportTickets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Help & Care'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  ChocolettyColors.cocoaDark,
                  ChocolettyColors.cocoaRich,
                ],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chocoletty 24/7 Concierge',
                  style: TextStyle(
                    color: ChocolettyColors.goldHighlight,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Broken tamper seal, melting concern, or Razorpay refund? Instant replacement & cold-pack priority support.',
                  style: TextStyle(color: Color(0xFFEAD9C9), fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Raise a Quick Support Request',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: ChocolettyColors.cocoaDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _topic,
                    decoration: const InputDecoration(labelText: 'Help Topic'),
                    items: _topics
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _topic = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _orderCodeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Order Code (optional, e.g. ORD-4019)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _messageCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Describe how we can help',
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        if (_messageCtrl.text.trim().isEmpty) return;
                        widget.store.submitSupportTicket(
                          topic: _topic,
                          orderCode: _orderCodeCtrl.text,
                          message: _messageCtrl.text,
                        );
                        _messageCtrl.clear();
                        _orderCodeCtrl.clear();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Support ticket raised! Concierge will reply shortly.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.support_agent_rounded),
                      label: const Text('Send to Chocoletty Support'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (tickets.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Your Support Requests',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: ChocolettyColors.cocoaDark,
              ),
            ),
            const SizedBox(height: 8),
            ...tickets.map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(
                      '${t.topic} (${t.orderCode})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(t.message),
                    trailing: StatusPill(
                      label: t.status,
                      color: ChocolettyColors.mintVerified,
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Text(
            'Frequently Asked Questions',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: ChocolettyColors.cocoaDark,
            ),
          ),
          const SizedBox(height: 8),
          const _FaqTile(
            question: 'How does the tamper-evident foil seal guarantee freshness?',
            answer:
                'Every bar is heat- or wax-sealed inside 18°C controlled rooms with a unique SEAL code printed on your order tracker.',
          ),
          const _FaqTile(
            question: 'How do Razorpay refunds work if my chocolate melts?',
            answer:
                'Every delivery ships with an insulated cold-pack gel sleeve. If a bar arrives melted, submit a ticket above for an instant free replacement or Razorpay refund.',
          ),
        ],
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ExpansionTile(
          title: Text(
            question,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: ChocolettyColors.cocoaDark,
            ),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          children: [
            Text(
              answer,
              style: const TextStyle(
                fontSize: 12.5,
                color: ChocolettyColors.mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
